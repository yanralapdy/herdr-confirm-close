#!/usr/bin/env bash
# Popup: wait for an accept/cancel key, then close CONFIRM_PANE on accept.
# Keys come from $HERDR_PLUGIN_CONFIG_DIR/config (see config.example).
set -uo pipefail

herdr="${HERDR_BIN_PATH:-herdr}"
[ -x "$herdr" ] || herdr=herdr

ACCEPT_KEYS="enter y"
CANCEL_KEYS="esc n"
cfg="${HERDR_PLUGIN_CONFIG_DIR:-}/config"
# shellcheck source=/dev/null
[ -f "$cfg" ] && . "$cfg"

# Map a raw keypress to a name: enter, esc, space, tab, or the character itself.
key_name() {
  case "$1" in
    "") echo enter ;;
    $'\e') echo esc ;;
    " ") echo space ;;
    $'\t') echo tab ;;
    *) printf '%s\n' "$1" ;;
  esac
}

in_list() { # in_list <name> <space-separated list>
  local k
  for k in $2; do [ "$k" = "$1" ] && return 0; done
  return 1
}

printf '\n \033[1;31mClose workspace "%s"?\033[0m\n' "${CONFIRM_LABEL:-workspace}"
printf ' This is its last pane.\n\n'
printf ' \033[1m[%s]\033[0m confirm    \033[1m[%s]\033[0m cancel\n' "${ACCEPT_KEYS// //}" "${CANCEL_KEYS// //}"

while IFS= read -rsn1 raw; do
  # Arrow keys start with esc, so they cancel too (safe default; bash 3.2 can't time out sub-second).
  name=$(key_name "$raw")
  if in_list "$name" "$ACCEPT_KEYS"; then
    "$herdr" pane close "$CONFIRM_PANE" >/dev/null
    exit 0
  fi
  in_list "$name" "$CANCEL_KEYS" && exit 0
done
