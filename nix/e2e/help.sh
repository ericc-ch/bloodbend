pages=0
same_help() {
  [ "$(b "$@" -h)" = "$(b "$@" --help)" ] || fail "$* -h differs from --help" ""
  pages=$((pages + 1))
  b "$@" --help | grep -q '^Usage: .*<COMMAND>$' || return 0
  local child
  for child in $(b "$@" --help | sed -n '/^Commands:/,/^$/s/^  \([a-z-]*\) .*/\1/p'); do same_help "$@" "$child"; done
}
same_help
[ $pages = 34 ] || fail "every command has help: $pages" ""

