connected() { [ "$(grep -c " 03 .* $work/run/bloodbend/" /proc/net/unix)" -ge "$1" ]; }
(waits connected 1; b stop) > /dev/null &
no "stop ends a wait" "the user pressed stop" b window wait-for-text --window "$calc" --text never
no "a stopped agent can't act" "the user pressed stop" b window focus --window "$calc"
has "the status says so" "stopped by the user" b status
does resume
does window focus --window "$calc"

does window close --window "$dialog"
waits closed "$dialog"
no "a control that's gone" "is gone; read the window again" b control click --ref "$cancel"
no "scrolling nowhere" "how far to scroll" b mouse scroll --window "$viewer" --x 1000 --y 600
no "a second daemon" "already" b daemon start --background
does window focus --window "$calc"
does window close --window "$calc"

held=$(opened zenity --entry --title=Held --text=held)
does window wait-for-text --window "$held" --text Cancel
field=$(ref "$held" "text box")
b window wait-for-text --window "$held" --text never --timeout-ms 30000 > "$work/waiting" 2>&1 &
declare -A dropped
dropped[waiting]=$!
b launch --compositor niri -- sh -c "touch '$work/busy'; exec sleep 30" > "$work/launching" 2>&1 &
dropped[launching]=$!
waits test -e "$work/busy"
b control fill --ref "$field" --text QUEUED > "$work/queued" 2>&1 &
dropped[queued]=$!
waits connected 3
has "the status waits for nothing" "running" timeout 1 bloodbend status
does stop
does resume
for one in "${!dropped[@]}"; do
  if wait "${dropped[$one]}"; then fail "stop ends what is $one" "$(cat "$work/$one")"; fi
  has "stop ends what is $one" "the user pressed stop" cat "$work/$one"
done
b launch --compositor niri -- sh -c "touch '$work/ahead'; until [ -e '$work/go' ]; do sleep 0.05; done; exec zenity --info --text=turn" > "$work/turn" 2>&1 &
turn=$!
waits test -e "$work/ahead"
bloodbend control fill --ref "$field" --text GHOST > /dev/null 2>&1 &
ghost=$!
waits connected 2
kill $ghost
touch "$work/go"
wait $turn || fail "the launch ahead of a killed command" "$(cat "$work/turn")"
does window close --window "$(grep -o 'window niri:[0-9]*' "$work/turn" | cut -d' ' -f2)"
out=$(b window read --window "$held")
if grep -qE 'QUEUED|GHOST' <<< "$out"; then fail "a command that was dropped never acts" "$out"; fi
checks=$((checks + 1))
has "a request over 1 MiB" "ok" js "await tools.window.read({ window: '$held', containing: 'x'.repeat(2000000) }); return 'ok'"
no "nothing to type" "the text is empty" b keyboard type --window "$held" --text ""
does window close --window "$held"
