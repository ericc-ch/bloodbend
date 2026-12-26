b launch --compositor niri -- env GDK_BACKEND=x11 zenity --entry --title=X11 --text=x > /dev/null 2>&1 || true
x11=$(b window list | grep '"X11"' | cut -d' ' -f1)
does window wait-for-text --window "$x11" --text Cancel
has "an X11 window is read by its title" 'button "OK"' b window read --window "$x11"
does window close --window "$x11"
