cat > "$work/page.html" <<'X'
<html style="height: 100%" onclick="if (event.ctrlKey) document.title = 'ctrl was held'" onkeydown="if (event.key == 'F2') document.querySelector('input').hidden = true" onmousemove="if (event.clientY > 300) document.title = 'hovered'">
<button onclick="document.title = 'pressed'">Save me</button><input aria-label="Your name">
<textarea aria-label="Long" oninput="document.title = 'length ' + value.length"></textarea>
<button onclick="spinning = !spinning; spin()">Spin</button><div id="dot" style="width: 16px; height: 16px; background: red"></div>
<script>let spinning = false, at = 0; function spin() { if (!spinning) return; dot.style.marginLeft = (at = (at + 4) % 200) + 'px'; requestAnimationFrame(spin) }</script>
X
page=$(opened chromium --user-data-dir="$work/chromium" --no-first-run --ozone-platform=wayland "$work/page.html")
does window wait-for-text --window "$page" --text "Save me"
does window focus --window "$calc"
does control click --ref "$(ref "$page" "Save me")"
does window wait-for-text --window "$page" --text pressed
has "Chromium needs no flag, and keeps to the background" "$calc org.gnome.Calculator" sh -c "bloodbend window list | grep focused"

hidden=$(b launch --background --compositor niri -- zenity --entry --title=Quiet --text=x | grep -o 'window niri:[0-9]*' | cut -d' ' -f2)
has "a background launch keeps the focus where it was" "$calc org.gnome.Calculator" sh -c "bloodbend window list | grep focused"
has "its window is hidden" "hidden" sh -c "bloodbend window list | grep '^$hidden '"
does window wait-for-text --window "$hidden" --text Cancel
does window screenshot --window "$hidden" --save-to "$work/before.png"
does control fill --ref "$(ref "$hidden" "text box")" --text changed
has "a picture of a hidden window" "hidden.png" b window screenshot --window "$hidden" --save-to "$work/hidden.png"
[ "$(head -c 4 "$work/hidden.png" | tail -c 3)" = PNG ] || fail "the picture is a PNG" ""
if cmp -s "$work/before.png" "$work/hidden.png"; then fail "the picture is up to date" ""; fi
no "a picture of no window" "there is no window niri:999999" b window screenshot --window niri:999999
does window close --window "$hidden"
has "a program can launch in the background" "true" b execute --code "const { window } = await tools.launch({ compositor: 'niri', command: ['zenity', '--info', '--text=hi'], background: true }); await tools.window.close({ window }); return (await tools.window.list()).find(w => w.focused).id === '$calc'"
does window focus --window "$page"
no "a program that does not exist" "there is no program nothing-here" b launch --compositor niri -- nothing-here
no "launch only vouches for its own window" "can't tell which window" b launch --compositor niri -- chromium --user-data-dir="$work/chromium" --ozone-platform=wayland --new-window about:blank
does window close --window "$(b window list | grep about:blank | cut -d' ' -f1)"


does window focus --window "$calc"
late=$(b launch --background --compositor niri -- kitty -o confirm_os_window_close=0 sh -c "sleep 60" | grep -o 'window niri:[0-9]*' | cut -d' ' -f2)
sleep 1
has "a background program can't ask for the focus after its window opened" "$calc org.gnome.Calculator" sh -c "bloodbend window list | grep focused"
does window screenshot --window "$late"
does window close --window "$late"
has "nor does a picture of it or closing it move the focus" "$calc org.gnome.Calculator" sh -c "bloodbend window list | grep focused"
