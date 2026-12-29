{
  callPackage,
  bloodbend,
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
callPackage ./niri-vm.nix {
  inherit bloodbend;
  name = "bloodbend";
  packages = [
    swaylock
    without-pid
    zenity
  ];
  script = ''
    import json

    def refused(command, why):
        out = alice(command, ok=False)
        assert why in out, out

    alice("bloodbend launch --compositor niri -- zenity --entry --title=Ask --text=x")
    ask = json.loads(alice("bloodbend window list"))["windows"][0]["id"]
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
        alice(f"bloodbend keyboard type --window {ask} --text c")
        out = alice(f"bloodbend window read --window {ask}")
        assert '"text":"c"' in out, out

    with subtest("a window without a process id is found by its title"):
        alice("systemd-run --user -E WAYLAND_DISPLAY without-pid zenity --entry --title=Share --text=x")
        machine.wait_until_succeeds("su alice -c 'NIRI_SOCKET=$(ls /run/user/1000/niri.*.sock) niri msg windows' | grep Share")
        share = next(w for w in json.loads(alice("bloodbend window list"))["windows"] if w["title"] == "Share")
        assert share["pid"] is None, share
        alice(f"bloodbend window wait-for-text --window {share['id']} --text Cancel")
        alice(f"bloodbend window close --window {share['id']}")

    alice(f"bloodbend window close --window {ask}")
  '';
}
