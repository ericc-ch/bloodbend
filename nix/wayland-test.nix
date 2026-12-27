{
  writeText,
  python3,
  sway-unwrapped,
  wev,
  grim,
  bloodbend,
}:
let
  swayConfig = writeText "sway.conf" ''
    xwayland disable
    default_border none
    default_floating_border none
    output HEADLESS-1 resolution 640x480 position 0 0
    output HEADLESS-2 resolution 320x240 position -320 0
    focus output HEADLESS-1
    for_window [app_id="wev"] floating enable, resize set 400 300, move absolute position 50 30
  '';
in
bloodbend.overrideAttrs (previous: {
  pname = "bloodbend-wayland-check";

  nativeBuildInputs = previous.nativeBuildInputs ++ [
    python3
    sway-unwrapped
    wev
    grim
  ];

  preBuildPhases = [ ];

  buildPhase = ''
    awk -v dir=pkg/wayland-test '
      /^```blood$/ { n++; on = 1; next }
      /^```$/ { on = 0 }
      on { print > (dir "/example" n ".blood") }
    ' pkg/wayland/README.md

    blood build wayland_check.main -o check
    blood build wayland_check.example_screenshot.main -o example_screenshot
    blood build wayland_check.example_input.main -o example_input
  '';

  installPhase = ''
    export XDG_RUNTIME_DIR=$TMPDIR/run SWAYSOCK=$TMPDIR/run/sway.sock
    mkdir -m 700 $XDG_RUNTIME_DIR
    WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman \
      sway -c ${swayConfig} > sway.log 2>&1 &
    failureHook='grep -v GL_ sway.log | tail -20; for log in *.log; do echo "== $log"; head -30 $log; tail -15 $log; done'
    until_true() { for _ in $(seq 100); do if "$@"; then return; fi; sleep 0.1; done; echo "gave up: $*"; return 1; }
    until_true swaymsg -q -t get_version
    export WAYLAND_DISPLAY=wayland-1

    ./check globals
    env -u XDG_RUNTIME_DIR WAYLAND_DISPLAY=$XDG_RUNTIME_DIR/wayland-1 ./check globals
    ln -s wayland-1 $XDG_RUNTIME_DIR/wayland-0
    env -u WAYLAND_DISPLAY ./check globals
    python -I -c '
    import os, socket, sys
    connected = socket.socket(socket.AF_UNIX)
    connected.connect(sys.argv[1])
    os.set_inheritable(connected.fileno(), True)
    os.execve(sys.argv[2], [sys.argv[2], "globals"], {"WAYLAND_SOCKET": str(connected.fileno())})
    ' $XDG_RUNTIME_DIR/wayland-1 $PWD/check

    matches() { ./check shot "$1" ours.ppm "''${@:3}" && grim -t ppm "$2" theirs.ppm && cmp -s ours.ppm theirs.ppm; }

    ./check hold &
    stdbuf -oL wev > shown.log &
    until_true grep -q 'xdg_toplevel.*width: 400; height: 300' shown.log
    until_true grep -q 'wl_keyboard.*enter' shown.log
    for transform in normal 90 180 270 flipped flipped-90 flipped-180 flipped-270; do
      swaymsg -q output HEADLESS-1 transform $transform
      until_true matches HEADLESS-1 -oHEADLESS-1
      until_true matches HEADLESS-1 '-g10,20 300x200' 10 20 300 200
    done
    swaymsg -q output HEADLESS-1 transform normal
    until_true matches HEADLESS-2 -oHEADLESS-2
    window=$(swaymsg -t get_tree | grep -o '"foreign_toplevel_identifier": *"[^"]*"' | cut -d'"' -f4)
    same_window() { ./check window "$window" ours.ppm && grim -t ppm -T "$window" theirs.ppm && cmp -s ours.ppm theirs.ppm; }
    until_true same_window
    if ./check window nothing ours.ppm 2> error; then exit 1; fi
    grep -qx 'no window with the identifier nothing' error
    if ./check shot NOWHERE ours.ppm 2> error; then exit 1; fi
    grep -qx 'no output named NOWHERE' error
    ./example_screenshot
    test "$(head -c 4 shot.png | tail -c 3)" = PNG

    ./example_input
    until_true grep -q 'button: 272 .*released' shown.log
    until_true grep -q "sym: a " shown.log

    ./check input 470 80 960 480
    until_true grep -q 'x, y: 100.000000, 50.000000' shown.log
    until_true grep -q 'button: 273 .*released' shown.log
    until_true grep -q 'axis: 1 (horizontal), value120: -120' shown.log
    until_true grep -q "sym: B " shown.log
    kill %1 %2

    touch $out
  '';
})
