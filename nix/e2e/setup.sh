work=$(mktemp -d)
export HOME=$work/home XDG_CONFIG_HOME=$work/home/.config XDG_STATE_HOME=$work/home/.state
export XDG_CACHE_HOME=$work/home/.cache XDG_DATA_HOME=$work/home/.data GSETTINGS_BACKEND=memory
mkdir -p "$HOME" "$work/input" "$XDG_CONFIG_HOME/gtk-4.0"
printf '[Settings]\ngtk-cursor-blink=false\n' > "$XDG_CONFIG_HOME/gtk-4.0/settings.ini"
mkfifo "$work/input/event0"
exec 8<> "$work/input/event0"
bloodbend-desktop --input-devices "$work/input" "$work/run" > "$work/desktop.log" 2>&1 8>&- &
desktop=$!
trap 'kill $desktop 2> /dev/null || true; wait; rm -rf "$work"' EXIT
for _ in $(seq 100); do [ -f "$work/run/env" ] || ! kill -0 $desktop 2> /dev/null && break; sleep 0.1; done
[ -f "$work/run/env" ] || { cat "$work/desktop.log" >&2; exit 1; }
source "$work/run/env"

checks=0
trap 'fail "$BASH_COMMAND (line $LINENO)" ""' ERR
fail() { { echo "FAILED: $1"; echo "$2" | head -20; echo "--- log"; tail -5 "$XDG_STATE_HOME/bloodbend/actions.jsonl"; echo "--- desktop"; tail -40 "$work/desktop.log"; } >&2; exit 1; }
has() { local name=$1 text=$2 out; shift 2; out=$("$@" 2>&1) || fail "$name" "$out"; grep -qF -- "$text" <<< "$out" || fail "$name" "$out"; checks=$((checks + 1)); }
no() { local name=$1 text=$2 out; shift 2; if out=$("$@" 2>&1); then fail "$name (it worked)" "$out"; fi; grep -qF -- "$text" <<< "$out" || fail "$name" "$out"; checks=$((checks + 1)); }
b() { bloodbend "$@"; }
does() { local out; out=$(bloodbend "$@" 2>&1) || fail "$*" "$out"; }
ref() { b window read --window "$1" --containing "$2" --only-controls | grep -o 'ref=e[0-9-]*' | head -1 | cut -c5-; }
opened() { local out; out=$(b launch -- "$@" 2>&1) || fail "launch $*" "$out"; grep -o 'window [0-9]*' <<< "$out" | cut -d' ' -f2 | grep . || fail "launch $* (no window)" "$out"; }
word() { local i; for i in 0 8 16 24 32 40 48 56; do printf '\\x%02x' $(($1 >> i & 255)); done; }
event() { local seconds nanos; read -r seconds nanos <<< "$(date '+%s %N')"; printf '%b' "$(word "${2:-$seconds}")$(word $((10#$nanos / 1000)))$1\x05\0\0\0" >&8; }
human() { event '\x02\0\0\0'; }
touch_moved() { event '\x03\0\x35\0' "$1"; }

calc=$(opened gnome-calculator)
does window wait-for-text --window "$calc" --text Undo
