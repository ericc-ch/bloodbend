dialog=$(opened zenity --entry --title=Ask --text="Your name")
does window wait-for-text --window "$dialog" --text Cancel
does control fill --ref "$(ref "$dialog" '"role":"text box"')" --text 'Zoë "q" 😀'
has "filling a field" '"text":"Zoë \"q\" 😀"' b window read --window "$dialog"
does window focus --window "$dialog"
does keyboard press --window "$dialog" --keys ctrl+a
does keyboard type --window "$dialog" --text 'né{<|>}~ ñ 日本 😀'
has "typing any character" '"text":"né{<|>}~ ñ 日本 😀"' b window read --window "$dialog"
has "filtering a snapshot" "Cancel" b window read --window "$dialog" --only-controls --containing cANCEL
does keyboard fill --window "$dialog" --ref "$(ref "$dialog" '"role":"text box"')" --text again
has "a GTK 4 field that has the focus is filled with the keyboard" '"role":"text box","name":"Your name","text":"again"' b control find --window "$dialog" --role "text box" --name "Your name"
cancel=$(ref "$dialog" Cancel)
has "finding a control" "{\"ref\":\"$cancel\",\"role\":\"button\",\"name\":\"Cancel\"" b control find --window "$dialog" --role button --name Cancel
no "one that isn't there names the others" "has no button \\\"Save\\\". It has: " b control find --window "$dialog" --role button --name Save
no "another spelling is another name" "$cancel (button" b control find --window "$dialog" --role button --name cancel
no "nothing like it" "no control with that role or that name" b control find --window "$dialog" --role slider --name Volume
twins=$(opened zenity --forms --title=Twins --add-entry=Same --add-entry=Same)
does window wait-for-text --window "$twins" --text Same
no "two of them are never picked from" "2 times text box" b control find --window "$twins" --role "text box" --name Same
does window close --window "$twins"
does window focus --window "$dialog"
no "keys go only to the focused window" "the focus is on window $dialog" b keyboard press --window "$calc" --keys a
no "an unknown key" "isn't a key" b keyboard press --window "$dialog" --keys nope
no "a click outside the screen" "is outside" b mouse click --window "$dialog" --x 99999 --y 1

