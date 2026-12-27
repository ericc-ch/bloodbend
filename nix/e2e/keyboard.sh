many=$(printf 'abc %.0s' $(seq 2500))
no "a text over the limit" "at most 10000 characters a call, so nothing was typed; use \`keyboard insert\`" b keyboard type --window "$viewer" --text "$many$many" --instant
keys=$(grep -c 'key: ' "$events")
(until [ "$(grep -c 'key: ' "$events")" -gt $((keys + 200)) ]; do sleep 0.02; done; b stop) > /dev/null &
no "typing that is stopped says how far it got" "of 10000 characters before that" b keyboard type --window "$viewer" --text "$many" --instant
wait $!
does resume
mark
does keyboard type --window "$viewer" --text "$many" --instant
waits happened 10000 'key: .*state: 1'
count "a long text arrives whole" 'key: .*state: 1' 10000

no "a long text at a person's pace" "at most 300 characters a call at a person's pace, so nothing was typed" b keyboard type --window "$viewer" --text "${many:0:301}"
keys=$(grep -c 'key: ' "$events")
no "a window with no text field takes no insert" "nothing was inserted; use \`keyboard type\`" b keyboard insert --window "$viewer" --text x
[ "$(grep -c 'key: ' "$events")" = "$keys" ] || fail "and no key is pressed for it" "$(tail -20 "$events")"

no "a character no key has" "is not on the US keyboard" b keyboard press --window "$viewer" --keys é
no "plus written as +" "as in ctrl+plus" b keyboard press --window "$viewer" --keys ctrl++
no "two shortcuts at once" "press one per call" b keyboard press --window "$viewer" --keys 'ctrl+a ctrl+c'
has "other names for keys" "pressed ArrowDown" b keyboard press --window "$viewer" --keys ArrowDown
no "a carriage return" 'replace \\r\\n with \\n' b keyboard type --window "$viewer" --text $'a\r\nb'
