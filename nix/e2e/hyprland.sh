hyprland_of() { pgrep -f "^Hyprland --config $work/.*/$1.lua"; }
hyprctl_in() { local lock; lock=$(grep -lx "$1" "$XDG_RUNTIME_DIR"/hypr/*/hyprland.lock); shift; HYPRLAND_INSTANCE_SIGNATURE=$(basename "$(dirname "$lock")") hyprctl "$@" > /dev/null; }
no "a Hyprland is never headless" "expected one of: wland, sway" b compositor start headless --name other --type hyprland --size 800x600
does compositor start headless --name fast --type sway --size 1000x700
no "a Hyprland where it can't open says so" "didn't start. It needs a GPU" b compositor start windowed --name other --type hyprland --in fast
does compositor stop --name fast

does compositor start windowed --name shown --type hyprland --in niri
has "a Hyprland that bloodbend started" '"version":"Hyprland 0.' compositor shown
has "it is one of its own" '"startedByBloodbend":true' compositor shown
b window list | grep '"id":"niri:' | grep -q '"appId":"aquamarine"' || fail "it is a window in niri" "$(b window list)"
if grep -q "Seat opened\|Enumerated device" "$XDG_RUNTIME_DIR"/hypr/*/hyprland.log; then fail "it never tries to take the screen" ""; fi
quoted=$(opened_on shown sh -c "echo \"\$1\" > '$work/words'; exec zenity --entry --title=\"\$1\" --text=x" sh "it's \$HOME; \"a, b\"
c")
[ "$(cat "$work/words")" = "it's \$HOME; \"a, b\"
c" ] || fail "Hyprland passes every argument on unchanged" "$(cat "$work/words")"
does window wait-for-text --window "$quoted" --text Cancel
does window focus --window "$(opened zenity --entry --title=Mine --text=x)"
does keyboard type --window "$quoted" --text 'né{<|>}~ 日本 bookkeeper'
has "typing in it while the user is in another window" '"text":"né{<|>}~ 日本 bookkeeper"' b window read --window "$quoted"
does keyboard press --window "$quoted" --keys ctrl+a
does keyboard down --window "$quoted" --keys shift --release-after-ms 20000
does keyboard press --window "$quoted" --keys k
does keyboard press --window "$quoted" --keys l
does keyboard up --window "$quoted" --keys shift
does keyboard press --window "$quoted" --keys m
does window wait-for-text --window "$quoted" --text KLm
does keyboard insert --window "$quoted" --text ' 😀'
does window wait-for-text --window "$quoted" --text 'KLm 😀'
does screen screenshot --compositor shown --save-to "$work/shown.png"
wide=$(opened_on shown wev)
does window focus --window "$quoted"
hyprctl_in "$(hyprland_of shown)" dispatch 'hl.dsp.window.move({ workspace = "2", window = "class:wev", follow = false })'
has "a window on another workspace is hidden" '"workspace":"2","focused":false,"floating":false,"visible":false' sh -c "bloodbend window list | grep '\"$wide\"'"
has "its picture" '"path":"'"$work/wide.png"'"' timeout 1 bloodbend window screenshot --window "$wide" --save-to "$work/wide.png"
does window focus --window "$wide"
has "focusing it shows it" '"focused":true,"floating":false,"visible":true' sh -c "bloodbend window list | grep '\"$wide\"'"
does window close --window "$wide"
waits closed "$wide"
does window focus --window "$quoted"
does mouse click --window "$quoted" --ref "$(ref "$quoted" '"name":"Cancel"')"
waits closed "$quoted"
old=$(opened_on shown env GDK_BACKEND=x11 zenity --entry --title=Old --text=x)
does window wait-for-text --window "$old" --text Cancel
does keyboard type --window "$old" --text plain
has "typing in an X11 window" '"text":"plain"' b window read --window "$old"
crash "$(hyprland_of shown)"
waits ended shown
no "a started Hyprland that died says so" "compositor shown is gone: Hyprland ended" b window focus --window "$old"
does compositor stop --name shown

echo 'hl.config({ ecosystem = { no_donation_nag = true, no_update_news = true } })' > "$work/theirs.lua"
BLOODBEND_DESKTOP=$work/run LIBSEAT_BACKEND=none Hyprland --config "$work/theirs.lua" > "$work/theirs.log" 2>&1 & theirs=$!
waits compositor hyprland > /dev/null
has "a running Hyprland is found" '"startedByBloodbend":false' compositor hyprland
no "it can't be stopped" "didn't start hyprland" b compositor stop --name hyprland
found=$(opened_on hyprland zenity --entry --title=Found --text=x)
does window wait-for-text --window "$found" --text Cancel
does keyboard type --window "$found" --text second
does window wait-for-text --window "$found" --text second
does control fill --ref "$(ref "$found" '"role":"text box"')" --text third
kill -STOP "$theirs"
has "the status works while it's frozen" '"cannotRead":[{"compositor":"hyprland","why":"Hyprland didn'"'"'t answer in time"}]' b status
kill -CONT "$theirs"
has "and once it goes on" '"cannotRead":[]' b status
has "filling in it" '"text":"third"' b window read --window "$found"
does mouse click --window "$found" --ref "$(ref "$found" '"name":"Cancel"')"
waits closed "$found"
crash "$theirs"
no "a Hyprland that ended is forgotten" "there is no compositor hyprland" b window read --window "$found"
