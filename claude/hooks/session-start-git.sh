#!/usr/bin/env bash
# SessionStart hook — inject lightweight git context for the current project.
# Fires once per session. Stays under ~5 lines of context.

input=$(cat)
cwd=$(echo "$input" | jq -r '.cwd // ""')

# Bail silently if no cwd or not a git repo
[ -z "$cwd" ] && exit 0
cd "$cwd" 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree &>/dev/null || exit 0

project=$(basename "$cwd")
branch=$(git branch --show-current 2>/dev/null)
[ -z "$branch" ] && branch="(detached)"

dirty_count=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
last_commit=$(git log -1 --pretty=format:'%h %s (%ar)' 2>/dev/null)
[ -z "$last_commit" ] && last_commit="(no commits)"

# Remote tracking status
remote_info=""
if upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null); then
  counts=$(git rev-list --count --left-right "@{u}...HEAD" 2>/dev/null || echo "0	0")
  behind=$(echo "$counts" | awk '{print $1}')
  ahead=$(echo "$counts" | awk '{print $2}')
  if [ "$ahead" != "0" ] || [ "$behind" != "0" ]; then
    remote_info=" (${ahead} ahead, ${behind} behind ${upstream})"
  else
    remote_info=" (up to date with ${upstream})"
  fi
fi

dirty_note=""
if [ "$dirty_count" -gt 0 ]; then
  dirty_note=" · ${dirty_count} uncommitted file(s)"
fi

ctx="Repo context (from SessionStart hook):
- Project: ${project}
- Branch: ${branch}${dirty_note}${remote_info}
- Last commit: ${last_commit}"

jq -n --arg c "$ctx" \
  '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}'
exit 0
