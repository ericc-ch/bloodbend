# Runs bloodbend in a login session of a virtual machine, with a real keyboard and screen lock.
# Then runs the end-to-end test there.
#
# niri won't draw on a screen of its own without a GPU, so it runs inside cage. It only tells logind
# about the screen lock with --session, and with that it only runs inside another compositor when it
# thinks this is WSL.
{
  testers,
  bloodbend,
  e2e,
  cage,
  niri,
  swaylock,
  zenity,
}:
testers.runNixOSTest {
  name = "bloodbend";

  nodes.machine =
    { pkgs, ... }:
    {
      virtualisation = {
        cores = 4;
        memorySize = 4096;
        qemu.options = [
          "-vga none"
          "-device virtio-gpu-pci"
        ];
      };
      hardware.graphics.enable = true;
      services.gnome.at-spi2-core.enable = true;
      security.pam.services.swaylock = { };
      services.greetd = {
        enable = true;
        settings = rec {
          initial_session = {
            user = "alice";
            command = "env WLR_RENDERER=pixman WSL_DISTRO_NAME=vm ${cage}/bin/cage -- ${niri}/bin/niri --session";
          };
          default_session = initial_session;
        };
      };
      users.users.alice = {
        isNormalUser = true;
        password = "secret";
        extraGroups = [ "input" ];
      };
      fonts.packages = [ pkgs.dejavu_fonts ];
      environment.etc."niri/config.kdl".text = ''
        hotkey-overlay { skip-at-startup; }
        animations { off; }
      '';
      environment.systemPackages = [
        bloodbend
        e2e
        niri
        swaylock
        zenity
      ];
    };

  testScript = ''
    import json, shlex

    def alice(command, ok=True):
        full = "export XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus; "
        full += "export NIRI_SOCKET=$(ls /run/user/1000/niri.*.sock) WAYLAND_DISPLAY=wayland-1; "
        run = machine.succeed if ok else machine.fail
        return run(f"su alice -c {shlex.quote(full + '{ ' + command + '; } 2>&1')}")

    def refused(command, why):
        out = alice(command, ok=False)
        assert why in out, out

    machine.wait_for_file("/run/user/1000/bus")
    machine.wait_until_succeeds("ls /run/user/1000/niri.*.sock /run/user/1000/wayland-1")
    alice("systemd-run --user -E NIRI_SOCKET -E WAYLAND_DISPLAY bloodbend serve")
    machine.wait_until_succeeds("test -S /run/user/1000/bloodbend/daemon.sock")

    with subtest("a real key press holds the agent back"):
        alice("bloodbend launch -- zenity --entry --title=Ask --text=x")
        ask = json.loads(alice("bloodbend window list --json"))[0]["id"]
        alice(f"bloodbend window wait-for-text --window {ask} --text Cancel")
        alice(f"bloodbend window focus --window {ask}")
        machine.send_key("b")
        refused(f"bloodbend keyboard type --window {ask} --text a", "someone is using")
        machine.sleep(2)
        alice(f"bloodbend keyboard type --window {ask} --text a")
        out = alice(f"bloodbend window read --window {ask}")
        assert 'text="ba"' in out, out

    with subtest("a locked screen blocks everything until the password is typed"):
        alice("systemd-run --user -E WAYLAND_DISPLAY swaylock -c 000000")
        machine.wait_until_succeeds("loginctl show-session $(loginctl show-user alice -P Display) -P LockedHint | grep yes")
        refused(f"bloodbend keyboard type --window {ask} --text c", "the screen is locked")
        refused(f"bloodbend window read --window {ask}", "the screen is locked")
        refused(f"bloodbend window focus --window {ask}", "the screen is locked")
        machine.send_chars("secret\n")
        machine.wait_until_succeeds("loginctl show-session $(loginctl show-user alice -P Display) -P LockedHint | grep no")
        machine.sleep(2)
        alice(f"bloodbend keyboard type --window {ask} --text c")
        out = alice(f"bloodbend window read --window {ask}")
        assert 'text="bac"' in out, out

    # With its usual renderer, cage never shows a frame without a GPU, and niri waits for one.
    with subtest("real apps on a private desktop"):
        print(alice("systemd-run --user --wait --pipe -E WLR_RENDERER=pixman bloodbend-e2e"))
  '';
}
