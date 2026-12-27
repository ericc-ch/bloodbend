work=$(mktemp -d)
export HOME=$work/home XDG_CONFIG_HOME=$work/home/.config XDG_STATE_HOME=$work/home/.state
export XDG_CACHE_HOME=$work/home/.cache XDG_DATA_HOME=$work/home/.data GSETTINGS_BACKEND=keyfile
mkdir -p "$HOME" "$XDG_CONFIG_HOME/glib-2.0/settings"
printf '[org/gnome/desktop/interface]\ncursor-blink=false\nenable-animations=false\n' > "$XDG_CONFIG_HOME/glib-2.0/settings/keyfile"
bloodbend-desktop "$work/run" > "$work/desktop.log" 2>&1 &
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
waits() { for _ in $(seq 100); do "$@" && return; sleep 0.05; done; fail "5 s went by without: $*" ""; }
listed() { b window list | grep -F "\"id\":\"$1\"" > /dev/null; }
closed() { ! listed "$1"; }
identified() { grep -oE '"(id|window)":"[^"]*"' | head -1 | cut -d'"' -f4; }
compositor() { b compositor list | grep -F "\"name\":\"$1\""; }
ended() { compositor "$1" | grep -F '"gone":"' > /dev/null; }
size_of() { compositor "$1" | grep -oE '"w":[0-9]+,"h":[0-9]+' | tr -dc '0-9,' | tr , x; }
picture() { echo "$1\",\"w\":${2%x*},\"h\":${2#*x}"; }
crash() {
  local lock
  kill -9 "$1"
  wait "$1" 2> /dev/null || true
  for lock in /tmp/.X*-lock; do [ "$(tr -dc 0-9 < "$lock")" != "$1" ] || rm -f "$lock"; done
}
does() { local out; out=$(bloodbend "$@" 2>&1) || fail "$*" "$out"; }
ref() { b window read --window "$1" --only-controls | grep -F -- "$2" | grep -oE '"ref":"e[0-9-]+"' | head -1 | cut -d'"' -f4; }
opened_on() { local out on=$1; shift; out=$(b launch --compositor "$on" -- "$@" 2>&1) || fail "launch $*" "$out"; identified <<< "$out" | grep . || fail "launch $* (no window)" "$out"; }
opened() { opened_on niri "$@"; }

calc=$(opened gnome-calculator)
does window wait-for-text --window "$calc" --text Undo
