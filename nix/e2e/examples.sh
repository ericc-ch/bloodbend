example() { local name=$1; shift; has "the example $name" "$1" b execute --file "$EXAMPLES/$name.js"; }
mkdir "$work/examples"
pushd "$work/examples" > /dev/null
b --help | sed -n "/<<'JS'/,/^  JS$/p" | sed '1d;$d' > main.js
has "the program in the main help" '"text":"Oslo"' b execute --file main.js
no "stops its compositor" "demo" b compositor stop --name demo

does compositor start headless --name work --type wland --size 1000x700
example controls '"text":"Oslo"'
example waiting '{"saved":true,"error":false}'
example compositors '"title":"Information"'
example programs '{"sorted":["c","b","a",""],"missing":1,"piped":"100","slow":"sleep didn'"'"'t end within 200 ms"}'
has "what a program says about its failure" "/no/such/file" b execute --file "$EXAMPLES/programs.js"
no "a program that isn't there" "nothing-here" b execute --code 'await tools.run({ command: ["nothing-here"] })'
no "a run without a program" "tools.run({ command: string[]" b execute --code 'await tools.run({ command: "ls" })'
has "input that nobody reads" '"value":0' b execute --code 'return (await tools.run({ command: ["true"], stdin: "x".repeat(1000000) })).exitCode'
has "a lot of input and output" '"value":1000000' b execute --code 'return (await tools.run({ command: ["cat"], stdin: "x".repeat(1000000) })).stdout.length'

canvas=$(opened_on work sh -c "exec stdbuf -oL wev > $work/canvas")
does window focus --window "$canvas"
waits grep -q 'wl_keyboard.* enter' "$work/canvas"
canvas_shows() { [ "$(grep -cE "$2" "$work/canvas")" = "$1" ]; }
does execute --file "$EXAMPLES/holding.js"
waits canvas_shows 3 'button: 272 .*released'
waits canvas_shows 1 'key: 50; state: 0'
checks=$((checks + 1))
moves=$(grep -c 'motion: ' "$work/canvas")
does execute --file "$EXAMPLES/drawing.js"
waits canvas_shows 4 'button: 272 .*released'
[ $(($(grep -c 'motion: ' "$work/canvas") - moves)) -ge 59 ] || fail "every point of a line arrives" "$(tail -20 "$work/canvas")"
checks=$((checks + 1))
cat > find-button <<'X'
#!/bin/sh
test -s "$1" && echo '{"x": 510, "y": 220}'
X
chmod +x find-button
example pictures "clicked 510,220"
does compositor stop --name work
popd > /dev/null
