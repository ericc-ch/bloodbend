theirs=$(opened gnome-text-editor)
does compositor start headless --name open --type wland --size 800x600
no "an app that runs only once opens its window where it runs" "it may have used an old window, also one of another compositor" b launch --compositor open -- gnome-text-editor
has "a compositor shares the D-Bus unless you say so" '"isolatedDbus":null' compositor open
does compositor stop --name open

bus=unix:path=$XDG_RUNTIME_DIR/bloodbend/apart.bus
on_bus() { grep -lzxF "DBUS_SESSION_BUS_ADDRESS=$bus" /proc/[0-9]*/environ 2> /dev/null || true; }
does compositor start headless --name apart --type wland --size 800x600 --isolated-dbus
has "its D-Bus is in the list" "\"isolatedDbus\":\"$bus\"" compositor apart
ours=$(opened_on apart gnome-text-editor)
does window wait-for-text --window "$ours" --text "New Document"
does window close --window "$ours"
waits closed "$ours"
listed "$theirs" || fail "the user's window stays" "$(b window list)"
for _ in $(seq 100); do [ -z "$(on_bus)" ] && break; sleep 0.05; done
DBUS_SESSION_BUS_ADDRESS=$bus gdbus call --session --dest org.gnome.TextEditor --object-path /org/gnome/TextEditor --method org.freedesktop.Application.Activate '{}' > /dev/null
waits sh -c "bloodbend window list | grep -q '\"id\":\"apart:.*TextEditor'"
does compositor stop --name apart
for _ in $(seq 100); do [ -z "$(on_bus)" ] && break; sleep 0.05; done
[ -z "$(on_bus)" ] || fail "its apps end with it" "$(on_bus)"
does window close --window "$theirs"

told_bus() {
  local way=$1 name=$2 window
  shift 2
  does compositor start "$way" --name "$name" --isolated-dbus "$@"
  window=$(opened_on "$name" sh -c "echo \"\$DBUS_SESSION_BUS_ADDRESS\" > '$work/bus'; exec zenity --entry --title=Bus --text=x")
  has "apps on $name use its D-Bus" "unix:path=$XDG_RUNTIME_DIR/bloodbend/$name.bus" cat "$work/bus"
  does window wait-for-text --window "$window" --text Cancel
  does compositor stop --name "$name"
}
told_bus headless apart-sway --type sway --size 800x600
told_bus windowed apart-niri --type niri --in niri
has "a program starts one" "started apart" b execute --code "return await tools.compositor.start.headless({ name: 'apart', type: 'wland', size: { w: 800, h: 600 }, isolatedDbus: true, stopWithProgram: true })"
