#!/usr/bin/env bash
# PreToolUse hook: enforce git safety rules from ~/.claude/CLAUDE.md
# Forces "ask" approval on:
#   - git push (plain)
#   - git push --force / -f  (force-push, flagged specifically)
#   - git commit (plain or --amend)
#   - any git subcommand with --no-verify

input=$(cat)
tool=$(echo "$input" | jq -r '.tool_name // ""')
command=$(echo "$input" | jq -r '.tool_input.command // ""')

# Only inspect Bash tool calls; pass through everything else
[ "$tool" != "Bash" ] && exit 0

ask() {
  local reason="$1"
  jq -n --arg r "$reason" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $r}}'
  exit 0
}

# Match "git <subcmd>" at start-of-line or after a non-identifier char
# (covers chained commands, parens, quotes, etc.)
# Global options that can sit between `git` and its subcommand (-C <path>, -c <k=v>,
# --git-dir, --work-tree, --no-pager, -p). Skipping them stops `git -C /x commit`
# and `git -c k=v push` from sneaking past the subcommand guards below.
GITOPT='((-[cC][[:space:]]+[^[:space:]]+|--git-dir[=[:space:]][^[:space:]]+|--work-tree[=[:space:]][^[:space:]]+|--no-pager|-p|--paginate)[[:space:]]+)*'
GIT_RE="(^|[^[:alnum:]_-])git[[:space:]]+${GITOPT}"

# Rule B — force-push (check before plain push so reason is specific)
if echo "$command" | grep -qE "${GIT_RE}push" \
   && echo "$command" | grep -qE "([[:space:]]|^)(--force([[:space:]]|=|$)|-f([[:space:]]|$))"; then
  ask "Force-push detected. Per ~/.claude/CLAUDE.md this needs explicit approval (can rewrite remote history)."
fi

# Rule A — --no-verify (bypasses pre-commit hooks)
if echo "$command" | grep -qE "${GIT_RE}.*--no-verify"; then
  ask "Git command with --no-verify detected. Per ~/.claude/CLAUDE.md this requires explicit approval (bypasses pre-commit hooks)."
fi

# Rule — plain git push
if echo "$command" | grep -qE "${GIT_RE}push([[:space:]]|$)"; then
  ask "git push requires explicit approval per ~/.claude/CLAUDE.md ('never push without asking')."
fi

# Rule — git commit (covers --amend and all flag variants)
if echo "$command" | grep -qE "${GIT_RE}commit([[:space:]]|$)"; then
  ask "git commit requires explicit approval per ~/.claude/CLAUDE.md ('never commit unless told')."
fi

exit 0
