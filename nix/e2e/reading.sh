long="$(printf 'a%.0s' $(seq 250)) NEEDLE say \"hi\" C:\\x"
does control fill --ref "$(ref "$dialog" "text box")" --text "$long"
has "a cut says how long the text is" "[cut, ${#long} characters]" b window read --window "$dialog"
has "filtering sees past the cut" "text box" b window read --window "$dialog" --containing NEEDLE
has "filtering by quotes" "text box" b window read --window "$dialog" --containing 'say "hi"'
has "filtering by a backslash" "text box" b window read --window "$dialog" --containing 'C:\x'
entry=$(ref "$dialog" NEEDLE)
has "all of a control's text" "$long" b control read --ref "$entry"
has "all of a control's text in a program" "true" b execute --code "return (await tools.control.read({ ref: '$entry' })).text.endsWith('x')"
before=$(b window read --window "$dialog" | sed -n 's/^id: //p')
does control fill --ref "$entry" --text "${long/NEEDLE/CHANGE}"
has "a change past the cut" "+" b window read-changes --since "$before"
has "a text in JSON has no line break" ' ms"}' b window wait-for-text --window "$dialog" --text CHANGE --json

does window focus --window "$calc"
does control click --ref "$(ref "$calc" 'toggle button "Main Menu"')"
does window wait-for-text --window "$calc" --text "Result Format"
item=$(b window read --window "$calc" | grep -m1 -F 'menu item "New Window" [' | grep -o 'e[0-9]*-[0-9]*')
does keyboard press --window "$calc" --keys Escape
does window wait-for-text-gone --window "$calc" --text "Result Format"
does window read --window "$calc"
has "a ref outlives a read that doesn't show its control" "still exists, but" sh -c "bloodbend control read --ref $item 2>&1 || true"
look=$(b window read --window "$calc" | sed -n 's/^id: //p')
