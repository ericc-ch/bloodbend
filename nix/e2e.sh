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
fail() { { echo "FAILED: $1"; echo "$2" | head -20; echo "--- log"; tail -5 "$XDG_STATE_HOME/bloodbend-desktop/bloodbend/actions.jsonl"; echo "--- desktop"; tail -40 "$work/desktop.log"; } >&2; exit 1; }
has() { local name=$1 text=$2 out; shift 2; out=$("$@" 2>&1) || fail "$name" "$out"; grep -qF -- "$text" <<< "$out" || fail "$name" "$out"; checks=$((checks + 1)); }
no() { local name=$1 text=$2 out; shift 2; if out=$("$@" 2>&1); then fail "$name (it worked)" "$out"; fi; grep -qF -- "$text" <<< "$out" || fail "$name" "$out"; checks=$((checks + 1)); }
b() { bloodbend "$@"; }
does() { local out; out=$(bloodbend "$@" 2>&1) || fail "$*" "$out"; }
ref() { b window read --window "$1" --containing "$2" --only-controls | grep -o 'ref=e[0-9]*' | head -1 | cut -c5-; }
opened() { local out; out=$(b launch -- "$@" 2>&1) || fail "launch $*" "$out"; grep -o 'window [0-9]*' <<< "$out" | cut -d' ' -f2 | grep . || fail "launch $* (no window)" "$out"; }
human() { local now; now=$(date +%s); printf '%b' "$(for i in 0 8 16 24; do printf '\\x%02x' $((now >> i & 255)); done)\0\0\0\0\0\0\0\0\0\0\0\0\x02\0\0\0\x05\0\0\0" >&8; }

pages=0
same_help() {
  [ "$(b "$@" -h)" = "$(b "$@" --help)" ] || fail "$* -h differs from --help" ""
  pages=$((pages + 1))
  b "$@" --help | grep -q '^Usage: .*<COMMAND>$' || return 0
  local child
  for child in $(b "$@" --help | sed -n '/^Commands:/,/^$/s/^  \([a-z-]*\) .*/\1/p'); do same_help "$@" "$child"; done
}
same_help
[ $pages = 35 ] || fail "every command has help: $pages" ""

calc=$(opened gnome-calculator)
does window wait-for-text --window "$calc" --text Undo
has "a program" '["typed 3 characters",true]' b execute --file - <<X
await tools.window.focus({ window: $calc });
const typed = await tools.keyboard.type({ window: $calc, text: "6*7" });
await tools.keyboard.press({ window: $calc, keys: "Enter" });
await tools.window.wait_for_text({ window: $calc, text: "42" });
return [typed.text, (await tools.window.read({ window: $calc, containing: "text box" })).text.includes('text="42"')];
X
does control click --ref "$(ref "$calc" '"9"')"
has "pressing by ref" 'text="9"' b window read --window "$calc" --containing "text box"
look=$(b window read --window "$calc" | sed -n 's/^id: //p')
has "a window that didn't change" "nothing changed" b window read-changes --since "$look"
does keyboard press --window "$calc" --keys Escape
has "what changed in a window" '+' b window read-changes --since "$look"
no "changes since a read that never was" "no read r999" b window read-changes --since r999
does keyboard press --window "$calc" --keys Escape

does screen wait-until-still
no "a region outside the screen" "is outside" b screen screenshot --region 1,1,99999,5
no "a region that isn't one" "is not a number" b screen screenshot --region 1,1,x,5
has "a region" "shot.png 90x30" b screen screenshot --region 10,20,90,30 --save-to "$work/shot.png"
for _ in $(seq 25); do does screen screenshot --region 0,0,5,5; done
[ "$(find "$work/run/bloodbend/shots" -name '*.png' | wc -l)" = 20 ] || fail "only the newest pictures stay" ""
has "a screenshot names its monitor" "monitor: " b screen screenshot
shot=$(b screen screenshot | sed -n 's/^id: //p')
has "nothing changed on screen" "nothing changed on screen" b screen read-changes --since "$shot"
no "changes since a screenshot that never was" "no screenshot s999" b screen read-changes --since s999
has "seeing what an action changed" "changed at" b keyboard type --window "$calc" --text 123 --show-changes

cat > "$work/page.html" <<'X'
<html style="height: 100%" onclick="if (event.ctrlKey) document.title = 'ctrl was held'" onmousemove="if (event.clientY > 300) document.title = 'hovered'">
<button onclick="document.title = 'pressed'">Save me</button><input aria-label="Your name">
X
page=$(opened chromium --user-data-dir="$work/chromium" --no-first-run --ozone-platform=wayland "$work/page.html")
does window wait-for-text --window "$page" --text "Save me"
does window focus --window "$calc"
does control click --ref "$(ref "$page" "Save me")"
does window wait-for-text --window "$page" --text pressed
has "Chromium needs no flag, and keeps to the background" "$calc org.gnome.Calculator" sh -c "bloodbend window list | grep focused"

hidden=$(b launch --background -- zenity --entry --title=Quiet --text=x | grep -o 'window [0-9]*' | cut -d' ' -f2)
has "a background launch keeps the focus where it was" "$calc org.gnome.Calculator" sh -c "bloodbend window list | grep focused"
has "its window is hidden" "hidden" sh -c "bloodbend window list | grep '^$hidden '"
does window wait-for-text --window "$hidden" --text Cancel
does control fill --ref "$(ref "$hidden" "text box")" --text changed
has "a picture of a hidden window" "hidden.png" b window screenshot --window "$hidden" --save-to "$work/hidden.png"
[ "$(head -c 4 "$work/hidden.png" | tail -c 3)" = PNG ] || fail "the picture is a PNG" ""
sleep 2.5
does window screenshot --window "$hidden" --save-to "$work/later.png"
cmp "$work/hidden.png" "$work/later.png" || fail "the picture is up to date" ""
no "a picture of no window" "there is no window 999999" b window screenshot --window 999999
does window close --window "$hidden"
has "a program can launch in the background" "$calc" b execute --code "const { window } = await tools.launch({ command: ['zenity', '--info', '--text=hi'], background: true }); await tools.window.close({ window }); return (await tools.window.list()).find(w => w.focused).id"
does window focus --window "$page"
no "a program that does not exist" "there is no program nothing-here" b launch -- nothing-here
no "launch only vouches for its own window" "can't tell which window" b launch -- chromium --user-data-dir="$work/chromium" --ozone-platform=wayland --new-window about:blank
does window close --window "$(b window list | grep about:blank | cut -d' ' -f1)"

mkdir "$work/here"
printf '#!/bin/sh\npwd > started-in\nexec zenity --info --text=here\n' > "$work/here/own.sh"
chmod +x "$work/here/own.sh"
pushd "$work/here" > /dev/null
own=$(opened ./own.sh)
[ "$(cat started-in)" = "$work/here" ] || fail "launch starts the program in the caller's directory" "$(cat started-in)"
does window close --window "$own"
rm started-in
own=$(b execute --code "return (await tools.launch({ command: ['./own.sh'] })).window")
[ "$(cat started-in)" = "$work/here" ] || fail "so does a program's launch" "$(cat started-in)"
does window close --window "$own"
no "a file that can't run" "./started-in isn't an executable file" b launch -- ./started-in
popd > /dev/null
no "a program that fails without a window" "false exited with status 1 without opening a window" b launch -- false
no "a program that leaves before its window opens is still waited for" "which exited with status 0, but can't tell which window it opened" b launch -- sh -c '(sleep 0.3; exec zenity --info --text=late) & exit 0'
does window close --window "$(b window list | grep ' zenity "Information"' | cut -d' ' -f1)"
no "a launch without a window says who has the focus" "no window opened in 10 seconds; it may have used a window that was already open. The focus is on window $page chromium-browser" b launch -- true

does window focus --window "$page"
field=$(ref "$page" "Your name")
no "Chromium fields can't be filled in the background" "in the background" b control fill --ref "$field" --text Zoe
does control focus --ref "$field"
does keyboard type --window "$page" --text Zoe
has "typing into a Chromium field" 'text="Zoe"' b window read --window "$page" --containing "Your name"
does mouse move --window "$page" --x 1000 --y 600
does window wait-for-text --window "$page" --text hovered
does mouse click --window "$page" --x 1000 --y 600 --holding ctrl
does window wait-for-text --window "$page" --text "ctrl was held"
no "a key that can't be held" "'x' can't be held" b mouse click --window "$page" --x 1000 --y 600 --holding x
does keyboard press --window "$page" --keys F11
does screen wait-until-still
over=$(opened wev)
has "a new window has the focus, even over a full-screen one" "$over wev" sh -c "bloodbend window list | grep focused"
does window close --window "$over"
does window close --window "$page"

dialog=$(opened zenity --entry --title=Ask --text="Your name")
does window wait-for-text --window "$dialog" --text Cancel
does control fill --ref "$(ref "$dialog" "text box")" --text 'Zoë "q" 😀'
has "filling a field" 'text="Zoë \"q\" 😀"' b window read --window "$dialog"
does window focus --window "$dialog"
does keyboard press --window "$dialog" --keys ctrl+a
does keyboard type --window "$dialog" --text 'né{<|>}~ ñ 日本 😀'
has "typing any character" 'text="né{<|>}~ ñ 日本 😀"' b window read --window "$dialog"
has "filtering a snapshot" "Cancel" b window read --window "$dialog" --only-controls --containing cANCEL
cancel=$(ref "$dialog" Cancel)
no "keys go only to the focused window" "the focus is on window $dialog" b keyboard press --window "$calc" --keys a
no "an unknown key" "isn't a key" b keyboard press --window "$dialog" --keys nope
no "a click outside the screen" "is outside" b mouse click --window "$dialog" --x 99999 --y 1

events=$work/events
viewer=$(opened sh -c "exec stdbuf -oL wev > $events")
sleep 0.3
does window focus --window "$viewer"
does mouse click --window "$viewer" --x 1000 --y 600 --button right --count 2
does mouse scroll --window "$viewer" --x 1000 --y 600 --down 2 --right -1
does mouse drag --window "$viewer" --from 900,100 --to 1000,600
does keyboard press --window "$viewer" --keys ctrl+shift+t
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
no "a person at the mouse comes first" "someone is using" b keyboard press --window "$viewer" --keys a
sleep 1.1
does keyboard press --window "$viewer" --keys a

js() { b execute --code "$@"; }
has "a program's log" '[1,"a"]' js 'console.log([1, "a"])'
has "text comes back as it is" "a \"b\"" js 'return "a \"b\""'
has "a program's picture" '[90,30]' js 'const s = await tools.screen.screenshot({ region: { x: 1, y: 2, w: 90, h: 30 } }); return [s.w, s.h]'
has "a program clicks by ref" "pressed" js "const { text } = await tools.window.read({ window: $calc, containing: '\"9\"', only_controls: true });
  return (await tools.control.click({ ref: text.match(/ref=(e\d+)/)[1] })).text"
has "a program uses the mouse" "clicked 1000,600" js "await tools.window.focus({ window: $viewer });
  return (await tools.mouse.click({ window: $viewer, x: 1000, y: 600, button: 'middle' })).text"
sleep 0.3
count "middle clicks" 'button: 274 .*pressed' 1
has "a program sees what it changed" 'shots/' js "await tools.window.focus({ window: $calc });
  return (await tools.keyboard.type({ window: $calc, text: '1', show_changes: true })).changes"
has "a program can catch a failed tool" "caught: there is no window 999" js 'try { await tools.window.focus({ window: 999 }) } catch (e) { return "caught: " + e.message }'
no "a failed tool ends the program" "no window 999" js 'await tools.window.focus({ window: 999 })'
no "a tool that doesn't exist" "there is no tools.mouse.clik" js 'await tools.mouse.clik({})'
no "input a tool can't use" "tools.window.focus({ window: number })" js 'await tools.window.focus({ windw: 1 })'
no "a program that isn't JavaScript" "bloodbend:" js 'return ('
no "a program that never ends" "bloodbend:" js 'while (true) {}' --timeout-ms 300
no "a failed program as JSON" '"logs":["hi"]' js 'console.log("hi"); throw new Error("boom")' --json

(sleep 1; b stop) > /dev/null &
no "stop ends a wait" "the user pressed stop" b window wait-for-text --window "$calc" --text never
no "a stopped agent can't act" "the user pressed stop" b window focus --window "$calc"
no "a stopped program can't act" "the user pressed stop" js "await tools.window.focus({ window: $calc })"
has "the status says so" "stopped by the user" b status
does resume
does window focus --window "$calc"

does window close --window "$dialog"
sleep 0.3
no "a control that's gone" "is gone; read the window again" b control click --ref "$cancel"
no "scrolling nowhere" "how far to scroll" b mouse scroll --window "$viewer" --x 1000 --y 600
no "a second daemon" "already" b daemon start --background --input-devices "$work/input"
does window focus --window "$calc"
does window close --window "$calc"
no "handing off without a way to notify" "bloodbend:" b notify-user --message "your turn"

log=$XDG_STATE_HOME/bloodbend-desktop/bloodbend/actions.jsonl
grep -q '"action":"type 3 characters in window' "$log" || fail "the log has the actions" ""
if grep -qE 'Zoë|日本|6\*7' "$log"; then fail "the log must never hold what was typed" ""; fi

does daemon stop
no "a daemon that stopped" "daemon start --background" b window list
no "stopping it twice" "isn't running" b daemon stop
no "a daemon that can't start" "WAYLAND_DISPLAY" env -u WAYLAND_DISPLAY bloodbend daemon start --background
has "starting it again" "running in the background" env BLOODBEND_DESKTOP="$work/run" bloodbend daemon start --background --input-devices "$work/input"
does window list
echo "ok: $((checks + 7)) checks"
