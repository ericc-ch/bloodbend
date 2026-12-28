input_seen() { seen | awk '/key: /{ match($0, /key: [0-9]+; state: [01]/); split(substr($0, RSTART, RLENGTH), a, /[:;] ?/); printf "%s%s ", a[2], a[4] ~ 1 ? "down" : "up" } /button: [0-9]+ \(/{ printf "%s%s ", /left/ ? "left" : "other", /pressed/ ? "down" : "up" } /frame$/{ next } /motion: /{ if (last != "motion") printf "move "; last = "motion"; next } { last = "" }'; }
comes() { local name=$1 want=$2; for _ in $(seq 100); do input_seen | grep -qE "$want" && { checks=$((checks + 1)); return; }; sleep 0.05; done; fail "$name: $(input_seen), not $want" "$(seen | tail -20)"; }
shift_is() { local name=$1 want=$2; for _ in $(seq 100); do [ "$(seen | grep -oE 'depressed: [0-9]+' | tail -1)" = "depressed: $want" ] && { checks=$((checks + 1)); return; }; sleep 0.05; done; fail "$name" "$(seen | tail -20)"; }

holding_in() {
  local on=$1 events=$work/held-$1 window over size x y
  size=$(size_of "$on")
  x=$((${size%x*} / 4)) y=$((${size#*x} * 3 / 4))
  window=$(opened_on "$on" sh -c "exec stdbuf -oL wev > $events")
  [ "$on" = held ] || { niri msg action move-window-to-tiling --id "${window#niri:}"; niri msg action set-window-width --id "${window#niri:}" 100%; }
  does window focus --window "$window"
  waits grep -q 'wl_keyboard.* enter' "$events"
  mark
  has "a key is held on $on" "holding w for at most 20000 ms" b keyboard down --window "$window" --keys w --release-after-ms 20000
  does mouse click --window "$window" --x $x --y $y
  does keyboard press --window "$window" --keys space
  no "it can't be held twice" "w is already held in window $window" b keyboard down --window "$window" --keys w --release-after-ms 1000
  no "or pressed" "w is already held in window $window" b keyboard press --window "$window" --keys w
  no "and typing would garble" "which would change what is typed" b keyboard type --window "$window" --text hi
  does keyboard up --window "$window" --keys w
  comes "a click and a key while another is held" '^25down (move )*leftdown leftup 65down 65up 25up $'
  no "a key that isn't held any more" "w isn't held in window $window: \`up\` let go of it" b keyboard up --window "$window" --keys w
  no "a key that never was" "e isn't held in window $window" b keyboard up --window "$window" --keys e

  mark
  does keyboard down --window "$window" --keys shift --release-after-ms 1500
  does keyboard press --window "$window" --keys a
  does keyboard press --window "$window" --keys shift+b
  shift_is "a held shift outlasts a shortcut with shift" 00000001
  shift_is "and is let go when its time runs out" 00000000
  count "it changed the key" 'sym: A ' 2
  no "which the next one says" "shift isn't held in window $window: its 1500 ms ran out" b keyboard up --window "$window" --keys shift

  mark
  does mouse down --window "$window" --x $x --y $y --release-after-ms 20000
  does mouse move --window "$window" --x $((x + 60)) --y $((y + 20))
  does mouse move --window "$window" --x $((x - 60)) --y $((y + 40))
  no "a button that's held can't click" "the left button is already held" b mouse click --window "$window" --x $((x - 60)) --y $((y + 40))
  does mouse up --window "$window"
  comes "a drag in steps" 'leftdown move leftup $'

  mark
  no "a program that fails" "oops" b execute --code "await tools.mouse.down({ window: '$window', x: $x, y: $y, releaseAfterMs: 20000 }); await tools.keyboard.down({ window: '$window', keys: 'd', releaseAfterMs: 20000 }); throw new Error('oops')"
  comes "lets go of what it held" 'leftdown 40down (leftup 40up|40up leftup) $'
  no "and says so" "d isn't held in window $window: the program that pressed it ended" b keyboard up --window "$window" --keys d
  has "a program holds and lets go" "let go of the right button" b execute --code "const window = '$window'; await tools.mouse.down({ window, x: $x, y: $y, button: 'right', releaseAfterMs: 20000 }); return (await tools.mouse.up({ window, button: 'right' })).text"

  mark
  bloodbend execute --code "await tools.keyboard.down({ window: '$window', keys: 'x', releaseAfterMs: 60000 }); await tools.sleep({ ms: 60000 })" > /dev/null &
  program=$!
  comes "a program that holds a key" '^53down $'
  kill -9 $program
  wait $program 2> /dev/null || true
  comes "and is killed lets go" '^53down 53up $'

  mark
  does keyboard down --window "$window" --keys x --release-after-ms 20000
  does stop
  comes "stop lets go" '^53down 53up $'
  does resume
  no "and that's said" "x isn't held in window $window: the user pressed stop" b keyboard up --window "$window" --keys x

  does keyboard down --window "$window" --keys ctrl --release-after-ms 20000
  over=$(opened_on "$on" zenity --entry --title=Over --text=x)
  no "losing the focus lets go" "ctrl isn't held in window $window: the window lost the focus" b keyboard up --window "$window" --keys ctrl
  does keyboard type --window "$over" --text plain
  does window wait-for-text --window "$over" --text plain
  does window close --window "$over"
  does window focus --window "$window"
  does keyboard press --window "$window" --keys a
  shift_is "and ctrl doesn't stick" 00000000
  does keyboard down --window "$window" --keys x --release-after-ms 20000
  does window close --window "$window"
  waits closed "$window"
  no "nor in a window that closed" "x isn't held in window $window: the window closed" b keyboard up --window "$window" --keys x
}
does compositor start headless --name held --type wland --size 1000x700
holding_in held
does compositor stop --name held
holding_in niri
no "a hold has a time limit" "--release-after-ms <MS>" b keyboard down --window "$viewer" --keys w
no "of at most a minute" "1 to 60000 milliseconds" b mouse down --window "$viewer" --x 1000 --y 600 --release-after-ms 60001
