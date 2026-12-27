{
  lib,
  testers,
  bloodbend,
  e2eParts,
  cage,
  niri,
  swaylock,
  zenity,
  writers,
  python3Packages,
}:
let
  without-pid = writers.writePython3Bin "without-pid" { libraries = [ python3Packages.jeepney ]; } ''
    import os
    import sys

    from jeepney import DBusAddress, new_method_call
    from jeepney.io.blocking import open_dbus_connection

    name = "org.gnome.Mutter.ServiceChannel"
    channel = DBusAddress("/org/gnome/Mutter/ServiceChannel", name, name)
    bus = open_dbus_connection(enable_fds=True)
    call = new_method_call(channel, "OpenWaylandServiceConnection", "u", (1,))
    socket = bus.send_and_get_reply(call).body[0].to_raw_fd()
    os.set_inheritable(socket, True)
    os.environ["WAYLAND_SOCKET"] = str(socket)
    os.execvp(sys.argv[1], sys.argv[1:])
  '';
in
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
      documentation.enable = false;
      nix.enable = false;
      security.pam.services.swaylock = { };
      services = {
        gnome.at-spi2-core.enable = true;
        speechd.enable = false;
        greetd = {
          enable = true;
          settings = rec {
            initial_session = {
              user = "alice";
              command = "env WLR_RENDERER=pixman WSL_DISTRO_NAME=vm ${cage}/bin/cage -- ${niri}/bin/niri --session";
            };
            default_session = initial_session;
          };
        };
      };
      users.users.alice = {
        isNormalUser = true;
        password = "secret";
      };
      fonts.packages = [ pkgs.dejavu_fonts ];
      environment.etc."niri/config.kdl".text = ''
        hotkey-overlay { skip-at-startup; }
        animations { off; }
      '';
      environment.systemPackages = [
        bloodbend
        niri
        swaylock
        without-pid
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
    alice("systemd-run --user -E PATH bloodbend daemon start")
    machine.wait_until_succeeds("test -S /run/user/1000/bloodbend/daemon.sock")

    alice("bloodbend launch --compositor niri -- zenity --entry --title=Ask --text=x")
    ask = json.loads(alice("bloodbend window list --json"))[0]["id"]
    alice(f"bloodbend window wait-for-text --window {ask} --text Cancel")
    alice(f"bloodbend window focus --window {ask}")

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
        assert 'text="c"' in out, out

    with subtest("a window without a process id is found by its title"):
        alice("systemd-run --user -E WAYLAND_DISPLAY without-pid zenity --entry --title=Share --text=x")
        machine.wait_until_succeeds("su alice -c 'NIRI_SOCKET=$(ls /run/user/1000/niri.*.sock) niri msg windows' | grep Share")
        share = next(w for w in json.loads(alice("bloodbend window list --json")) if w["title"] == "Share")
        assert share["pid"] is None, share
        alice(f"bloodbend window wait-for-text --window {share['id']} --text Cancel")
        alice(f"bloodbend window close --window {share['id']}")

    alice(f"bloodbend window close --window {ask}")

    for part in ${builtins.toJSON (map lib.getExe e2eParts)}:
        with subtest(f"real apps on a private desktop: {part}"):
            print(alice(f"systemd-run --user --wait --pipe -E WLR_RENDERER=pixman {part}"))
  '';
}
