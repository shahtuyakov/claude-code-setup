#!/usr/bin/env bash
# Notification hook — desktop ping when Claude needs attention.
# Fire-and-forget; stdout/exit code are ignored.

input=$(cat)
ntype=$(echo "$input" | jq -r '.notification_type // ""')
cwd=$(echo "$input" | jq -r '.cwd // ""')
project=$(basename "$cwd" 2>/dev/null)
[ -z "$project" ] && project="Claude Code"

case "$ntype" in
  permission_prompt)
    msg="Needs approval"
    ;;
  idle_prompt)
    msg="Waiting for your input"
    ;;
  elicitation_dialog)
    msg="MCP server needs input"
    ;;
  *)
    msg="Notification"
    ;;
esac

osascript -e "display notification \"${msg}\" with title \"Claude · ${project}\"" 2>/dev/null
exit 0
