(sleep 1; b stop) > /dev/null &
no "stop ends a wait" "the user pressed stop" b window wait-for-text --window "$calc" --text never
no "a stopped agent can't act" "the user pressed stop" b window focus --window "$calc"
no "a stopped program can't act" "the user pressed stop" js "await tools.window.focus({ window: '$calc' })"
has "the status says so" "stopped by the user" b status
does resume
does window focus --window "$calc"

does window close --window "$dialog"
sleep 0.3
no "a control that's gone" "is gone; read the window again" b control click --ref "$cancel"
no "scrolling nowhere" "how far to scroll" b mouse scroll --window "$viewer" --x 1000 --y 600
no "a second daemon" "already" b daemon start --background
does window focus --window "$calc"
does window close --window "$calc"
no "handing off without a way to notify" "org.freedesktop.Notifications was not provided" b notify-user --message "your turn"


held=$(opened zenity --entry --title=Held --text=held)
does window wait-for-text --window "$held" --text Cancel
field=$(ref "$held" "text box")
b window wait-for-text --window "$held" --text never --timeout-ms 30000 > "$work/waiting" 2>&1 &
declare -A dropped
dropped[waiting]=$!
b launch --compositor niri -- sleep 30 > "$work/launching" 2>&1 &
dropped[launching]=$!
sleep 0.3
b control fill --ref "$field" --text QUEUED > "$work/queued" 2>&1 &
dropped[queued]=$!
sleep 0.3
has "the status waits for nothing" "running" timeout 1 bloodbend status
does stop
does resume
for one in "${!dropped[@]}"; do
  if wait "${dropped[$one]}"; then fail "stop ends what is $one" "$(cat "$work/$one")"; fi
  has "stop ends what is $one" "the user pressed stop" cat "$work/$one"
done
b launch --compositor niri -- sh -c 'sleep 1; exec zenity --info --text=turn' > "$work/turn" 2>&1 &
turn=$!
sleep 0.3
bloodbend control fill --ref "$field" --text GHOST > /dev/null 2>&1 &
ghost=$!
sleep 0.3
kill $ghost
wait $turn || fail "the launch ahead of a killed command" "$(cat "$work/turn")"
does window close --window "$(grep -o 'window niri:[0-9]*' "$work/turn" | cut -d' ' -f2)"
out=$(b window read --window "$held")
if grep -qE 'QUEUED|GHOST' <<< "$out"; then fail "a command that was dropped never acts" "$out"; fi
checks=$((checks + 1))
has "a request over 1 MiB" "ok" js "await tools.window.read({ window: '$held', containing: 'x'.repeat(2000000) }); return 'ok'"
no "nothing to type" "the text is empty" b keyboard type --window "$held" --text ""
does window close --window "$held"
