
has "the version" "version" sh -c 'bloodbend --version | grep -qE "^[0-9]+\.[0-9]+\.[0-9]+\+[0-9a-z-]+$" && echo version'
printf 'return 6 * 7\n' > "$work/program.js"
has "a program from a file" '"value":42' b execute --file "$work/program.js"

has "the windows" '"appId":"org.gnome.Calculator"' b window list
has "an action" '{"text":"focused window ' b window focus --window "$calc"
has "a text that isn't there is gone" waitedMs b window wait-for-text-gone --window "$calc" --text "not there"
no "a text that stays" 'still showed \"Undo\"' b window wait-for-text-gone --window "$calc" --text Undo --timeout-ms 200
no "a text that never comes" "didn't show" b window wait-for-text --window "$calc" --text "not there" --timeout-ms 200
no "a wait that is too long" "wait at most 60000" b window wait-for-text --window "$calc" --text 8 --timeout-ms 70000
does keyboard type --window "$calc" --text 8

has "a program uses the other window tools" '[false,true,true]' b execute --file - <<X
const window = '$dialog';
await tools.window.focus({ window });
const { ref } = (await tools.window.read({ window, containing: "text box" })).controls[0];
await tools.control.fill({ ref, text: "swapped" });
await tools.control.focus({ ref });
await tools.window.waitForTextGone({ window, ref, text: "日本" });
const { controls } = await tools.window.read({ window });
const picture = await tools.window.screenshot({ window });
return [(await tools.status()).stopped, controls.some((one) => one.text === "swapped"), picture.w > 0];
X

mark
has "a program moves, scrolls and drags" '["moved the mouse to 700,500","scrolled at 700,500","dragged to 800,500"]' b execute --file - <<X
const window = '$viewer';
await tools.window.focus({ window });
const moved = await tools.mouse.move({ window, x: 700, y: 500 });
const scrolled = await tools.mouse.scroll({ window, x: 700, y: 500, down: 1 });
const dragged = await tools.mouse.drag({ window, from: { x: 700, y: 500 }, to: { x: 800, y: 500 } });
return [moved.text, scrolled.text, dragged.text];
X
waits happened 1 'button: 272 .*released'
count "the program's drag" 'button: 272 .*released' 1
count "the program's wheel" 'axis: 0 \(vertical\), value120: 120' 1

does stop
has "windows can be listed while stopped" "org.gnome.Calculator" b window list
has "the screen can be seen while stopped" '"monitor":' b screen screenshot --compositor niri
no "a window can't be read while stopped" "the user pressed stop" b window read --window "$calc"
no "or pictured while stopped" "the user pressed stop" b window screenshot --window "$calc"
does resume
does window focus --window "$calc"
