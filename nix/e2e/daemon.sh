log=$XDG_STATE_HOME/bloodbend-desktop/bloodbend/actions.jsonl
grep -q '"action":"type 3 characters in window' "$log" || fail "the log has the actions" ""
if grep -qE 'Zoë|日本|6\*7' "$log"; then fail "the log must never hold what was typed" ""; fi

does daemon stop
no "a daemon that stopped" "daemon start --background" b window list
no "stopping it twice" "isn't running" b daemon stop
no "a daemon that can't start" "WAYLAND_DISPLAY" env -u WAYLAND_DISPLAY bloodbend daemon start --background
has "starting it again" "running in the background" env BLOODBEND_DESKTOP="$work/run" bloodbend daemon start --background --input-devices "$work/input"
does window list
echo "ok: $((checks + 7)) checks"
