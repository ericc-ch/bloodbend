dialog=$(opened zenity --entry --title=Ask --text="Your name")
does window wait-for-text --window "$dialog" --text Cancel
does control fill --ref "$(ref "$dialog" '"role":"text box"')" --text 'Zoë "q" 😀'
has "filling a field" '"text":"Zoë \"q\" 😀"' b window read --window "$dialog"
does window focus --window "$dialog"
does keyboard press --window "$dialog" --keys ctrl+a
does keyboard type --window "$dialog" --text 'né{<|>}~ ñ 日本 😀'
has "typing any character" '"text":"né{<|>}~ ñ 日本 😀"' b window read --window "$dialog"
has "filtering a snapshot" "Cancel" b window read --window "$dialog" --only-controls --containing cANCEL
cancel=$(ref "$dialog" Cancel)
no "keys go only to the focused window" "the focus is on window $dialog" b keyboard press --window "$calc" --keys a
no "an unknown key" "isn't a key" b keyboard press --window "$dialog" --keys nope
no "a click outside the screen" "is outside" b mouse click --window "$dialog" --x 99999 --y 1

