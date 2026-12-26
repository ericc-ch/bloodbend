calc=$(opened gnome-calculator)
does window wait-for-text --window "$calc" --text Undo
has "a program" '["typed 3 characters",true]' b execute --file - <<X
await tools.window.focus({ window: $calc });
const typed = await tools.keyboard.type({ window: $calc, text: "6*7" });
await tools.keyboard.press({ window: $calc, keys: "Enter" });
await tools.window.wait_for_text({ window: $calc, text: "42" });
return [typed.text, (await tools.window.read({ window: $calc, containing: "text box" })).text.includes('text="42"')];
X
does control click --ref "$(ref "$calc" '"9"')"
has "pressing by ref" 'text="9"' b window read --window "$calc" --containing "text box"
look=$(b window read --window "$calc" | sed -n 's/^id: //p')
has "a window that didn't change" "nothing changed" b window read-changes --since "$look"
does keyboard press --window "$calc" --keys Escape
has "what changed in a window" '+' b window read-changes --since "$look"
no "changes since a read that never was" "no read r999" b window read-changes --since r999
does keyboard press --window "$calc" --keys Escape

does screen wait-until-still
no "a region outside the screen" "is outside" b screen screenshot --region 1,1,99999,5
no "an empty region" "width and height must be at least 1" b screen screenshot --region 0,0,0,5
no "nowhere to save" "the path to save to is empty" b screen screenshot --save-to ''
no "a usage failure as JSON" '{"error":"error: invalid value' b screen screenshot --region bad --json
no "a failure before anything is sent, as JSON" '{"error":"execute takes either --code or --file"}' b execute --json
no "a region that isn't one" "expected four whole numbers" b screen screenshot --region 1,1,x,5
has "a region" "shot.png 90x30" b screen screenshot --region 10,20,90,30 --save-to "$work/shot.png"
for _ in $(seq 25); do does screen screenshot --region 0,0,5,5; done
for scale in 1.5 2 1; do
  niri msg output winit scale "$scale" > /dev/null
  does screen wait-until-still
  has "a region at scale $scale" "region.png 90x30" b screen screenshot --region 10,20,90,30 --save-to "$work/region.png"
done
[ "$(find "$work/run/bloodbend/shots" -name '*.png' | wc -l)" = 20 ] || fail "only the newest pictures stay" ""
has "a screenshot names its monitor" "monitor: " b screen screenshot
shot=$(b screen screenshot | sed -n 's/^id: //p')
has "nothing changed on screen" "nothing changed on screen" b screen read-changes --since "$shot"
no "changes since a screenshot that never was" "no screenshot s999" b screen read-changes --since s999
has "seeing what an action changed" "changed at" b keyboard type --window "$calc" --text 123 --show-changes
chmod 500 "$work/run/bloodbend/shots"
has "an action that was done is not a failure when its picture fails" "that is done, but what it changed can't be shown" b keyboard type --window "$calc" --text 4 --show-changes
chmod 700 "$work/run/bloodbend/shots"


no "a control with nothing to press says so" "can't be pressed by ref" b control click --ref "$(ref "$calc" "text box")"
no "a GTK 4 control that can't take the keyboard says what to do" "keyboard press --keys Tab" b control focus --ref "$(ref "$calc" '"7"')"
does control click --ref "$(ref "$calc" 'toggle button "Main Menu"')"
has "GTK 4 menu items have their names" 'menu item "New Window"' b window read --window "$calc"
does keyboard press --window "$calc" --keys Escape
