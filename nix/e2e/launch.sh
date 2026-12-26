mkdir "$work/here"
printf '#!/bin/sh\npwd > started-in\nexec zenity --info --text=here\n' > "$work/here/own.sh"
chmod +x "$work/here/own.sh"
pushd "$work/here" > /dev/null
own=$(opened ./own.sh)
[ "$(cat started-in)" = "$work/here" ] || fail "launch starts the program in the caller's directory" "$(cat started-in)"
does window close --window "$own"
rm started-in
own=$(b execute --code "return (await tools.launch({ compositor: 'niri', command: ['./own.sh'] })).window")
[ "$(cat started-in)" = "$work/here" ] || fail "so does a program's launch" "$(cat started-in)"
does window close --window "$own"
no "a file that can't run" "./started-in isn't an executable file" b launch --compositor niri -- ./started-in
popd > /dev/null
no "a program that fails without a window" "false exited with status 1 without opening a window" b launch --compositor niri -- false
left=$(opened sh -c '(sleep 0.3; exec zenity --info --text=late) & exit 0')
does window close --window "$left"

x11=$(opened env GDK_BACKEND=x11 zenity --info --text=x11)
does window close --window "$x11"

(sleep 0.3; exec zenity --info --text=unrelated) > /dev/null 2>&1 &
unrelated=$!
slow=$(opened sh -c 'sleep 2.5; exec zenity --info --text=slow')
has "an unrelated window doesn't end the wait for a slow program" 'label "slow"' b window read --window "$slow"
does window close --window "$slow"
kill $unrelated
