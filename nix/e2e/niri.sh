no "a niri has no screen of its own" "expected one of: wland, sway" b compositor start headless --name tiles --type niri --size 1200x800
does compositor start windowed --name tiles --type niri --in niri
has "a niri that bloodbend started" '"startedByBloodbend":true' compositor tiles
window_of_tiles=$(b window list | grep '"appId":"niri"' | identified) || fail "a started niri is a window on the user's desktop" "$(b window list)"
size=$(size_of tiles)
left=$(opened_on tiles zenity --entry --title=Left --text=x)
right=$(opened_on tiles env GDK_BACKEND=x11 zenity --entry --title=Right --text=x)
does window wait-for-text --window "$left" --text Cancel
does window focus --window "$left"
does keyboard type --window "$left" --text tiled
does window wait-for-text --window "$left" --text tiled
has "typing in it" '"text":"tiled"' b window read --window "$left"
has "its screen" "$(picture tiles.png "$size")" b screen screenshot --compositor tiles --save-to "$work/tiles.png"
does mouse click --window "$left" --x "$((${size%x*} / 2))" --y "$((${size#*x} / 2))"
niri_of() { pgrep -f "^niri -c $work/.*/$1.kdl"; }
crash "$(niri_of tiles)"
waits ended tiles
no "a started niri that died says so" "compositor tiles is gone: niri ended" b window focus --window "$right"
does compositor stop --name tiles
does compositor start windowed --name tiles --type niri --in niri
window_of_tiles=$(b window list | grep '"appId":"niri"' | identified)
left=$(opened_on tiles zenity --entry --title=Left --text=x)
does window focus --window "$(opened zenity --entry --title=Mine --text=x)"
does keyboard type --window "$left" --text "bookkeeper"
does window wait-for-text --window "$left" --text bookkeeper
has "typing in it while the user is in another window" '"text":"bookkeeper"' b window read --window "$left"
does window close --window "$window_of_tiles"
waits ended tiles
no "closing its window ends it" "compositor tiles is gone: niri ended" b window read --window "$left"
does compositor stop --name tiles
does compositor start windowed --name tiles --type niri --in niri
does compositor stop --name tiles
if niri_of tiles; then fail "it ends when it's stopped" ""; fi
has "a program with its own niri" "started tiles, a window in niri" b execute --code "return (await tools.compositor.start.windowed({ name: 'tiles', type: 'niri', in: 'niri', stopWithProgram: true })).text"
if niri_of tiles; then fail "it ends with the program" ""; fi

printf 'hotkey-overlay { skip-at-startup; }\n' > "$work/other.kdl"
BLOODBEND_DESKTOP=$work/run niri -c "$work/other.kdl" > "$work/other.log" 2>&1 & other_niri=$!
for _ in $(seq 100); do b compositor list | grep -q '"name":"niri-wayland-' && break; sleep 0.05; done
other=$(b compositor list | grep -o 'niri-wayland-[0-9]*') || fail "a second niri is found" "$(b compositor list; cat "$work/other.log")"
inside=$(opened_on "$other" zenity --entry --title=Inside --text=x)
does window wait-for-text --window "$inside" --text Cancel
does keyboard type --window "$inside" --text second
does window wait-for-text --window "$inside" --text second
has "typing in a second niri" '"text":"second"' b window read --window "$inside"
crash "$other_niri"
no "a niri that ended is forgotten" "there is no compositor $other" b window read --window "$inside"

screen=$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY
mkdir -m 700 "$work/bare"
bare() { env -u NIRI_SOCKET -u WAYLAND_DISPLAY BLOODBEND_DESKTOP="$work/run" XDG_RUNTIME_DIR="$work/bare" XDG_STATE_HOME="$work/bare" "$@"; }
does_bare() { local out; out=$(bare bloodbend "$@" 2>&1) || fail "without a desktop: $*" "$out"; }
does_bare_without_xwayland() { PATH=$(tr : "\n" <<< "$PATH" | grep -v "/[^/]*-xwayland-[0-9][^/]*/bin$" | paste -sd:) does_bare "$@"; }
does_bare_without_xwayland daemon start --background
has "a computer without a desktop" '"compositors":[]' bare bloodbend compositor list
no "no niri there" "there is no compositor niri" bare bloodbend launch --compositor niri -- zenity
no "a niri without a desktop" "there is no compositor niri" bare bloodbend compositor start windowed --name tiles --type niri --in niri
has "and the list doesn't offer it" '"value":["wland","sway"]' bare bloodbend execute --code 'return (await tools.compositor.list()).canStart.map((c) => c.type)'
does_bare compositor start headless --name work --type wland --size 800x600
desktop_appears() {
  BLOODBEND_DESKTOP=$work/run WAYLAND_DISPLAY=$screen XDG_RUNTIME_DIR=$work/bare niri -c "$work/other.kdl" > "$work/other.log" 2>&1 & other_niri=$!
  for _ in $(seq 100); do bare bloodbend compositor list | grep -q '"name":"niri"' && break; sleep 0.05; done
}
desktop_appears
does_bare launch --compositor niri -- zenity --entry
crash "$other_niri"
no "niri died" "there is no compositor niri" bare bloodbend launch --compositor niri -- zenity
has "the rest goes on without it" '"id":"work:1","appId":"zenity"' bare sh -c "bloodbend launch --compositor work -- zenity --entry && bloodbend window list"
desktop_appears
for one in '"type":"niri".*"x11Apps":true},{"type":"hyprland"' '"type":"hyprland".*"start":\["windowed"\],"x11Apps":false'; do
  bare bloodbend compositor list | grep -q "$one" || fail "Hyprland needs Xwayland for X11 apps, and niri doesn't: $one" "$(bare bloodbend compositor list)"
done
checks=$((checks + 1))
does_bare compositor start windowed --name tiles --type niri --in niri
kill -9 "$(bare bloodbend status | sed -n 's/.*"pid":\([0-9]*\).*/\1/p')"
for _ in $(seq 100); do niri_of tiles > /dev/null || pgrep -f "^$work/bare/bloodbend/wlandr" > /dev/null || break; sleep 0.05; done
if niri_of tiles || pgrep -f "^$work/bare/bloodbend/wlandr"; then fail "what it started ends when the daemon crashes" ""; fi
checks=$((checks + 1))
crash "$other_niri"
