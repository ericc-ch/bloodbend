does compositor start --name pob --type wland --size 1000x700
has "a compositor in the list" "1000x700  started by bloodbend" b compositor list
has "niri is attached" "  attached" sh -c "bloodbend compositor list | grep '^niri '"
has "what can be started" "can start: wland" b compositor list
has "the cage around niri is found too" "can't control yet: cage" b compositor list
no "a name that's taken" "there already is a compositor pob" b compositor start --name pob --type wland --size 1000x700
no "niri's name is for niri" "for compositors that bloodbend finds running" b compositor start --name niri --type wland --size 1000x700
no "a name with a space" "lowercase letters, digits and - only" b compositor start --name "a b" --type wland --size 1000x700
no "a type that isn't one" "expected wland" b compositor start --name other --type sway --size 1000x700
no "a screen without a size" "1 to 8192 pixels" b compositor start --name other --type wland --size 0x700
no "a launch says where" "--compositor <NAME>" b launch -- zenity
no "a compositor that isn't there" "there is no compositor other" b launch --compositor other -- zenity
no "a window of a compositor that isn't there" "there is no compositor other" b window focus --window other:1
no "niri can't be stopped" "didn't start niri" b compositor stop --name niri

does window focus --window "$calc"
sums=$(opened_on pob gnome-calculator)
[ "$sums" = pob:1 ] || fail "each compositor numbers its windows from 1" "$sums"
does window wait-for-text --window "$sums" --text Undo
has "a launch elsewhere leaves niri's focus" "$calc org.gnome.Calculator" sh -c "bloodbend window list | grep '^niri.*focused'"
does keyboard type --window "$sums" --text "12+30"
does keyboard press --window "$sums" --keys Return
has "typing on a started compositor" 'text="42"' b window read --window "$sums" --containing "text box"
if b window read --window "$calc" | grep -qF '"42"'; then fail "the two calculators are read apart" ""; fi
has "its whole screen" "pob.png 1000x700" b screen screenshot --compositor pob --save-to "$work/pob.png"
does control click --ref "$(ref "$sums" 'toggle button "Main Menu"')"
does window wait-for-text --window "$sums" --text "Result Format"
does mouse click --window "$sums" --x 30 --y 400
does window wait-for-text-gone --window "$sums" --text "Result Format"

quiet=$(b launch --compositor pob --background -- zenity --entry --title=Quiet --text=x | grep -o 'window pob:[0-9]*' | cut -d' ' -f2)
has "a background launch stays behind" "hidden" sh -c "bloodbend window list | grep '^$quiet '"
no "a window behind gets no keys" "the focus is on window $sums" b keyboard type --window "$quiet" --text x
does window focus --window "$quiet"
does keyboard type --window "$quiet" --text 'né{<|>}~ ñ 日本 😀'
has "typing any character there" 'text="né{<|>}~ ñ 日本 😀"' b window read --window "$quiet"
does window close --window "$quiet"
for _ in $(seq 100); do b window list | grep -q "^$quiet " || break; sleep 0.05; done
has "closing one brings back the one behind" "focused" sh -c "bloodbend window list | grep '^$sums '"

old=$(opened_on pob env GDK_BACKEND=x11 zenity --entry --title=Old --text=x)
does window wait-for-text --window "$old" --text Cancel
does keyboard type --window "$old" --text 'é日 ok' --instant
has "typing any character into an X11 window" 'text="é日 ok"' b window read --window "$old"
does window close --window "$old"

cat > "$work/drop.html" <<'X'
<body style="margin: 0; height: 100%" onclick="if (event.ctrlKey) document.title = 'ctrl was held'">
<div draggable="true" ondragstart="event.dataTransfer.setData('text/plain', 'x')" style="position: absolute; left: 100px; top: 200px; width: 200px; height: 100px; background: red"></div>
<div ondragover="event.preventDefault()" ondrop="event.preventDefault(); document.title = 'dropped'" style="position: absolute; left: 600px; top: 200px; width: 200px; height: 200px; background: blue"></div>
<textarea aria-label="Words"></textarea><p id="dot">moving</p>
<script>let at = 0; (function spin() { dot.style.marginLeft = (at = (at + 4) % 200) + 'px'; requestAnimationFrame(spin) })()</script>
X
drop=$(opened_on pob chromium --user-data-dir="$work/drop" --no-first-run "$work/drop.html")
does window wait-for-text --window "$drop" --text Words
does mouse drag --window "$drop" --from 200,350 --to 700,400
does window wait-for-text --window "$drop" --text dropped
does mouse click --window "$drop" --x 500 --y 600 --holding ctrl
does window wait-for-text --window "$drop" --text "ctrl was held"
does control focus --ref "$(ref "$drop" Words)"
does keyboard insert --window "$drop" --text 'a 😀'
does window wait-for-text --window "$drop" --text 'a 😀'
no "an app that is open elsewhere" "it may have used an old window, also one of another compositor" b launch --compositor niri -- chromium --user-data-dir="$work/drop" about:blank

has "two compositors at once" '["one:1","two:1"]' b execute --file - <<'X'
const use = async (name) => {
  await tools.compositor.start({ name, type: "wland", size: { w: 800, h: 600 } });
  const { window } = await tools.launch({ compositor: name, command: ["zenity", "--entry", "--title=Both", "--text=x"] });
  await tools.window.wait_for_text({ window, text: "Cancel" });
  await tools.keyboard.type({ window, text: name });
  await tools.window.wait_for_text({ window, text: name });
  return window;
};
return await Promise.all(["one", "two"].map(use));
X
does compositor stop --name one
has "stopping one leaves the other" "two:1 zenity" b window list

has "stopping one whose app never rests" "stopped pob" timeout 5 bloodbend compositor stop --name pob
no "its windows are gone" "there is no compositor pob" b window focus --window "$sums"
of_pob() { grep -lzxF "WAYLAND_DISPLAY=$work/run/bloodbend/pob.wayland" /proc/[0-9]*/environ 2> /dev/null || true; }
for _ in $(seq 100); do [ -z "$(of_pob)" ] && break; sleep 0.05; done
[ -z "$(of_pob)" ] || fail "its apps end with it" "$(of_pob)"

kill -9 "$(pgrep -f '^[^ ]*wlandr .*two.wayland')"
for _ in $(seq 100); do b compositor list | grep -q '^two .*gone' && break; sleep 0.05; done
no "a compositor that died says so" "compositor two is gone" b window focus --window two:1
does compositor stop --name two
has "and can be started again" "started two" b compositor start --name two --type wland --size 800x600
does compositor stop --name two

printf 'hotkey-overlay { skip-at-startup; }\n' > "$work/other.kdl"
BLOODBEND_DESKTOP=$work/run niri -c "$work/other.kdl" > "$work/other.log" 2>&1 & other_niri=$!
for _ in $(seq 100); do b compositor list | grep -q '^niri-wayland-' && break; sleep 0.05; done
other=$(b compositor list | grep -o '^niri-wayland-[0-9]*') || fail "a second niri is found" "$(b compositor list; cat "$work/other.log")"
inside=$(opened_on "$other" zenity --entry --title=Inside --text=x)
does window wait-for-text --window "$inside" --text Cancel
does keyboard type --window "$inside" --text second
has "typing in a second niri" 'text="second"' b window read --window "$inside"
kill -9 $other_niri; wait $other_niri 2> /dev/null || true
no "a niri that ended is forgotten" "there is no compositor $other" b window read --window "$inside"

screen=$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY
mkdir -m 700 "$work/bare"
bare() { env -u NIRI_SOCKET -u WAYLAND_DISPLAY BLOODBEND_DESKTOP="$work/run" XDG_RUNTIME_DIR="$work/bare" XDG_STATE_HOME="$work/bare" "$@"; }
does_bare() { local out; out=$(bare bloodbend "$@" 2>&1) || fail "without a desktop: $*" "$out"; }
does_bare daemon start --background
has "a computer without a desktop" "no compositors" bare bloodbend compositor list
no "no niri there" "there is no compositor niri" bare bloodbend launch --compositor niri -- zenity
does_bare compositor start --name work --type wland --size 800x600
BLOODBEND_DESKTOP=$work/run WAYLAND_DISPLAY=$screen XDG_RUNTIME_DIR=$work/bare niri -c "$work/other.kdl" > "$work/other.log" 2>&1 & other_niri=$!
for _ in $(seq 100); do bare bloodbend compositor list | grep -q '^niri ' && break; sleep 0.05; done
does_bare launch --compositor niri -- zenity --entry
kill -9 $other_niri; wait $other_niri 2> /dev/null || true
no "niri died" "there is no compositor niri" bare bloodbend launch --compositor niri -- zenity
has "the rest goes on without it" "work:1 zenity" bare sh -c "bloodbend launch --compositor work -- zenity --entry && bloodbend window list"
does_bare daemon stop
