{
  testers,
  bloodbend,
  hyprland,
  swaylock,
  zenity,
}:
testers.runNixOSTest {
  name = "bloodbend-hyprland";

  nodes.machine = {
    imports = [ ./machine.nix ];
    services.greetd = {
      enable = true;
      settings = rec {
        initial_session = {
          user = "alice";
          command = "${hyprland}/bin/Hyprland --config /etc/hyprland.lua";
        };
        default_session = initial_session;
      };
    };
    environment.etc."hyprland.lua".text =
      "hl.config({ ecosystem = { no_donation_nag = true, no_update_news = true } })";
    environment.systemPackages = [
      bloodbend
      hyprland
      swaylock
      zenity
    ];
  };

  testScript = ''
    import json, shlex

    def alice(command, ok=True):
        full = "export XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus WAYLAND_DISPLAY=wayland-1; "
        run = machine.succeed if ok else machine.fail
        return run(f"su alice -c {shlex.quote(full + '{ ' + command + '; } 2>&1')}")

    def refused(command, why):
        out = alice(command, ok=False)
        assert why in out, out

    def window(name):
        return next(w for w in json.loads(alice("bloodbend window list"))["windows"] if w["id"] == name)

    def opened(title):
        name = json.loads(alice(f"bloodbend launch --compositor hyprland -- zenity --entry --title={title} --text=x"))["window"]
        alice(f"bloodbend window wait-for-text --window {name} --text Cancel")
        return name

    machine.wait_for_file("/run/user/1000/bus")
    machine.wait_until_succeeds("ls /run/user/1000/hypr/*/hyprland.lock /run/user/1000/wayland-1")
    alice("systemd-run --user -E PATH bloodbend daemon start")
    machine.wait_until_succeeds("test -S /run/user/1000/bloodbend/daemon.sock")

    with subtest("the desktop is found"):
        desktop = json.loads(alice("bloodbend compositor list"))["compositors"][0]
        assert desktop["name"] == "hyprland" and not desktop["startedByBloodbend"], desktop
        assert desktop["version"].startswith("Hyprland 0."), desktop

    with subtest("an app is read and used"):
        ask = opened("Ask")
        alice(f"bloodbend window focus --window {ask}")
        alice(f"bloodbend keyboard type --window {ask} --text 'né{{<|>}}~ 日本'")
        alice(f"bloodbend keyboard insert --window {ask} --text ' 😀'")
        alice(f"bloodbend window wait-for-text --window {ask} --text 'né{{<|>}}~ 日本 😀'")
        alice("bloodbend screen screenshot --compositor hyprland --save-to /tmp/screen.png")
        machine.copy_from_machine("/tmp/screen.png")

    with subtest("a window on another workspace"):
        alice("hyprctl -i 0 dispatch 'hl.dsp.focus({ workspace = \"2\" })'")
        assert not window(ask)["visible"], window(ask)
        other = opened("Other")
        alice(f"timeout 5 bloodbend window screenshot --window {ask} --save-to /tmp/hidden.png")
        machine.copy_from_machine("/tmp/hidden.png")
        refused(f"bloodbend keyboard type --window {ask} --text c", "the focus is on")
        alice(f"bloodbend window focus --window {ask}")
        assert window(ask)["visible"] and window(ask)["focused"], window(ask)
        assert not window(other)["visible"], window(other)

    with subtest("a locked screen blocks everything until the password is typed"):
        alice("systemd-run --user -E WAYLAND_DISPLAY swaylock -c 000000")
        machine.wait_until_succeeds("su alice -c 'XDG_RUNTIME_DIR=/run/user/1000 bloodbend status' | grep '\"locked\":true'")
        refused(f"bloodbend keyboard type --window {ask} --text c", "the screen is locked")
        refused(f"bloodbend window read --window {ask}", "the screen is locked")
        refused(f"bloodbend window focus --window {ask}", "the screen is locked")
        machine.send_chars("secret\n")
        machine.wait_until_succeeds("su alice -c 'XDG_RUNTIME_DIR=/run/user/1000 bloodbend status' | grep '\"locked\":false'")

    with subtest("a click by ref, and closing"):
        controls = json.loads(alice(f"bloodbend window read --window {ask} --only-controls"))["controls"]
        cancel = next(n["ref"] for n in controls if n.get("name") == "Cancel")
        alice(f"bloodbend mouse click --window {ask} --ref {cancel}")
        machine.wait_until_fails(f"su alice -c 'XDG_RUNTIME_DIR=/run/user/1000 bloodbend window list' | grep '\"{ask}\"'")
        alice(f"bloodbend window close --window {other}")
        machine.wait_until_fails(f"su alice -c 'XDG_RUNTIME_DIR=/run/user/1000 bloodbend window list' | grep '\"{other}\"'")
  '';
}
