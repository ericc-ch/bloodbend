has "a program" '["typed 3 characters",true]' b execute --file - <<X
await tools.window.focus({ window: '$calc' });
const typed = await tools.keyboard.type({ window: '$calc', text: "6*7" });
await tools.keyboard.press({ window: '$calc', keys: "Enter" });
await tools.window.wait_for_text({ window: '$calc', text: "42" });
return [typed.text, (await tools.window.read({ window: '$calc', containing: "text box" })).includes('text="42"')];
X
does control click --ref "$(ref "$calc" '"9"')"
for _ in $(seq 100); do b window read --window "$calc" --containing "text box" | grep -qF 'text="9"' && break; sleep 0.05; done
has "pressing by ref" 'text="9"' b window read --window "$calc" --containing "text box"
does keyboard press --window "$calc" --keys Escape
does keyboard press --window "$calc" --keys Escape

no "a region outside the screen" "is outside" b screen screenshot --compositor niri --region 1,1,99999,5
no "an empty region" "width and height must be at least 1" b screen screenshot --compositor niri --region 0,0,0,5
no "nowhere to save" "the path to save to is empty" b screen screenshot --compositor niri --save-to ''
no "a usage failure as JSON" '{"error":"error: invalid value' b screen screenshot --compositor niri --region bad --json
no "a failure before anything is sent, as JSON" '{"error":"execute takes either --code or --file"}' b execute --json
no "a region that isn't one" "expected four whole numbers" b screen screenshot --compositor niri --region 1,1,x,5
has "a region" "shot.png 90x30" b screen screenshot --compositor niri --region 10,20,90,30 --save-to "$work/shot.png"
for _ in $(seq 25); do does screen screenshot --compositor niri --region 0,0,5,5; done
scaled() { niri msg --json outputs | grep -E "\"scale\":$1(\.0)?[,}]" > /dev/null; }
for scale in 1.5 2 1; do
  niri msg output winit scale "$scale" > /dev/null
  waits scaled "$scale"
  has "a region at scale $scale" "region.png 90x30" b screen screenshot --compositor niri --region 10,20,90,30 --save-to "$work/region.png"
done
[ "$(find "$work/run/bloodbend/shots" -name '*.png' | wc -l)" = 20 ] || fail "only the newest pictures stay" ""

if grep -q '6\*7' "$XDG_STATE_HOME/bloodbend/actions.jsonl"; then fail "the log must never hold what a program typed" ""; fi
