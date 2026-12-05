#!/usr/bin/env bash
# Integration tests against a live herdr server. Only touches throwaway
# workspaces labelled "cc-test-*", which it creates and removes itself.
set -uo pipefail
cd "$(dirname "$0")/.."

herdr="${HERDR_BIN_PATH:-herdr}"
fails=0
ok() { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s\n' "$1"; fails=$((fails + 1)); }

pane_exists() { "$herdr" pane list | jq -e --arg p "$1" 'any(.result.panes[]; .pane_id == $p)' >/dev/null; }
new_ws() { # new_ws <label> -> workspace_id
  "$herdr" workspace create --cwd /tmp --label "$1" --no-focus >/dev/null
  "$herdr" workspace list | jq -r --arg l "$1" '.result.workspaces[] | select(.label == $l) | .workspace_id' | tail -n1
}
first_pane() { "$herdr" pane list | jq -r --arg w "$1" '[.result.panes[] | select(.workspace_id == $w)][0].pane_id'; }
cleanup() {
  "$herdr" workspace list | jq -r '.result.workspaces[] | select(.label | startswith("cc-test-")) | .workspace_id' |
    while read -r w; do "$herdr" workspace close "$w" >/dev/null 2>&1; done
}
trap cleanup EXIT

# confirm.sh: feed keys on stdin with CONFIRM_PANE set.
run_confirm() { # run_confirm <keys> <pane> [config-dir]
  printf '%b' "$1" | CONFIRM_PANE="$2" CONFIRM_LABEL=test HERDR_PLUGIN_CONFIG_DIR="${3:-/nonexistent}" \
    bash confirm.sh >/dev/null 2>&1
}

check_key() { # check_key <name> <keys> <expect: closed|kept> [config-dir]
  local ws pane
  ws=$(new_ws "cc-test-$1")
  pane=$(first_pane "$ws")
  run_confirm "$2" "$pane" "${4:-}"
  if pane_exists "$pane"; then state=kept; else state=closed; fi
  [ "$state" = "$3" ] && ok "$1 -> $3" || bad "$1 -> expected $3, got $state"
  "$herdr" workspace close "$ws" >/dev/null 2>&1
}

check_key "y accepts" "y" closed
check_key "enter accepts" "\n" closed
check_key "n cancels" "n" kept
check_key "esc cancels" "\e" kept
check_key "other keys ignored then y" "xqz y" closed

cfg=$(mktemp -d)
printf 'ACCEPT_KEYS="space"\nCANCEL_KEYS="q"\n' >"$cfg/config"
check_key "custom: y ignored, q cancels" "yq" kept "$cfg"
check_key "custom: space accepts" " " closed "$cfg"
rm -rf "$cfg"

# close-pane.sh: closes directly when the workspace has more than one pane.
ws=$(new_ws cc-test-multi)
p1=$(first_pane "$ws")
"$herdr" pane split --pane "$p1" --direction right --no-focus >/dev/null
p2=$("$herdr" pane list | jq -r --arg w "$ws" --arg p "$p1" '.result.panes[] | select(.workspace_id == $w and .pane_id != $p) | .pane_id')
HERDR_PANE_ID="$p2" HERDR_PLUGIN_ID=confirm-close bash close-pane.sh
if ! pane_exists "$p2" && pane_exists "$p1"; then ok "multi-pane closes without prompt"; else bad "multi-pane close"; fi

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
