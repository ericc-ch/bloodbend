x11=$(opened env GDK_BACKEND=x11 zenity --entry --title=X11 --text=x)
does window wait-for-text --window "$x11" --text Cancel
has "an X11 window is read by its title" '"role":"button","name":"OK"' b window read --window "$x11"
does window close --window "$x11"
