swaymsg_in() { local socket=$1; shift; SWAYSOCK=$socket swaymsg -q "$@"; }
socket_of() { find "$XDG_RUNTIME_DIR" -name "sway-ipc.*.$1.sock"; }
sway_of() { pgrep -f "^sway -c $work/.*/$1.sway"; }
no "a sway in a compositor that isn't there" "there is no compositor other" b compositor start windowed --name fast --type sway --in other
does compositor start headless --name fast --type sway --size 1000x700
has "a sway that bloodbend started" '"version":"sway 1.' compositor fast
has "its size" '"w":1000,"h":700,"startedByBloodbend":true' compositor fast
quoted=$(opened_on fast sh -c "echo \"\$1\" > '$work/words'; exec zenity --entry --title=\"\$1\" --text=x" sh "it's \$HOME; \"a, b\"
c")
[ "$(cat "$work/words")" = "it's \$HOME; \"a, b\"
c" ] || fail "sway passes every argument on unchanged" "$(cat "$work/words")"
does window wait-for-text --window "$quoted" --text Cancel
does keyboard type --window "$quoted" --text 'né{<|>}~ 日本 bookkeeper'
has "typing any character there" '"text":"né{<|>}~ 日本 bookkeeper"' b window read --window "$quoted"
does keyboard press --window "$quoted" --keys ctrl+a
does keyboard down --window "$quoted" --keys shift --release-after-ms 20000
does keyboard press --window "$quoted" --keys k
does keyboard press --window "$quoted" --keys l
does keyboard up --window "$quoted" --keys shift
does keyboard press --window "$quoted" --keys m
does window wait-for-text --window "$quoted" --text KLm
does keyboard insert --window "$quoted" --text ' 😀'
does window wait-for-text --window "$quoted" --text 'KLm 😀'
does screen screenshot --compositor fast --save-to "$work/fast.png"
wide=$(opened_on fast wev)
does window focus --window "$quoted"
swaymsg_in "$(socket_of "$(sway_of fast)")" "[app_id=wev] move container to workspace 2"
has "a window on another workspace is hidden" '"workspace":"2","focused":false,"floating":false,"visible":false' sh -c "bloodbend window list | grep '\"$wide\"'"
has "its picture" '"path":"'"$work/wide.png"'"' timeout 1 bloodbend window screenshot --window "$wide" --save-to "$work/wide.png"
does window focus --window "$wide"
has "focusing it shows it" '"focused":true,"floating":false,"visible":true' sh -c "bloodbend window list | grep '\"$wide\"'"
does window close --window "$wide"
waits closed "$wide"
old=$(opened_on fast env GDK_BACKEND=x11 zenity --entry --title=Old --text=x)
does window wait-for-text --window "$old" --text Cancel
does keyboard type --window "$old" --text plain
wide=$(opened_on fast chromium --user-data-dir="$work/shadow" --no-first-run "data:text/html,<button>Press</button>")
does window wait-for-text --window "$wide" --text Press
no "an app that counts its shadow" "Many apps count the shadow" b mouse click --window "$wide" --ref "$(ref "$wide" '"name":"Press"')"
does window close --window "$wide"
waits closed "$wide"
does window focus --window "$old"
has "typing in an X11 window" '"text":"plain"' b window read --window "$old"
does mouse click --window "$old" --ref "$(ref "$old" '"name":"Cancel"')"
waits closed "$old"
frozen=$(sway_of fast)
kill -STOP "$frozen"
listing=$(b window list) || fail "one that's frozen leaves the rest" "$listing"
has "the rest is listed" "\"id\":\"$calc\"" echo "$listing"
has "with the frozen one's name" '"notAnswering":[{"compositor":"fast","why":"' echo "$listing"
has "compositors too" '"notAnswering":[{"compositor":"fast","why":"' b compositor list
has "asking another one doesn't wait" "\"id\":\"$calc\"" timeout 1 bloodbend window list --compositor niri
no "asking the frozen one fails" "didn't answer in time" b window list --compositor fast
kill -CONT "$frozen"
has "it's back once it goes on" '"notAnswering":[]' b window list
crash "$(sway_of fast)"
waits ended fast
no "a started sway that died says so" "compositor fast is gone: sway ended" b window focus --window "$old"
does compositor stop --name fast

does compositor start windowed --name shown --type sway --in niri
b window list | grep '"id":"niri:' | grep -q '"title":"wlroots' || fail "a sway in niri is a window there" "$(b window list)"
inside=$(opened_on shown zenity --entry --title=Inside --text=x)
does window wait-for-text --window "$inside" --text Cancel
does window focus --window "$(opened zenity --entry --title=Mine --text=x)"
does keyboard type --window "$inside" --text "bookkeeper"
has "typing in it while the user is in another window" '"text":"bookkeeper"' b window read --window "$inside"
does compositor stop --name shown
if sway_of shown; then fail "it ends when it's stopped" ""; fi

printf 'xwayland disable\n' > "$work/theirs"
BLOODBEND_DESKTOP=$work/run WLR_BACKENDS=wayland sway -c "$work/theirs" > "$work/theirs.log" 2>&1 & theirs=$!
waits compositor sway > /dev/null
has "a running sway is found" '"startedByBloodbend":false' compositor sway
no "it can't be stopped" "didn't start sway" b compositor stop --name sway
found=$(opened_on sway zenity --entry --title=Found --text=x)
does window wait-for-text --window "$found" --text Cancel
does keyboard type --window "$found" --text second
does window wait-for-text --window "$found" --text second
does control fill --ref "$(ref "$found" '"role":"text box"')" --text third
has "filling in it" '"text":"third"' b window read --window "$found"
crash "$theirs"
no "a sway that ended is forgotten" "there is no compositor sway" b window read --window "$found"
