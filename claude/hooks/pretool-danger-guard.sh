#!/usr/bin/env bash
# PreToolUse hook — force approval on destructive shell commands.
# Companion to pretool-git-guard.sh (which covers push/commit/force/no-verify).

input=$(cat)
tool=$(echo "$input" | jq -r '.tool_name // ""')
command=$(echo "$input" | jq -r '.tool_input.command // ""')

[ "$tool" != "Bash" ] && exit 0

ask() {
  local reason="$1"
  jq -n --arg r "$reason" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $r}}'
  exit 0
}

# Boundary prefix: start-of-line OR any non-identifier char (covers pipes, &&, ; etc.)
BOUND='(^|[^[:alnum:]_-])'

# Global options that can sit between `git` and its subcommand (-C <path>, -c <k=v>,
# --git-dir, --work-tree, --no-pager, -p). Skipping them stops `git -C /x reset --hard`
# (and friends) from sneaking past the git rules below.
GITOPT='((-[cC][[:space:]]+[^[:space:]]+|--git-dir[=[:space:]][^[:space:]]+|--work-tree[=[:space:]][^[:space:]]+|--no-pager|-p|--paginate)[[:space:]]+)*'

# rm -rf with path (highest risk — can wipe filesystem)
# Catches: rm -rf, rm -fr, rm -Rf, rm -r -f with a path argument
if echo "$command" | grep -qE "${BOUND}rm[[:space:]]+([-][a-zA-Z]*([rR]f|[fF]r)|[-][rR][[:space:]]+[-][fF])"; then
  ask "Destructive 'rm -rf' detected. Per CLAUDE.md, destructive operations require explicit approval."
fi

# git reset --hard (discards uncommitted work)
if echo "$command" | grep -qE "${BOUND}git[[:space:]]+${GITOPT}reset[[:space:]]+.*--hard"; then
  ask "'git reset --hard' detected — discards uncommitted work. Requires explicit approval."
fi

# git clean -fd / -df / -f -d (removes untracked files)
if echo "$command" | grep -qE "${BOUND}git[[:space:]]+${GITOPT}clean[[:space:]]+([-][a-zA-Z]*([fd]){2,}|[-][fF][[:space:]]+[-][dD]|[-][dD][[:space:]]+[-][fF])"; then
  ask "'git clean -fd' detected — removes untracked files. Requires explicit approval."
fi

# git checkout . / git restore . (discards unstaged changes)
if echo "$command" | grep -qE "${BOUND}git[[:space:]]+${GITOPT}(checkout|restore)[[:space:]]+\\.([[:space:]]|$)"; then
  ask "'git checkout .' or 'git restore .' detected — discards unstaged changes. Requires explicit approval."
fi

# git branch -D (force-delete branch, even if unmerged)
if echo "$command" | grep -qE "${BOUND}git[[:space:]]+${GITOPT}branch[[:space:]]+.*[-]D([[:space:]]|$)"; then
  ask "'git branch -D' detected — force-deletes branch (may lose unmerged commits). Requires explicit approval."
fi

exit 0
