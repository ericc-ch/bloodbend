log=$XDG_STATE_HOME/bloodbend/actions.jsonl
grep -q '"action":"type [0-9]* characters in window' "$log" || fail "the log has the actions" ""
if grep -qE 'Zoë|日本' "$log"; then fail "the log must never hold what was typed" ""; fi

does compositor start --name brief --type wland --size 800x600
does window focus --window "$viewer"
mark
does keyboard down --window "$viewer" --keys w --release-after-ms 20000
does daemon stop
comes "a daemon that stops lets go first" '^25down 25up $'
no "a daemon that stopped" "daemon start --background" b window list
no "stopping it twice" "isn't running" b daemon stop
no "a daemon that can't start" "DBUS_SESSION_BUS_ADDRESS" env -u DBUS_SESSION_BUS_ADDRESS bloodbend daemon start --background
has "starting it again" "running in the background" env BLOODBEND_DESKTOP="$work/run" bloodbend daemon start --background
has "a compositor ends with the daemon" 0 sh -c "bloodbend compositor list | grep -c 'started by bloodbend' || true"

does daemon stop
has "a restart with the same state folder" "running in the background" env BLOODBEND_DESKTOP="$work/run" bloodbend daemon start --background
no "a ref from before a restart" "the daemon restarted since it gave $cancel; read the window again" b control click --ref "$cancel"

for signal in TERM INT HUP; do
  [ $signal = TERM ] || does daemon start --background
  kill -$signal "$(b status | sed -n 's/.*pid \([0-9]*\).*/\1/p')"
  for _ in $(seq 100); do [ -e "$work/run/bloodbend/daemon.sock" ] || break; sleep 0.05; done
  [ ! -e "$work/run/bloodbend/daemon.sock" ] || fail "SIG$signal leaves cleanly" ""
  checks=$((checks + 1))
done
