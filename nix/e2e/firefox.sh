{
  echo '<title>ff</title><h1>Head</h1><p role=status>Submitted fine</p><p>The secret code is <b>QZ-4471</b> today.</p>'
  echo '<table><tr><td>Cell one</td></tr></table>'
  echo '<a href="#x" onclick="document.title = &quot;followed&quot;">A link</a>'
} > "$work/prose.html"
mkdir "$work/firefox"
fox=$(opened firefox --no-remote --profile "$work/firefox" "file://$work/prose.html")
does window wait-for-text --window "$fox" --text "secret code is QZ-4471 today"
has "Firefox paragraphs and status lines are read" '"text":"Submitted fine"' b window read --window "$fox"
has "a table cell has a ref" '"role":"table cell","name":"Cell one","ref":' b window read --window "$fox"
does window close --window "$fox"

does compositor start headless --name web --type sway --size 1000x700
mkdir "$work/link"
fox=$(opened_on web firefox --no-remote --profile "$work/link" "file://$work/prose.html")
does window wait-for-text --window "$fox" --text "A link"
does mouse click --window "$fox" --ref "$(ref "$fox" '"name":"A link"')"
does window wait-for-text --window "$fox" --text followed
does compositor stop --name web
