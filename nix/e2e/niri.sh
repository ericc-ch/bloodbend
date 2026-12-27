no "a niri has its window's size" "leave the size out" b compositor start --name tiles --type niri --size 1200x800
does compositor start --name tiles --type niri
has "a niri that bloodbend started" "started by bloodbend" sh -c "bloodbend compositor list | grep '^tiles '"
window_of_tiles=$(b window list | grep -o '^niri:[0-9]* niri ' | cut -d' ' -f1) || fail "a started niri is a window on the user's desktop" "$(b window list)"
size=$(b compositor list | grep "^tiles " | grep -o "[0-9]*x[0-9]*  *started" | cut -d" " -f1)
left=$(opened_on tiles zenity --entry --title=Left --text=x)
right=$(opened_on tiles env GDK_BACKEND=x11 zenity --entry --title=Right --text=x)
does window wait-for-text --window "$left" --text Cancel
does window focus --window "$left"
does keyboard type --window "$left" --text tiled
does window wait-for-text --window "$left" --text tiled
has "typing in it" 'text="tiled"' b window read --window "$left"
has "its screen" "tiles.png $size" b screen screenshot --compositor tiles --save-to "$work/tiles.png"
does mouse click --window "$left" --x "$((${size%x*} / 2))" --y "$((${size#*x} / 2))"
niri_of() { pgrep -f "^niri -c $work/.*/$1.kdl"; }
kill -9 "$(niri_of tiles)"
for _ in $(seq 100); do b compositor list | grep -q '^tiles .*gone' && break; sleep 0.05; done
no "a started niri that died says so" "compositor tiles is gone: niri ended" b window focus --window "$right"
does compositor stop --name tiles
does compositor start --name tiles --type niri
window_of_tiles=$(b window list | grep -o '^niri:[0-9]* niri ' | cut -d' ' -f1)
left=$(opened_on tiles zenity --entry --title=Left --text=x)
does window focus --window "$(opened zenity --entry --title=Mine --text=x)"
does keyboard type --window "$left" --text "bookkeeper"
does window wait-for-text --window "$left" --text bookkeeper
has "typing in it while the user is in another window" 'text="bookkeeper"' b window read --window "$left"
does window close --window "$window_of_tiles"
for _ in $(seq 100); do b compositor list | grep -q '^tiles .*gone' && break; sleep 0.05; done
no "closing its window ends it" "compositor tiles is gone: niri ended" b window read --window "$left"
does compositor stop --name tiles
does compositor start --name tiles --type niri
does compositor stop --name tiles
if niri_of tiles; then fail "it ends when it's stopped" ""; fi

printf 'hotkey-overlay { skip-at-startup; }\n' > "$work/other.kdl"
BLOODBEND_DESKTOP=$work/run niri -c "$work/other.kdl" > "$work/other.log" 2>&1 & other_niri=$!
for _ in $(seq 100); do b compositor list | grep -q '^niri-wayland-' && break; sleep 0.05; done
other=$(b compositor list | grep -o '^niri-wayland-[0-9]*') || fail "a second niri is found" "$(b compositor list; cat "$work/other.log")"
inside=$(opened_on "$other" zenity --entry --title=Inside --text=x)
does window wait-for-text --window "$inside" --text Cancel
does keyboard type --window "$inside" --text second
does window wait-for-text --window "$inside" --text second
has "typing in a second niri" 'text="second"' b window read --window "$inside"
kill -9 $other_niri; wait $other_niri 2> /dev/null || true
no "a niri that ended is forgotten" "there is no compositor $other" b window read --window "$inside"

screen=$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY
mkdir -m 700 "$work/bare"
bare() { env -u NIRI_SOCKET -u WAYLAND_DISPLAY BLOODBEND_DESKTOP="$work/run" XDG_RUNTIME_DIR="$work/bare" XDG_STATE_HOME="$work/bare" "$@"; }
does_bare() { local out; out=$(bare bloodbend "$@" 2>&1) || fail "without a desktop: $*" "$out"; }
does_bare daemon start --background
has "a computer without a desktop" "no compositors" bare bloodbend compositor list
no "no niri there" "there is no compositor niri" bare bloodbend launch --compositor niri -- zenity
does_bare compositor start --name work --type wland --size 800x600
no "a niri without a desktop" "no desktop is running here; start a wland instead" bare bloodbend compositor start --name tiles --type niri
has "and the list doesn't offer it" '["wland"]' bare bloodbend execute --code 'return JSON.stringify((await tools.compositor.list()).can_start.map((c) => c.type))'
desktop_appears() {
  BLOODBEND_DESKTOP=$work/run WAYLAND_DISPLAY=$screen XDG_RUNTIME_DIR=$work/bare niri -c "$work/other.kdl" > "$work/other.log" 2>&1 & other_niri=$!
  for _ in $(seq 100); do bare bloodbend compositor list | grep -q '^niri ' && break; sleep 0.05; done
}
desktop_appears
does_bare launch --compositor niri -- zenity --entry
kill -9 $other_niri; wait $other_niri 2> /dev/null || true
no "niri died" "there is no compositor niri" bare bloodbend launch --compositor niri -- zenity
has "the rest goes on without it" "work:1 zenity" bare sh -c "bloodbend launch --compositor work -- zenity --entry && bloodbend window list"
desktop_appears
does_bare compositor start --name tiles --type niri
kill -9 "$(bare bloodbend status | sed -n 's/.*pid \([0-9]*\).*/\1/p')"
for _ in $(seq 100); do niri_of tiles > /dev/null || pgrep -f "^$work/bare/bloodbend/wlandr" > /dev/null || break; sleep 0.05; done
if niri_of tiles || pgrep -f "^$work/bare/bloodbend/wlandr"; then fail "what it started ends when the daemon crashes" ""; fi
checks=$((checks + 1))
kill -9 $other_niri; wait $other_niri 2> /dev/null || true
