long="$(printf 'a%.0s' $(seq 250)) NEEDLE say \"hi\" C:\\x"
does control fill --ref "$(ref "$dialog" '"role":"text box"')" --text "$long"
has "a cut says how long the text is" "\"text_cut_from\":${#long}" b window read --window "$dialog"
has "filtering sees past the cut" "text box" b window read --window "$dialog" --containing NEEDLE
has "filtering by quotes" "text box" b window read --window "$dialog" --containing 'say "hi"'
has "filtering by a backslash" "text box" b window read --window "$dialog" --containing 'C:\x'
entry=$(ref "$dialog" text_cut_from)
has "all of a control's text" "NEEDLE say \\\"hi\\\" C:\\\\x" b control read --ref "$entry"
has "all of a control's text in a program" "true" b execute --code "return (await tools.control.read({ ref: '$entry' })).text.endsWith('x')"
does control fill --ref "$entry" --text "${long/NEEDLE/CHANGE}"
has "waiting for one control's text" '{"waited_ms":' b window wait-for-text --window "$dialog" --ref "$entry" --text CHANGE
no "a text that is only elsewhere in the window" "$entry didn't show \\\"Cancel\\\"" b window wait-for-text --window "$dialog" --ref "$entry" --text Cancel --timeout-ms 200
has "a text that another control still shows" waited_ms b window wait-for-text-gone --window "$dialog" --ref "$entry" --text Cancel
no "a control of another window" "$entry is in window $dialog, not in $calc" b window wait-for-text --window "$calc" --ref "$entry" --text CHANGE

does window focus --window "$calc"
does control click --ref "$(ref "$calc" '"role":"toggle button","name":"Main Menu"')"
does window wait-for-text --window "$calc" --text "Result Format"
item=$(b window read --window "$calc" | grep -F '"role":"menu item","name":"New Window","ref"' | grep -oE 'e[0-9]+-[0-9]+' | head -1)
does keyboard press --window "$calc" --keys Escape
does window wait-for-text-gone --window "$calc" --text "Result Format"
does window read --window "$calc"
has "a ref outlives a read that doesn't show its control" "still exists, but" sh -c "bloodbend control read --ref $item 2>&1 || true"
