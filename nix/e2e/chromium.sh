does window focus --window "$page"
field=$(ref "$page" "Your name")
no "Chromium fields can't be filled in the background" "in the background" b control fill --ref "$field" --text Zoe
does control focus --ref "$field"
does keyboard type --window "$page" --text Zoe
has "typing into a Chromium field" 'text="Zoe"' b window read --window "$page" --containing "Your name"
does keyboard press --window "$page" --keys ctrl+a
has "typing an emoji says where it breaks" "so use \`keyboard insert\` there" b keyboard type --window "$page" --text '😀'
does keyboard press --window "$page" --keys ctrl+a
has "inserting text" "inserted 5 characters" b keyboard insert --window "$page" --text 'a 😀 𝔸'
has "Chromium gets every inserted character" "waited" b window wait-for-text --window "$page" --text 'a 😀 𝔸'
does control focus --ref "$(ref "$page" '"Long"')"
long=$(printf 'abcdefghi %.0s' $(seq 12000))
has "a very long text" "inserted 120000 characters" b keyboard insert --window "$page" --text "$long"
does window wait-for-text --window "$page" --text "length 120000" --timeout-ms 60000
does keyboard press --window "$page" --keys ctrl+a
does execute --code "await tools.keyboard.insert({ window: $page, text: 'one\\ntwo\\n' })"
has "inserted line breaks all arrive, the last one too" "waited" b window wait-for-text --window "$page" --text "length 8 "
inserts=$XDG_STATE_HOME/bloodbend-desktop/bloodbend/actions.jsonl
grep -q '"action":"insert 120000 characters in window' "$inserts" || fail "the log has the inserts" ""
if grep -q abcdefghi "$inserts"; then fail "the log must never hold what was inserted" ""; fi
does mouse move --window "$page" --x 1000 --y 600
does window wait-for-text --window "$page" --text hovered
does mouse click --window "$page" --x 1000 --y 600 --holding ctrl
does window wait-for-text --window "$page" --text "ctrl was held"
no "a key that can't be held" "'x' can't be held" b mouse click --window "$page" --x 1000 --y 600 --holding x
does keyboard press --window "$page" --keys F11
does screen wait-until-still
over=$(opened wev)
has "a new window has the focus, even over a full-screen one" "$over wev" sh -c "bloodbend window list | grep focused"
does window close --window "$over"
does window close --window "$page"

