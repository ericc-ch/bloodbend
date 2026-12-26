many=$(printf 'abc %.0s' $(seq 2500))
kill -STOP "$(b window list --json | grep -o "\"id\":$viewer,[^}]*" | grep -o '"pid":[0-9]*' | cut -d: -f2)"
no "a hung app can't be flooded" "type at most 10000 characters" b keyboard type --window "$viewer" --text "$many$many"
kill -CONT "$(b window list --json | grep -o "\"id\":$viewer,[^}]*" | grep -o '"pid":[0-9]*' | cut -d: -f2)"
has "and is still there" "$viewer wev" b window list
keys=$(grep -c 'key: ' "$events")
(until [ "$(grep -c 'key: ' "$events")" -gt $((keys + 200)) ]; do sleep 0.02; done; b stop) > /dev/null &
no "typing that is stopped says how far it got" "of 10000 characters before that" b keyboard type --window "$viewer" --text "$many"
wait $!
does resume
keys=$(grep -c 'key: ' "$events")
(until [ "$(grep -c 'key: ' "$events")" -gt $((keys + 200)) ]; do sleep 0.02; done; human) &
has "typing goes on after a nudge" "typed 10000 characters" b keyboard type --window "$viewer" --text "$many"
wait $!

has "one character" "typed 1 character" b keyboard type --window "$viewer" --text a
no "a character no key has" "is not on the US keyboard" b keyboard press --window "$viewer" --keys é
no "plus written as +" "as in ctrl+plus" b keyboard press --window "$viewer" --keys ctrl++
no "two shortcuts at once" "press one per call" b keyboard press --window "$viewer" --keys 'ctrl+a ctrl+c'
has "other names for keys" "pressed ArrowDown" b keyboard press --window "$viewer" --keys ArrowDown
no "a carriage return" 'replace \r\n with \n' b keyboard type --window "$viewer" --text $'a\r\nb'
has "what a tab does" "moves to the next field" b keyboard type --help
