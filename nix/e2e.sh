logs=$(mktemp -d)
declare -A running
for part in apps browsers input compositors niri sway hyprland; do
  "bloodbend-e2e-$part" > "$logs/$part" 2>&1 &
  running[$part]=$!
done
trap 'kill "${running[@]}" 2> /dev/null || true; wait; rm -rf "$logs"' EXIT

failed=0
checks=0
for part in "${!running[@]}"; do
  if wait "${running[$part]}"; then
    checks=$((checks + $(tail -n 1 "$logs/$part")))
  else
    failed=1
    { echo "== $part"; cat "$logs/$part"; } >&2
  fi
done
[ $failed = 0 ] || exit 1
echo "ok: $checks checks"
