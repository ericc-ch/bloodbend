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

