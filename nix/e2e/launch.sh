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
no "a program that leaves before its window opens is still waited for" 'zenity "Information". The focus is on window' b launch -- sh -c '(sleep 0.3; exec zenity --info --text=late) & exit 0'
does window close --window "$(b window list | grep ' zenity "Information"' | cut -d' ' -f1)"

x11=$(opened env GDK_BACKEND=x11 zenity --info --text=x11)
does window close --window "$x11"
