does window focus --window "$calc"
no "a control with nothing to press says so" "can't be pressed by ref" b control click --ref "$(ref "$calc" "text box")"
no "a GTK 4 control that can't take the keyboard says what to do" "keyboard press --keys Tab" b control focus --ref "$(ref "$calc" '"7"')"
does control click --ref "$(ref "$calc" 'toggle button "Main Menu"')"
does window wait-for-text --window "$calc" --text "New Window"
has "GTK 4 menu items have their names" 'menu item "New Window"' b window read --window "$calc"
does keyboard press --window "$calc" --keys Escape
