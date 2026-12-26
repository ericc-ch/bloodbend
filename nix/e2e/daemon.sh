log=$XDG_STATE_HOME/bloodbend-desktop/bloodbend/actions.jsonl
grep -q '"action":"type 3 characters in window' "$log" || fail "the log has the actions" ""
if grep -qE 'Zoë|日本|6\*7' "$log"; then fail "the log must never hold what was typed" ""; fi

does daemon stop
no "a daemon that stopped" "daemon start --background" b window list
no "stopping it twice" "isn't running" b daemon stop
no "a daemon that can't start" "WAYLAND_DISPLAY" env -u WAYLAND_DISPLAY bloodbend daemon start --background
has "starting it again" "running in the background" env BLOODBEND_DESKTOP="$work/run" bloodbend daemon start --background --input-devices "$work/input"
does window list

does daemon stop
has "a restart with the same state folder" "running in the background" env BLOODBEND_DESKTOP="$work/run" XDG_STATE_HOME="$XDG_STATE_HOME/bloodbend-desktop" bloodbend daemon start --background --input-devices "$work/input"
no "a ref from before a restart" "the daemon restarted since it gave $cancel; read the window again" b control click --ref "$cancel"
no "a read from before a restart" "the daemon restarted since it gave $look; read the window again" b window read-changes --since "$look"
no "a screenshot from before a restart" "the daemon restarted since it gave $shot; take a new screenshot" b screen read-changes --since "$shot"

for signal in TERM INT HUP; do
  [ $signal = TERM ] || does daemon start --background --input-devices "$work/input"
  kill -$signal "$(b status | sed -n 's/.*pid \([0-9]*\).*/\1/p')"
  for _ in $(seq 100); do [ -e "$work/run/bloodbend/daemon.sock" ] || break; sleep 0.05; done
  [ ! -e "$work/run/bloodbend/daemon.sock" ] || fail "SIG$signal leaves cleanly" ""
  checks=$((checks + 1))
done

echo "ok: $((checks + 7)) checks"
