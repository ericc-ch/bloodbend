log=$XDG_STATE_HOME/bloodbend/actions.jsonl
grep -q '"action":"type [0-9]* characters in window' "$log" || fail "the log has the actions" ""
if grep -qE 'Zoë|日本' "$log"; then fail "the log must never hold what was typed" ""; fi

does compositor start headless --name brief --type wland --size 800x600
does window focus --window "$viewer"
mark
does keyboard down --window "$viewer" --keys w --release-after-ms 20000
does daemon stop
comes "a daemon that stops lets go first" '^25down 25up $'
no "a daemon that stopped" "daemon start --background" b window list
no "stopping it twice" "isn't running" b daemon stop
no "a daemon that can't start" "DBUS_SESSION_BUS_ADDRESS" env -u DBUS_SESSION_BUS_ADDRESS bloodbend daemon start --background
has "starting it again" '{"pid":' env BLOODBEND_DESKTOP="$work/run" bloodbend daemon start --background
has "a compositor ends with the daemon" 0 sh -c "bloodbend compositor list | grep -c '\"startedByBloodbend\":true' || true"

does daemon stop
has "a restart with the same state folder" '{"pid":' env BLOODBEND_DESKTOP="$work/run" bloodbend daemon start --background
no "a ref from before a restart" "the daemon restarted since it gave $cancel; read the window again" b control click --ref "$cancel"

paused=$(b status | sed -n 's/.*"pid":\([0-9]*\).*/\1/p')
kill -STOP "$paused"
kill -CONT "$paused"
does compositor start headless --name after --type wland --size 800x600
has "a daemon that was paused goes on" "\"pid\":$paused" b status

for signal in TERM INT HUP; do
  [ $signal = TERM ] || does daemon start --background
  kill -$signal "$(b status | sed -n 's/.*"pid":\([0-9]*\).*/\1/p')"
  for _ in $(seq 100); do [ -e "$work/run/bloodbend/daemon.sock" ] || break; sleep 0.05; done
  [ ! -e "$work/run/bloodbend/daemon.sock" ] || fail "SIG$signal leaves cleanly" ""
  checks=$((checks + 1))
done

has "a daemon in a niri session" '{"pid":' env BLOODBEND_DESKTOP="$work/run" XDG_CURRENT_DESKTOP=niri XDG_SESSION_DESKTOP=niri DESKTOP_SESSION=niri bloodbend daemon start --background
does compositor start headless --name plain --type wland --size 800x600
plain=$(opened_on plain sh -c "env > '$work/told'; exec zenity --info --text=told")
if grep -E '^(XDG_CURRENT_DESKTOP|XDG_SESSION_DESKTOP|DESKTOP_SESSION)=' "$work/told"; then fail "apps in a wland aren't told that it's niri" "$(cat "$work/told")"; fi
has "windows can be read" '"cannotRead":[]' b status
rm "$XDG_RUNTIME_DIR"/at-spi/bus*
has "the status says where windows can't be read" '"cannotRead":[{"compositor":"niri","why":"the accessibility service' b status
no "reading without the accessibility service" "status --help" b window read --window "$plain"
