does compositor start headless --name pob --type wland --size 1000x700
has "a compositor in the list" '"w":1000,"h":700,"startedByBloodbend":true' b compositor list
has "its WAYLAND_DISPLAY" "\"waylandDisplay\":\"$XDG_RUNTIME_DIR/bloodbend/pob.wayland\"" b compositor list
has "niri's WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" compositor niri
has "niri is attached" '"startedByBloodbend":false' compositor niri
has "what can be started" '{"type":"sway","version":"sway 1.' b compositor list
has "and how" '"start":["headless","windowed"],"x11Apps":null},{"type":"niri","version":"niri 26' b compositor list
has "the cage around niri is found too" '"cannotControl":["cage"]' b compositor list
no "a name that's taken" "there already is a compositor pob" b compositor start headless --name pob --type wland --size 1000x700
no "niri's name is for niri" "for compositors that bloodbend finds running" b compositor start headless --name niri --type wland --size 1000x700
no "a name with a space" "lowercase letters, digits and - only" b compositor start headless --name "a b" --type wland --size 1000x700
no "a type that isn't one" "expected one of: wland, sway" b compositor start headless --name other --type mutter --size 1000x700
no "a screen needs a size" "--size <WxH>" b compositor start headless --name other --type wland
no "a wland is never a window" "expected one of: sway, niri, hyprland" b compositor start windowed --name other --type wland --in niri
no "a screen of no width" "1 to 8192 pixels" b compositor start headless --name other --type wland --size 0x700
no "a launch says where" "--compositor <NAME>" b launch -- zenity
no "a compositor that isn't there" "there is no compositor other" b launch --compositor other -- zenity
no "a window of a compositor that isn't there" "there is no compositor other" b window focus --window other:1
no "niri can't be stopped" "didn't start niri" b compositor stop --name niri

does window focus --window "$calc"
sums=$(opened_on pob gnome-calculator)
[ "$sums" = pob:1 ] || fail "each compositor numbers its windows from 1" "$sums"
does window wait-for-text --window "$sums" --text Undo
has "a launch elsewhere leaves niri's focus" "\"id\":\"$calc\",\"appId\":\"org.gnome.Calculator\"" sh -c "bloodbend window list | grep '\"niri:.*\"focused\":true'"
does keyboard type --window "$sums" --text "12+30"
does keyboard press --window "$sums" --keys Return
has "typing on a started compositor" '"text":"42"' b window read --window "$sums" --containing "text box"
if b window read --window "$calc" | grep -qF '"name":"42"'; then fail "the two calculators are read apart" ""; fi
has "its whole screen" "$(picture pob.png 1000x700)" b screen screenshot --compositor pob --save-to "$work/pob.png"
does control click --ref "$(ref "$sums" '"role":"toggle button","name":"Main Menu"')"
does window wait-for-text --window "$sums" --text "Result Format"
does mouse click --window "$sums" --x 30 --y 400
for key in C 7 × 6 =; do has "a click on $key" "clicked " b mouse click --window "$sums" --ref "$(ref "$sums" "\"role\":\"button\",\"name\":\"$key\"")"; done
has "a mouse clicks the right controls" '"text":"42"' b window read --window "$sums" --containing "text box"
does window wait-for-text-gone --window "$sums" --text "Result Format"

display=$(b execute --code 'return (await tools.compositor.list()).compositors.find((c) => c.name === "pob").waylandDisplay' | grep -o '/[^"]*')
WAYLAND_DISPLAY=$display zenity --entry --title=Alone --text=x &
alone=$!
for _ in $(seq 100); do b window list | grep -q '"pob:.*Alone' && break; sleep 0.05; done
has "a program started without bloodbend opens there" "Alone" sh -c "bloodbend window list | grep '\"pob:'"
kill $alone; wait $alone 2> /dev/null || true
for _ in $(seq 100); do b window list | grep -q Alone || break; sleep 0.05; done

quiet=$(opened_on pob zenity --entry --title=Quiet --text=x)
does window focus --window "$sums"
has "a window behind another one is hidden" '"visible":false' sh -c "bloodbend window list | grep '\"$quiet\"'"
no "a window behind gets no keys" "the focus is on window $sums" b keyboard type --window "$quiet" --text x
does window focus --window "$quiet"
does keyboard type --window "$quiet" --text 'né{<|>}~ ñ 日本 😀'
has "typing any character there" '"text":"né{<|>}~ ñ 日本 😀"' b window read --window "$quiet"
does window close --window "$quiet"
waits closed "$quiet"
has "closing one brings back the one behind" '"focused":true' sh -c "bloodbend window list | grep '\"$sums\"'"

old=$(opened_on pob env GDK_BACKEND=x11 zenity --entry --title=Old --text=x)
does window wait-for-text --window "$old" --text Cancel
does keyboard type --window "$old" --text 'é日 ok' --instant
has "typing any character into an X11 window" '"text":"é日 ok"' b window read --window "$old"
does window close --window "$old"

cat > "$work/drop.html" <<'X'
<body style="margin: 0; height: 100%" onclick="if (event.ctrlKey) document.title = 'ctrl was held'">
<div draggable="true" ondragstart="event.dataTransfer.setData('text/plain', 'x')" style="position: absolute; left: 100px; top: 200px; width: 200px; height: 100px; background: red"></div>
<div ondragover="event.preventDefault()" ondrop="event.preventDefault(); document.title = 'dropped'" style="position: absolute; left: 600px; top: 200px; width: 200px; height: 200px; background: blue"></div>
<textarea aria-label="Words"></textarea><p id="dot">moving</p>
<button style="position: absolute; left: 100px; top: 500px" oncontextmenu="event.preventDefault(); document.title = 'right click'">Menu</button>
<button style="position: absolute; left: 300px; top: 500px">Hidden</button><div style="position: absolute; left: 280px; top: 480px; width: 200px; height: 80px; background: green"></div>
<button style="position: absolute; left: 100px; top: 3000px">Below</button>
<script>let at = 0; (function spin() { dot.style.marginLeft = (at = (at + 4) % 200) + 'px'; requestAnimationFrame(spin) })()</script>
X
drop=$(opened_on pob chromium --user-data-dir="$work/drop" --no-first-run "$work/drop.html")
does window wait-for-text --window "$drop" --text Words
does mouse drag --window "$drop" --from 200,350 --to 700,400
does window wait-for-text --window "$drop" --text dropped
does mouse click --window "$drop" --x 500 --y 600 --holding ctrl
does window wait-for-text --window "$drop" --text "ctrl was held"
menu=$(ref "$drop" '"name":"Menu"')
has "a program clicks a control with the right button" "($menu)" b execute --code "return await tools.mouse.click({ window: '$drop', ref: '$menu', button: 'right' })"
does window wait-for-text --window "$drop" --text "right click"
no "a covered control" "covered or scrolled out of sight" b mouse click --window "$drop" --ref "$(ref "$drop" '"name":"Hidden"')"
no "a control below the page" "scroll to it first" b mouse click --window "$drop" --ref "$(ref "$drop" '"name":"Below"')"
does control focus --ref "$(ref "$drop" Words)"
does keyboard insert --window "$drop" --text 'a 😀'
does window wait-for-text --window "$drop" --text 'a 😀'
no "an app that is open elsewhere" "it may have used an old window, also one of another compositor" b launch --compositor niri -- chromium --user-data-dir="$work/drop" about:blank

has "two compositors at once" '["one:1","two:1"]' b execute --file - <<'X'
const use = async (name) => {
  await tools.compositor.start.headless({ name, type: "wland", size: { w: 800, h: 600 } });
  const { window } = await tools.launch({ compositor: name, command: ["zenity", "--entry", "--title=Both", "--text=x"] });
  await tools.window.waitForText({ window, text: "Cancel" });
  await tools.keyboard.type({ window, text: name });
  await tools.window.waitForText({ window, text: name });
  return window;
};
return await Promise.all(["one", "two"].map(use));
X
does compositor stop --name one
has "stopping one leaves the other" '"id":"two:1","appId":"zenity"' b window list

has "stopping one whose app never rests" "stopped pob" timeout 5 bloodbend compositor stop --name pob
no "its windows are gone" "there is no compositor pob" b window focus --window "$sums"
of_pob() { grep -lzxF "WAYLAND_DISPLAY=$work/run/bloodbend/pob.wayland" /proc/[0-9]*/environ 2> /dev/null || true; }
for _ in $(seq 100); do [ -z "$(of_pob)" ] && break; sleep 0.05; done
[ -z "$(of_pob)" ] || fail "its apps end with it" "$(of_pob)"

crash "$(pgrep -f '^[^ ]*wlandr .*two.wayland')"
waits ended two
no "a compositor that died says so" "compositor two is gone" b window focus --window two:1
does compositor stop --name two
has "and can be started again" "started two" b compositor start headless --name two --type wland --size 800x600
opened_on two zenity --entry > /dev/null
has "the windows of one compositor" '{"windows":[
{"id":"two:1","appId":"zenity"' b window list --compositor two
no "only of one that's there" "there is no compositor other" b window list --compositor other
does compositor stop --name two

niri_of() { pgrep -f "^niri -c $work/.*/$1.kdl"; }
does compositor start headless --name outer --type wland --size 1000x700
does compositor start windowed --name inner --type niri --in outer
has "stopping one stops those inside it" "stopped outer, and inner inside it" b compositor stop --name outer
if compositor inner; then fail "and they leave the list" ""; fi
if niri_of inner; then fail "and the computer" ""; fi
does compositor start headless --name outer --type wland --size 1000x700
does compositor start windowed --name inner --type niri --in outer
crash "$(pgrep -f '^[^ ]*wlandr .*outer.wayland')"
waits ended inner
has "one whose outer one died says so" '"gone":"it was in outer, which ended"' compositor inner
if niri_of inner; then fail "it ends then" ""; fi
does compositor stop --name outer
if compositor inner; then fail "both leave the list" ""; fi

does compositor start headless --name busy --type wland --size 800x600
opened_on busy glxgears > /dev/null
waits grep -q shipped "$XDG_RUNTIME_DIR/bloodbend/busy.log"
has "stopping one whose app never stops drawing" "stopped busy" timeout 10 bloodbend compositor stop --name busy

own='await tools.compositor.start.headless({ name: "own", type: "wland", size: { w: 800, h: 600 }, stopWithProgram: true });'
gone() { ! compositor own > /dev/null; }
has "a program with its own compositor" '"value":"own:1"' b execute --code "$own return (await tools.launch({ compositor: 'own', command: ['zenity', '--entry'] })).window"
gone || fail "it stops when the program ends" "$(b compositor list)"
no "a program that fails" "oops" b execute --code "$own throw new Error('oops')"
gone || fail "it stops when the program fails" "$(b compositor list)"
no "a program that runs out of time" "exceeded the configured timeoutMs" b execute --timeout-ms 3000 --code "$own while (true) {}"
gone || fail "it stops when the time runs out" "$(b compositor list)"
bloodbend execute --code "$own await tools.sleep({ ms: 60000 })" > /dev/null &
program=$!
waits compositor own > /dev/null
kill -9 $program
wait $program 2> /dev/null || true
waits gone
checks=$((checks + 4))
does execute --code "${own/true/false}"
has "one that isn't the program's stays" "stopped own" b compositor stop --name own
