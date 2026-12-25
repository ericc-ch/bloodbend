# Runs a desktop of its own that nobody sees, with its own bloodbend, until you stop it.
# usage: bloodbend-desktop [--config FILE] [FOLDER]
# Then: source FOLDER/env, and use `bloodbend` as usual.
config=
if [ "${1:-}" = --config ]; then config=$(realpath "$2"); shift 2; fi
dir=$(realpath -m "${1:-$XDG_RUNTIME_DIR/bloodbend-desktop}")
mkdir -p "$dir"; chmod 700 "$dir"
exec 9> "$dir/lock"
flock -n 9 || { echo "a desktop already runs in $dir" >&2; exit 1; }
rm -f "$dir"/niri.*.sock "$dir/env"

started=()
# niri doesn't stop when cage does, and some apps don't stop when niri does. So all of them carry a
# mark, and get told.
# shellcheck disable=SC2329
clean_up() {
  rm -f "$dir/env"
  mapfile -t inside < <(grep -lzxF "BLOODBEND_DESKTOP=$dir" /proc/[0-9]*/environ 2> /dev/null | cut -d/ -f3)
  kill "${started[@]}" "${inside[@]}" 2> /dev/null || true
  wait 2> /dev/null || true
}
trap clean_up EXIT
trap 'exit 0' INT TERM

state=${XDG_STATE_HOME:-$HOME/.local/state}/bloodbend-desktop
unset DISPLAY WAYLAND_DISPLAY NIRI_SOCKET NO_AT_BRIDGE GTK_A11Y AT_SPI_BUS_ADDRESS
export XDG_RUNTIME_DIR=$dir DBUS_SESSION_BUS_ADDRESS="unix:path=$dir/bus"

# This bus can only start the accessibility services. The usual one would also start a second
# keyring on the user's files.
GSETTINGS_BACKEND=memory ATSPI_DBUS_IMPLEMENTATION=dbus-daemon dbus-daemon --config-file="$BUS_CONFIG" --nofork --nopidfile --address="$DBUS_SESSION_BUS_ADDRESS" 9>&- &
started+=($!)
BLOODBEND_DESKTOP=$dir WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 cage -- niri -c "$NIRI_CONFIG" > "$dir/niri.log" 2>&1 9>&- &
started+=($!)

for _ in $(seq 100); do
  socket=$(find "$dir" -name 'niri.*.sock' -print -quit)
  [ -n "$socket" ] && [ -S "$dir/bus" ] && break
  sleep 0.05
done
[ -n "$socket" ] || { echo "niri didn't start; see $dir/niri.log" >&2; exit 1; }
# The socket is called niri.<display>.<pid>.sock.
display=$(basename "$socket" | cut -d. -f2)
export NIRI_SOCKET=$socket WAYLAND_DISPLAY=$display
# Chromium only describes itself while this is on.
dbus-send --session --print-reply --dest=org.a11y.Bus /org/a11y/bus org.freedesktop.DBus.Properties.Set \
  string:org.a11y.Status string:IsEnabled variant:boolean:true > /dev/null

if [ -z "$config" ]; then
  config=$dir/config.toml
  # Nobody sits at this desktop, so there is no mouse or keyboard to watch.
  echo 'input_devices = ""' > "$config"
fi
XDG_STATE_HOME=$state bloodbend serve --config "$config" 9>&- &
started+=($!)
for _ in $(seq 100); do bloodbend status > /dev/null 2>&1 && break; sleep 0.05; done
bloodbend status > /dev/null

cat > "$dir/env.new" <<X
export XDG_RUNTIME_DIR='$dir' DBUS_SESSION_BUS_ADDRESS='$DBUS_SESSION_BUS_ADDRESS' NIRI_SOCKET='$NIRI_SOCKET' WAYLAND_DISPLAY='$WAYLAND_DISPLAY'
unset DISPLAY NO_AT_BRIDGE GTK_A11Y
X
mv "$dir/env.new" "$dir/env"
echo "ready: source $dir/env"
wait -n || true
echo "part of the desktop stopped; see $dir/niri.log" >&2
exit 1
