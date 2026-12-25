# Drives real apps on a private desktop, through the real command. nix/vm.nix runs it too.
work=$(mktemp -d)
export HOME=$work/home XDG_CONFIG_HOME=$work/home/.config XDG_STATE_HOME=$work/home/.state
export XDG_CACHE_HOME=$work/home/.cache XDG_DATA_HOME=$work/home/.data GSETTINGS_BACKEND=memory
mkdir -p "$HOME" "$work/input" "$XDG_CONFIG_HOME/gtk-4.0"
# A blinking cursor is a change on screen.
printf '[Settings]\ngtk-cursor-blink=false\n' > "$XDG_CONFIG_HOME/gtk-4.0/settings.ini"
# A made-up mouse, so a real one in use doesn't disturb the test.
mkfifo "$work/input/event0"
# Kept open, because a pipe that nobody writes to looks unplugged.
exec 8<> "$work/input/event0"
bloodbend-desktop --input-devices "$work/input" "$work/run" > "$work/desktop.log" 2>&1 8>&- &
desktop=$!
trap 'kill $desktop 2> /dev/null || true; wait; rm -rf "$work"' EXIT
for _ in $(seq 100); do [ -f "$work/run/env" ] || ! kill -0 $desktop 2> /dev/null && break; sleep 0.1; done
[ -f "$work/run/env" ] || { cat "$work/desktop.log" >&2; exit 1; }
# shellcheck disable=SC1091
source "$work/run/env"

checks=0
fail() { { echo "FAILED: $1"; echo "$2" | head -20; echo "--- log"; tail -5 "$XDG_STATE_HOME/bloodbend-desktop/bloodbend/actions.jsonl"; echo "--- desktop"; tail -40 "$work/desktop.log"; } >&2; exit 1; }
# has NAME TEXT COMMAND...: the command works and prints TEXT.
has() { local name=$1 text=$2 out; shift 2; out=$("$@" 2>&1) || fail "$name" "$out"; grep -qF -- "$text" <<< "$out" || fail "$name" "$out"; checks=$((checks + 1)); }
# no NAME TEXT COMMAND...: the command fails and says TEXT.
no() { local name=$1 text=$2 out; shift 2; if out=$("$@" 2>&1); then fail "$name (it worked)" "$out"; fi; grep -qF -- "$text" <<< "$out" || fail "$name" "$out"; checks=$((checks + 1)); }
b() { bloodbend "$@"; }
# does COMMAND...: bloodbend must manage this.
does() { local out; out=$(bloodbend "$@" 2>&1) || fail "$*" "$out"; }
ref() { b snapshot "$1" --find "$2" --interactive | grep -o 'ref=e[0-9]*' | head -1 | cut -c5-; }
opened() { local out; out=$(b launch -- "$@" 2>&1) || fail "launch $*" "$out"; grep -o 'window [0-9]*' <<< "$out" | cut -d' ' -f2 | grep . || fail "launch $* (no window)" "$out"; }
human() { local now; now=$(date +%s); printf '%b' "$(for i in 0 8 16 24; do printf '\\x%02x' $((now >> i & 255)); done)\0\0\0\0\0\0\0\0\0\0\0\0\x02\0\0\0\x05\0\0\0" >&8; }

calc=$(opened gnome-calculator)
does wait "$calc" --text Undo
has "a program" '["typed 3 characters",true]' b execute --file - <<X
await tools.focus({ window: $calc });
const typed = await tools.type({ window: $calc, text: "6*7" });
await tools.press({ window: $calc, keys: "Enter" });
await tools.wait({ window: $calc, text: "42" });
return [typed.text, (await tools.snapshot({ window: $calc, find: "text box" })).includes('text="42"')];
X
does click "$(ref "$calc" '"9"')"
has "pressing by ref" 'text="9"' b snapshot "$calc" --find "text box"
has "a snapshot diff" "nothing changed" b snapshot "$calc" --diff
does press Escape --window "$calc"

does wait "$calc" --settle
no "a region outside the screen" "is outside" b screenshot --region 1,1,99999,5
no "a region that isn't one" "is not a number" b screenshot --region 1,1,x,5
has "a region" "shot.png 90x30" b screenshot --region 10,20,90,30 --output "$work/shot.png"
for _ in $(seq 25); do does screenshot --region 0,0,5,5; done
[ "$(find "$work/run/bloodbend/shots" -name '*.png' | wc -l)" = 20 ] || fail "only the newest pictures stay" ""
does screenshot
has "nothing changed on screen" "nothing changed on screen" b screenshot --diff
has "seeing what an action changed" "changed at" b type 123 --window "$calc" --show-changes

cat > "$work/page.html" <<'X'
<html style="height: 100%" onclick="if (event.ctrlKey) document.title = 'ctrl was held'" onmousemove="if (event.clientY > 300) document.title = 'hovered'">
<button onclick="document.title = 'pressed'">Save me</button>
X
page=$(opened chromium --user-data-dir="$work/chromium" --no-first-run --ozone-platform=wayland "$work/page.html")
does wait "$page" --text "Save me"
does focus "$calc"
does click "$(ref "$page" "Save me")"
does wait "$page" --text pressed
has "Chromium needs no flag, and keeps to the background" "$calc org.gnome.Calculator" sh -c "bloodbend windows | grep focused"
does focus "$page"
does hover --window "$page" --x 1000 --y 600
does wait "$page" --text hovered
does click --window "$page" --x 1000 --y 600 --holding ctrl
does wait "$page" --text "ctrl was held"
no "a key that can't be held" "'x' can't be held" b click --window "$page" --x 1000 --y 600 --holding x
does close "$page"

dialog=$(opened zenity --entry --title=Ask --text="Your name")
does wait "$dialog" --text Cancel
does fill "$(ref "$dialog" "text box")" 'Zoë "q" 😀'
has "filling a field" 'text="Zoë \"q\" 😀"' b snapshot "$dialog"
does focus "$dialog"
does press ctrl+a --window "$dialog"
does type 'né{<|>}~ ñ 日本 😀' --window "$dialog"
has "typing any character" 'text="né{<|>}~ ñ 日本 😀"' b snapshot "$dialog"
has "filtering a snapshot" "Cancel" b snapshot "$dialog" --interactive --find cANCEL
cancel=$(ref "$dialog" Cancel)
no "keys go only to the focused window" "the focus is on window $dialog" b press a --window "$calc"
no "an unknown key" "isn't a key" b press nope --window "$dialog"
no "a click outside the screen" "is outside" b click --window "$dialog" --x 99999 --y 1

events=$work/events
viewer=$(opened sh -c "exec stdbuf -oL wev > $events")
sleep 0.3
does focus "$viewer"
does click --window "$viewer" --x 1000 --y 600 --button right --count 2
does scroll --window "$viewer" --x 1000 --y 600 --down 2 --right -1
does drag --window "$viewer" --from 900,100 --to 1000,600
does press ctrl+shift+t --window "$viewer"
sleep 0.3
count() { local n; n=$(grep -cE "$2" "$events" || true); [ "$n" = "$3" ] || fail "$1: $n, not $3" "$(tail -20 "$events")"; checks=$((checks + 1)); }
count "right clicks" 'button: 273 .*pressed' 2
count "right releases" 'button: 273 .*released' 2
count "one drag press" 'button: 272 .*pressed' 1
count "one drag release" 'button: 272 .*released' 1
count "wheel down" 'axis: 0 \(vertical\), value120: 120' 2
count "wheel left" 'axis: 1 \(horizontal\), value120: -120' 1
[ "$(grep -c 'state: 1 (pressed)' "$events")" = "$(grep -c 'state: 0 (released)' "$events")" ] || fail "something is still held" "$(tail -20 "$events")"

human
no "a person at the mouse comes first" "someone is using" b press a --window "$viewer"
sleep 1.1
does press a --window "$viewer"

js() { b execute --code "$@"; }
has "a program's log" '[1,"a"]' js 'console.log([1, "a"])'
has "text comes back as it is" "a \"b\"" js 'return "a \"b\""'
has "a program's picture" '[90,30]' js 'const s = await tools.screenshot({ region: { x: 1, y: 2, w: 90, h: 30 } }); return [s.w, s.h]'
has "a program clicks by ref" "pressed" js "const s = await tools.snapshot({ window: $calc, find: '\"9\"', interactive: true });
  return (await tools.click({ ref: s.match(/ref=(e\d+)/)[1] })).text"
has "a program uses the mouse" "clicked 1000,600" js "await tools.focus({ window: $viewer });
  return (await tools.click({ window: $viewer, x: 1000, y: 600, button: 'middle' })).text"
sleep 0.3
count "middle clicks" 'button: 274 .*pressed' 1
has "a program sees what it changed" 'shots/' js "await tools.focus({ window: $calc });
  return (await tools.type({ window: $calc, text: '1', show_changes: true })).changes"
has "a program can catch a failed tool" "caught: there is no window 999" js 'try { await tools.focus({ window: 999 }) } catch (e) { return "caught: " + e.message }'
no "a failed tool ends the program" "no window 999" js 'await tools.focus({ window: 999 })'
no "a tool that doesn't exist" "there is no tools.clik" js 'await tools.clik({})'
no "input a tool can't use" "tools.focus({ window: number })" js 'await tools.focus({ windw: 1 })'
no "a program that isn't JavaScript" "bloodbend:" js 'return ('
no "a program that never ends" "bloodbend:" js 'while (true) {}' --timeout-ms 300
no "a failed program as JSON" '"logs":["hi"]' js 'console.log("hi"); throw new Error("boom")' --json

(sleep 1; b stop) > /dev/null &
no "stop ends a wait" "the user pressed stop" b wait "$calc" --text never
no "a stopped agent can't act" "the user pressed stop" b focus "$calc"
no "a stopped program can't act" "the user pressed stop" js "await tools.focus({ window: $calc })"
has "the status says so" "stopped by the user" b status
does resume
does focus "$calc"

does close "$dialog"
sleep 0.3
no "a control that's gone" "is gone; take a new snapshot" b click "$cancel"
no "a second daemon" "already" b serve --input-devices "$work/input"
does focus "$calc"
does close "$calc"
no "handing off without a way to notify" "bloodbend:" b handoff "your turn"

log=$XDG_STATE_HOME/bloodbend-desktop/bloodbend/actions.jsonl
grep -q '"action":"type 3 characters in window' "$log" || fail "the log has the actions" ""
if grep -qE 'Zoë|日本|6\*7' "$log"; then fail "the log must never hold what was typed" ""; fi
echo "ok: $((checks + 3)) checks"
