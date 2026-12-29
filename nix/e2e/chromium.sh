does window focus --window "$page"
field=$(ref "$page" "Your name")
no "Chromium fields can't be filled in the background" "in the background" b control fill --ref "$field" --text Zoe
does control focus --ref "$field"
does keyboard type --window "$page" --text Zoe
has "typing into a Chromium field" '"text":"Zoe"' b window read --window "$page" --containing "Your name"
has "filling it with the keyboard" "filled $field with the keyboard" b keyboard fill --window "$page" --ref "$field" --text "Ana B."
has "replaces the old text" waitedMs b window wait-for-text --window "$page" --ref "$field" --text "Ana B."
[ "$(b control read --ref "$field" | grep -o '"text":"[^"]*"')" = '"text":"Ana B."' ] || fail "and nothing else stays" "$(b control read --ref "$field")"
does control focus --ref "$(ref "$page" '"name":"Long"')"
does keyboard fill --window "$page" --ref "$field" --text ""
has "an empty text clears it, wherever the focus was" waitedMs b window wait-for-text-gone --window "$page" --ref "$field" --text Ana
no "a button isn't filled" "isn't a text field" b keyboard fill --window "$page" --ref "$(ref "$page" "Spin")" --text x
does control focus --ref "$field"
does keyboard press --window "$page" --keys ctrl+a
has "typing an emoji says where it breaks" "so use \`keyboard insert\` there" b keyboard type --window "$page" --text '😀'
does keyboard press --window "$page" --keys ctrl+a
has "inserting text" "inserted 5 characters" b keyboard insert --window "$page" --text 'a 😀 𝔸'
has "Chromium gets every inserted character" waitedMs b window wait-for-text --window "$page" --text 'a 😀 𝔸'
does control focus --ref "$(ref "$page" '"name":"Long"')"
long=$(printf 'abcdefghi %.0s' $(seq 12000))
has "a very long text" "inserted 120000 characters" b keyboard insert --window "$page" --text "$long"
does window wait-for-text --window "$page" --text "length 120000" --timeout-ms 60000
does keyboard press --window "$page" --keys ctrl+a
does execute --code "await tools.keyboard.insert({ window: '$page', text: 'one\\ntwo\\n' })"
has "inserted line breaks all arrive, the last one too" waitedMs b window wait-for-text --window "$page" --text "length 8 "
inserts=$XDG_STATE_HOME/bloodbend/actions.jsonl
grep -q '"action":"insert 120000 characters in window' "$inserts" || fail "the log has the inserts" ""
if grep -q abcdefghi "$inserts"; then fail "the log must never hold what was inserted" ""; fi
does keyboard press --window "$page" --keys F2
does window wait-for-text-gone --window "$page" --text "Your name"
no "a field the page took away" "$field is gone; read the window again" b control read --ref "$field"
does mouse move --window "$page" --x 1000 --y 600
does window wait-for-text --window "$page" --text hovered
does mouse click --window "$page" --x 1000 --y 600 --holding ctrl
does window wait-for-text --window "$page" --text "ctrl was held"
no "a key that can't be held" "'x' can't be held" b mouse click --window "$page" --x 1000 --y 600 --holding x
does control click --ref "$(ref "$page" "Spin")"
has "a focus says when something keeps moving" "the screen is still changing" b window focus --window "$page"
does control click --ref "$(ref "$page" "Spin")"
does keyboard press --window "$page" --keys F11
does window focus --window "$page"
over=$(opened wev)
has "a new window has the focus, even over a full-screen one" "\"id\":\"$over\",\"appId\":\"wev\"" sh -c "bloodbend window list | grep '\"focused\":true'"
does window close --window "$over"
does window close --window "$page"


{
  echo '<title>controls</title><input type=range aria-label="Volume" value=37>'
  echo '<select aria-label="Colour"><option>Red</option><option selected>Blue</option></select>'
  echo '<input type=checkbox aria-label="Tri" id=tri><script>tri.indeterminate = true</script>'
  echo '<progress aria-label="Progress" max=10 value=7></progress><input type=file aria-label="Pick a file">'
  printf '<textarea aria-label="Log">%s THE END</textarea>\n' "$(printf 'x%.0s' $(seq 1100))"
  for i in $(seq 1100); do echo "<div><button>Button $i</button> <a href=#>Link $i</a></div>"; done
} > "$work/controls.html"
big=$(opened chromium --user-data-dir="$work/controls" --no-first-run --ozone-platform=wayland "$work/controls.html")
first=$(b window read --window "$big")
has "the first read of a Chromium window has the page" '"role":"button","name":"Button 1"' echo "$first"
has "a slider has its value" '"text":"37 of 0 to 100"' echo "$first"
has "a progress bar has its value" '"text":"7 of 0 to 10"' echo "$first"
has "a select has its choice" '"text":"Blue"' echo "$first"
has "a check box can be neither way" '"indeterminate"' echo "$first"
has "a cut read says so" '"incomplete":"the window holds more than' echo "$first"
does window wait-for-text --window "$big" --text "THE END" --timeout-ms 3000
does control click --ref "$(ref "$big" "Pick a file")"
for _ in $(seq 50); do b window list | grep -q '"title":"Open File"' && break; sleep 0.1; done
dialog=$(b window list | grep '"title":"Open File"' | identified)
no "a dialog that doesn't describe itself isn't read as its page" "doesn't describe its controls" b window read --window "$dialog"
does window close --window "$dialog"
b launch --compositor niri -- chromium --user-data-dir="$work/controls" --ozone-platform=wayland --new-window "$work/controls.html" > /dev/null 2>&1 || true
[ "$(b window list | grep -c '"controls - Chromium"')" = 2 ] || fail "two windows with one title" "$(b window list)"
no "two windows with one title aren't mixed" "apart from" b window read --window "$big"
for twin in $(b window list | grep '"controls - Chromium"' | cut -d'"' -f4); do does window close --window "$twin"; done
