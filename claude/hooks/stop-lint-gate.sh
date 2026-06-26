#!/usr/bin/env bash
# Stop hook — enforce "lint + typecheck before done" from CLAUDE.md hard rules.
# Runs project's lint and typecheck scripts if git detects changes this session.
# If they fail, blocks Claude from stopping and feeds the failure back.
#
# Coarse design: runs on Stop whenever working tree is dirty. Not per-turn-file-tracking.
# Skipped if:
#   - stop_hook_active = true (prevent infinite loops)
#   - cwd is not a git repo
#   - working tree is clean (nothing edited)
#   - no package.json (non-Node project — Node is all we check for now)
#   - no lint/typecheck scripts defined
#   - TIMEOUT exceeded (fail-safe)

set -u

input=$(cat)
cwd=$(echo "$input" | jq -r '.cwd // ""')
active=$(echo "$input" | jq -r '.stop_hook_active // false')

# Prevent infinite loop — if we already blocked and Claude is retrying, let it finish
[ "$active" = "true" ] && exit 0

# Skip if no cwd or not a git repo (most projects we care about are git-tracked)
[ -z "$cwd" ] && exit 0
cd "$cwd" 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree &>/dev/null || exit 0

# Skip if no tracked changes. Intentionally ignores untracked files: a repo with
# stray untracked files (scratch scripts, .claude/, etc.) would otherwise look
# "dirty" forever and run lint+typecheck on every turn, including Q&A-only turns.
if git diff --quiet 2>/dev/null && git diff --cached --quiet 2>/dev/null; then
  exit 0
fi

# Skip if no package.json — non-Node project, nothing to run
[ -f "package.json" ] || exit 0

# Detect available scripts
has_script() {
  jq -e --arg s "$1" '.scripts[$s] // empty' package.json &>/dev/null
}

# Pick commands — prefer pnpm (user default per CLAUDE.md), fall back to npx
run_cmd() {
  local script="$1"
  if command -v pnpm &>/dev/null; then
    echo "pnpm run $script"
  elif command -v npm &>/dev/null; then
    echo "npm run $script"
  else
    echo ""
  fi
}

lint_cmd=""
tc_cmd=""

if has_script lint; then
  lint_cmd=$(run_cmd lint)
fi

if has_script typecheck; then
  tc_cmd=$(run_cmd typecheck)
elif has_script type-check; then
  tc_cmd=$(run_cmd type-check)
elif [ -f "tsconfig.json" ] && command -v pnpm &>/dev/null; then
  # Fallback: pnpm tsc --noEmit if TypeScript project without a typecheck script
  tc_cmd="pnpm exec tsc --noEmit"
fi

# Nothing runnable — exit quietly
if [ -z "$lint_cmd" ] && [ -z "$tc_cmd" ]; then
  exit 0
fi

# Run lint first (faster usually)
TIMEOUT_SEC=90
errors=""
tmpout=$(mktemp)

run_with_timeout() {
  local label="$1"
  local cmd="$2"
  # BSD timeout on macOS: use gtimeout if available, else best-effort no-timeout
  if command -v gtimeout &>/dev/null; then
    gtimeout "$TIMEOUT_SEC" bash -c "$cmd" > "$tmpout" 2>&1
  else
    bash -c "$cmd" > "$tmpout" 2>&1 &
    local pid=$!
    local waited=0
    while kill -0 "$pid" 2>/dev/null; do
      [ "$waited" -ge "$TIMEOUT_SEC" ] && kill "$pid" 2>/dev/null && echo "(timed out after ${TIMEOUT_SEC}s)" >> "$tmpout" && break
      sleep 1
      waited=$((waited + 1))
    done
    wait "$pid" 2>/dev/null
  fi
  return $?
}

fail() {
  local label="$1"
  local output
  # Keep failure output small — last ~50 lines
  output=$(tail -n 50 "$tmpout" 2>/dev/null)
  errors+="${label} FAILED:
${output}

"
}

if [ -n "$lint_cmd" ]; then
  if ! run_with_timeout "lint" "$lint_cmd"; then
    fail "lint ($lint_cmd)"
  fi
fi

if [ -n "$tc_cmd" ]; then
  if ! run_with_timeout "typecheck" "$tc_cmd"; then
    fail "typecheck ($tc_cmd)"
  fi
fi

rm -f "$tmpout"

# No errors — let Claude stop
if [ -z "$errors" ]; then
  exit 0
fi

# Errors — block and feed failure back to Claude
reason="CLAUDE.md hard rule: lint + typecheck must pass before a task is done. The following failed:

${errors}
Fix the failures above, then the task can finish."

jq -n --arg r "$reason" '{decision: "block", reason: $r}'
exit 0
