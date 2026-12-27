events=$work/events
viewer=$(opened sh -c "exec stdbuf -oL wev > $events")
since=1
mark() { since=$(($(wc -l < "$events") + 1)); }
seen() { tail -n "+$since" "$events"; }
happened() { [ "$(seen | grep -cE "$2")" -ge "$1" ]; }
does window focus --window "$viewer"
waits happened 1 'wl_keyboard.* enter'
does mouse click --window "$viewer" --x 1000 --y 600 --button right --count 2 --instant
does mouse scroll --window "$viewer" --x 1000 --y 600 --down 2 --right -1 --instant
does mouse drag --window "$viewer" --from 900,100 --to 1000,600 --instant
does keyboard press --window "$viewer" --keys ctrl+shift+t --instant
waits happened 1 'key: 28; state: 0'
count() { local n; n=$(seen | grep -cE "$2" || true); [ "$n" = "$3" ] || fail "$1: $n, not $3" "$(tail -20 "$events")"; checks=$((checks + 1)); }
count "right clicks" 'button: 273 .*pressed' 2
count "right releases" 'button: 273 .*released' 2
count "one drag press" 'button: 272 .*pressed' 1
count "one drag release" 'button: 272 .*released' 1
count "wheel down" 'axis: 0 \(vertical\), value120: 120' 2
count "wheel left" 'axis: 1 \(horizontal\), value120: -120' 1
[ "$(grep -c 'state: 1 (pressed)' "$events")" = "$(grep -c 'state: 0 (released)' "$events")" ] || fail "something is still held" "$(tail -20 "$events")"

gaps() { awk -v "want=$1" '/time: /{ match($0, /time: [0-9]+/); now = substr($0, RSTART + 6, RLENGTH - 6) + 0; if ($0 ~ want) { if (seen++) print now - last; last = now } }' <<< "$2"; }
uneven() { local n; n=$(gaps "$2" "$3" | sort -un | wc -l); [ "$n" -ge "$4" ] || fail "$1: $n different gaps, not $4" "$3"; checks=$((checks + 1)); }
mark
does mouse move --window "$viewer" --x 1000 --y 200
does mouse click --window "$viewer" --x 1000 --y 600
does mouse drag --window "$viewer" --from 900,100 --to 1000,600
does keyboard type --window "$viewer" --text "human pace"
waits happened 1 'key: 26; state: 0'
like=$(seen)
[ "$(grep -c 'motion:' <<< "$like")" -ge 60 ] || fail "a mouse move goes past the points between" "$like"
[ "$(grep -oE 'x, y: [0-9]+' <<< "$like" | sort -u | wc -l)" -ge 10 ] || fail "a mouse move is curved" "$like"
uneven "clicks are held" 'button: 272' "$like" 3
uneven "typing is uneven" 'state: [01]' "$like" 10
[ "$(grep -c 'button: 272 .*pressed' <<< "$like")" = "$(grep -c 'button: 272 .*released' <<< "$like")" ] || fail "a click lets go" "$like"

over=$(opened zenity --info --text=Covering)
does window focus --window "$viewer"
no "a click on a covering window says so" "the click landed on window $over (zenity)" b mouse click --window "$viewer" --x 636 --y 344
does window close --window "$over"
does window focus --window "$viewer"

pressed_at() { seen | awk '/x, y: /{ at = $(NF-1) $NF } /button: 272 .*pressed/{ print at }'; }
switch_and_click() {
  does window focus --window "$aside"
  mark
  does window focus --window "$viewer"
  does mouse click --window "$viewer" --x 1000 --y 600 --instant
  waits happened 1 'button: 272 .*released'
}
printf 'animations { horizontal-view-movement { spring damping-ratio=1.0 stiffness=400 epsilon=0.0001; }; }\n' > "$work/slow.kdl"
aside=$(opened zenity --info --text=Aside)
for one in "$viewer" "$aside"; do niri msg action move-window-to-tiling --id "${one#niri:}"; niri msg action set-window-width --id "${one#niri:}" 100%; done
switch_and_click
still=$(pressed_at)
[ -n "$still" ] || fail "a click after a focus" "$(seen)"
niri msg action load-config-file --path "$work/slow.kdl"
switch_and_click
[ "$(pressed_at)" = "$still" ] || fail "a click right after a focus waits for the window to slide in: $(pressed_at), not $still" "$(seen)"
checks=$((checks + 1))
niri msg action load-config-file
does window focus --window "$aside"
no "a control of a tiled window" "only a floating one" b mouse click --window "$aside" --ref "$(ref "$aside" '"name":"OK"')"
does window close --window "$aside"
does window focus --window "$viewer"

words=$(opened zenity --entry --title=Drag --text=x --entry-text=x)
does keyboard press --window "$words" --keys ctrl+a
does keyboard type --window "$words" --text "alpha beta"
does keyboard press --window "$words" --keys Home
does keyboard press --window "$words" --keys ctrl+shift+Right
does mouse drag --window "$words" --from 550,349 --to 720,349
does window wait-for-text --window "$words" --text " betaalpha"
cancel_it=$(ref "$words" '"name":"Cancel"')
no "neither a ref nor a position" "either a ref, or both x and y" b mouse click --window "$words"
no "both a ref and a position" "either a ref, or both x and y" b mouse click --window "$words" --ref "$cancel_it" --x 1 --y 1
no "half a position" "either a ref, or both x and y" b mouse move --window "$words" --x 1
no "a ref of another window" "not in $viewer" b mouse click --window "$viewer" --ref "$cancel_it"
has "a click on a control of a floating window" "($cancel_it)" b mouse click --window "$words" --ref "$cancel_it"
waits closed "$words"
does window focus --window "$viewer"

