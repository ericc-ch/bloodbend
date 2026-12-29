{
  testers,
  bloodbend,
  cage,
  niri,
  name,
  packages,
  script,
}:
testers.runNixOSTest {
  inherit name;

  nodes.machine = {
    imports = [ ./machine.nix ];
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
    environment.etc."niri/config.kdl".text = ''
      hotkey-overlay { skip-at-startup; }
      animations { off; }
    '';
    environment.systemPackages = [
      bloodbend
      niri
    ]
    ++ packages;
  };

  testScript = ''
    import shlex

    def alice(command, ok=True):
        full = "export XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus; "
        full += "export NIRI_SOCKET=$(ls /run/user/1000/niri.*.sock) WAYLAND_DISPLAY=wayland-1; "
        run = machine.succeed if ok else machine.fail
        return run(f"su alice -c {shlex.quote(full + '{ ' + command + '; } 2>&1')}")

    machine.wait_for_file("/run/user/1000/bus")
    machine.wait_until_succeeds("ls /run/user/1000/niri.*.sock /run/user/1000/wayland-1")
    alice("systemd-run --user -E PATH bloodbend daemon start")
    machine.wait_until_succeeds("test -S /run/user/1000/bloodbend/daemon.sock")
  ''
  + script;
}
