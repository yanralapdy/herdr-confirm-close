#!/usr/bin/env bash
# Action: close the focused pane. Like herdr's built-in prefix+x, only ask first
# when this is the workspace's last pane (closing it closes the workspace).
set -euo pipefail

herdr="${HERDR_BIN_PATH:-herdr}"
[ -x "$herdr" ] || herdr=herdr

pane="${HERDR_PANE_ID:-}"
[ -n "$pane" ] || pane=$(jq -r '.focused_pane_id // empty' <<<"${HERDR_PLUGIN_CONTEXT_JSON:-{\}}")
[ -n "$pane" ] || exit 0

ws=$("$herdr" pane get "$pane" | jq -r '.result.pane.workspace_id')
# Count panes in the whole workspace (all tabs).
panes_in_ws=$("$herdr" pane list | jq --arg ws "$ws" '[.result.panes[] | select(.workspace_id == $ws)] | length')

if [ "$panes_in_ws" -gt 1 ]; then
  exec "$herdr" pane close "$pane" >/dev/null
fi

label=$("$herdr" workspace get "$ws" | jq -r '.result.workspace.label // "workspace"')
exec "$herdr" plugin pane open --plugin "$HERDR_PLUGIN_ID" --entrypoint confirm \
  --env "CONFIRM_PANE=$pane" --env "CONFIRM_LABEL=$label" >/dev/null
