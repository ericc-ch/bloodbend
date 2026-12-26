logs=$(mktemp -d)
bloodbend-e2e-apps > "$logs/apps" 2>&1 &
apps=$!
bloodbend-e2e-input > "$logs/input" 2>&1 &
input=$!
trap 'kill $apps $input 2> /dev/null || true; wait; rm -rf "$logs"' EXIT

failed=0
wait $apps || { failed=1; echo "== apps"; cat "$logs/apps"; } >&2
wait $input || { failed=1; echo "== input"; cat "$logs/input"; } >&2
[ $failed = 0 ] || exit 1
echo "ok: $(($(tail -n 1 "$logs/apps") + $(tail -n 1 "$logs/input"))) checks"
