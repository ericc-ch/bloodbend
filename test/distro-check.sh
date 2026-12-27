set -euo pipefail

if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
  XDG_RUNTIME_DIR=$(mktemp -d) HOME=$(mktemp -d) exec dbus-run-session -- bash "$0" "$@"
fi

checks=0
fail() { { echo "FAILED: $1"; echo "$2"; tail -n 20 "$XDG_RUNTIME_DIR"/bloodbend/*.log; } >&2; exit 1; }
does() { local out; out=$(bloodbend "$@" 2>&1) || fail "$*" "$out"; }
has() { local text=$1 out; shift; out=$(bloodbend "$@" 2>&1) || fail "$*" "$out"; grep -qF -- "$text" <<< "$out" || fail "$* (no $text)" "$out"; checks=$((checks + 1)); }
opened() { local out on=$1; shift; out=$(bloodbend launch --compositor "$on" -- "$@" 2>&1) || fail "launch $*" "$out"; grep -o "$on:[0-9]*" <<< "$out" | head -n 1; }

has "running in the background" daemon start --background
trap 'bloodbend daemon stop > /dev/null 2>&1 || true' EXIT
has "no compositors" compositor list
has "can start: wland" compositor list
command -v xwayland-satellite > /dev/null || has "xwayland-satellite isn't installed" compositor list

for type in "$@"; do
  size=()
  case $type in
    wland) size=(--size 1000x700) ;;
    niri)
      install -d -m 1777 /tmp/.X11-unix
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman cage -- sleep infinity > "$XDG_RUNTIME_DIR/cage.log" 2>&1 & cage=$!
      trap 'bloodbend daemon stop > /dev/null 2>&1 || true; kill $cage' EXIT
      for _ in $(seq 100); do bloodbend compositor list | grep -q 'can start:.*niri' && break; sleep 0.1; done
      ;;
  esac
  has "$type " compositor list
  does compositor start --name "$type-one" --type "$type" "${size[@]}"
  [ "$type" != wland ] || has "1000x700  started by bloodbend" compositor list
  window=$(opened "$type-one" zenity --entry --title=Ask --text=Name)
  does window wait-for-text --window "$window" --text Cancel
  does keyboard type --window "$window" --text 'né 日本'
  has 'text="né 日本"' window read --window "$window"
  screen=$(bloodbend compositor list | grep "^$type-one " | grep -o '[0-9]*x[0-9]*  *started' | cut -d' ' -f1)
  has "$screen" screen screenshot --compositor "$type-one"

  if command -v xwayland-satellite > /dev/null; then
    old=$(opened "$type-one" env GDK_BACKEND=x11 zenity --entry --title=Old --text=Name)
    does window wait-for-text --window "$old" --text Cancel
    does keyboard type --window "$old" --text plain
    has 'text="plain"' window read --window "$old"
  fi
  does compositor stop --name "$type-one"
done

echo "ok: $checks checks"
