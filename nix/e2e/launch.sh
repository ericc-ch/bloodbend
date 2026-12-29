mkdir "$work/here"
printf '#!/bin/sh\npwd > started-in\nexec zenity --info --text=here\n' > "$work/here/own.sh"
chmod +x "$work/here/own.sh"
pushd "$work/here" > /dev/null
own=$(opened ./own.sh)
[ "$(cat started-in)" = "$work/here" ] || fail "launch starts the program in the caller's directory" "$(cat started-in)"
does window close --window "$own"
rm started-in
own=$(b execute --code "return (await tools.launch({ compositor: 'niri', command: ['./own.sh'] })).window" | grep -o 'niri:[0-9]*')
[ "$(cat started-in)" = "$work/here" ] || fail "so does a program's launch" "$(cat started-in)"
does window close --window "$own"
no "a file that can't run" "./started-in isn't an executable file" b launch --compositor niri -- ./started-in
popd > /dev/null
no "a program that fails without a window" "false exited with status 1 without opening a window" b launch --compositor niri -- false
left=$(opened sh -c '(sleep 0.3; exec zenity --info --text=late) & exit 0')
does window close --window "$left"

(sleep 0.3; exec zenity --info --text=unrelated) > /dev/null 2>&1 &
unrelated=$!
slow=$(opened sh -c 'sleep 2.5; exec zenity --info --text=slow')
has "an unrelated window doesn't end the wait for a slow program" '"role":"label","name":"slow"' b window read --window "$slow"
does window close --window "$slow"
kill $unrelated
no "a slow program with little time" "no window opened here in 200 ms" b launch --compositor niri --timeout-ms 200 -- sh -c 'sleep 0.6; exec zenity --info --title=Slowest --text=x'
waits sh -c "bloodbend window list | grep -q Slowest"
does window close --window "$(b window list | grep Slowest | identified)"
no "a launch that waits too long" "at most 60000" b launch --compositor niri --timeout-ms 60001 -- zenity
no "a program's launch with a time" 'started sh, but no window opened here in 100 ms' b execute --code "return (await tools.launch({ compositor: 'niri', command: ['sh', '-c', 'sleep 1'], timeoutMs: 100 })).window"
