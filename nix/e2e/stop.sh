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
no "handing off without a way to notify" "org.freedesktop.Notifications was not provided" b notify-user --message "your turn"

