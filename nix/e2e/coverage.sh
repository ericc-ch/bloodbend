
has "the version" "version" sh -c 'bloodbend --version | grep -qE "^[0-9]+\.[0-9]+\.[0-9]+\+[0-9a-z-]+$" && echo version'
has "the desktop's environment finds its bloodbend" "/bin/bloodbend" env PATH=/nowhere "$BASH" -c "source '$work/run/env'; command -v bloodbend"
printf 'return 6 * 7\n' > "$work/program.js"
has "a program from a file" "42" b execute --file "$work/program.js"

has "windows as JSON" '"app_id":"org.gnome.Calculator"' b window list --json
has "a read as JSON" '{"id":"r' b window read --window "$calc" --json
has "the status as JSON" '"stopped":false' b status --json
has "a screenshot as JSON" '"monitor":"' b screen screenshot --json
has "an action as JSON" '{"text":"focused window ' b window focus --window "$calc" --json
has "a text that isn't there is gone" "waited" b window wait-for-text-gone --window "$calc" --text "not there"
no "a text that stays" 'still showed "Undo"' b window wait-for-text-gone --window "$calc" --text Undo --timeout-ms 200
no "a text that never comes" "didn't show" b window wait-for-text --window "$calc" --text "not there" --timeout-ms 200
no "a wait that is too long" "wait at most 60000" b screen wait-until-still --timeout-ms 70000
shot=$(b screen screenshot | sed -n 's/^id: //p')
does keyboard type --window "$calc" --text 8
does screen wait-until-still
has "what changed on screen" "changed at" b screen read-changes --since "$shot"

mako > "$work/mako.log" 2>&1 &
mako=$!
for _ in $(seq 100); do makoctl list > /dev/null 2>&1 && break; sleep 0.05; done
has "notifying the user" "notified the user" b notify-user --message "your turn"
has "the notification arrives" "Your agent needs you" makoctl list

has "a program uses the other window tools" '[false,true,true,true,true]' b execute --file - <<X
const window = $dialog;
await tools.window.focus({ window });
const ref = (await tools.window.read({ window, containing: "text box" })).text.match(/ref=(e[\d-]+)/)[1];
const before = await tools.window.read({ window });
const shot = await tools.screen.screenshot();
await tools.control.fill({ ref, text: "swapped" });
await tools.control.focus({ ref });
await tools.window.wait_for_text_gone({ window, text: "日本" });
await tools.screen.wait_until_still();
const read = (await tools.window.read_changes({ since: before.id })).text;
const seen = (await tools.screen.read_changes({ since: shot.id })).changes;
const picture = await tools.window.screenshot({ window });
const told = await tools.notify_user({ message: "done" });
return [(await tools.status()).stopped, read.includes("swapped"), seen.length > 0, picture.w > 0, told.startsWith("notified the user")];
X
kill "$mako"
wait "$mako" 2> /dev/null || true

mark
has "a program moves, scrolls and drags" '["moved the mouse to 700,500","scrolled","dragged to 800,500"]' b execute --file - <<X
const window = $viewer;
await tools.window.focus({ window });
const moved = await tools.mouse.move({ window, x: 700, y: 500 });
const scrolled = await tools.mouse.scroll({ window, x: 700, y: 500, down: 1 });
const dragged = await tools.mouse.drag({ window, from: { x: 700, y: 500 }, to: { x: 800, y: 500 } });
return [moved.text, scrolled.text, dragged.text];
X
for _ in $(seq 100); do [ "$(seen | grep -cE 'button: 272 .*released')" = 1 ] && break; sleep 0.05; done
count "the program's drag" 'button: 272 .*released' 1
count "the program's wheel" 'axis: 0 \(vertical\), value120: 120' 1

shot=$(b screen screenshot | sed -n 's/^id: //p')
does stop
has "windows can be listed while stopped" "org.gnome.Calculator" b window list
has "the screen can be seen while stopped" "monitor: " b screen screenshot
has "and compared while stopped" "id: s" b screen read-changes --since "$shot"
no "a window can't be read while stopped" "the user pressed stop" b window read --window "$calc"
no "or pictured while stopped" "the user pressed stop" b window screenshot --window "$calc"
no "or waited for until still" "the user pressed stop" b screen wait-until-still
does resume
does window focus --window "$calc"
