#!/usr/bin/env bash
# Claude Code status line: project · branch* · model · context% · $cost

input=$(cat)

get() { echo "$input" | jq -r "$1" 2>/dev/null; }

model=$(get '.model.display_name // "?"')
cwd=$(get '.workspace.current_dir // .cwd // ""')
context_pct=$(get '.context_window.used_percentage // 0')
cost=$(get '.cost.total_cost_usd // 0')

project=$(basename "$cwd" 2>/dev/null)

branch=""
dirty=""
if [ -n "$cwd" ] && cd "$cwd" 2>/dev/null && git rev-parse --is-inside-work-tree &>/dev/null; then
  branch=$(git branch --show-current 2>/dev/null)
  [ -n "$(git status --porcelain 2>/dev/null)" ] && dirty="*"
fi

# ANSI colors
C_RESET=$'\e[0m'
C_BOLD=$'\e[1m'
C_DIM=$'\e[2m'
C_CYAN=$'\e[36m'
C_GREEN=$'\e[32m'
C_YELLOW=$'\e[33m'
C_RED=$'\e[31m'
C_MAGENTA=$'\e[35m'

# Context color — dim <60, yellow 60-80, red >80
ctx_int=${context_pct%.*}
[ -z "$ctx_int" ] && ctx_int=0
if [ "$ctx_int" -gt 80 ]; then
  C_CTX=$C_RED
elif [ "$ctx_int" -gt 60 ]; then
  C_CTX=$C_YELLOW
else
  C_CTX=$C_DIM
fi

# Branch color — green clean, yellow dirty
if [ -n "$dirty" ]; then
  C_BRANCH=$C_YELLOW
else
  C_BRANCH=$C_GREEN
fi

cost_fmt=$(printf "%.2f" "$cost" 2>/dev/null || echo "0.00")

sep="${C_DIM} · ${C_RESET}"
out=""
[ -n "$project" ] && out+="${C_BOLD}${C_CYAN}${project}${C_RESET}"
[ -n "$branch" ] && out+="${sep}${C_BRANCH}${branch}${dirty}${C_RESET}"
[ -n "$model" ] && out+="${sep}${C_MAGENTA}${model}${C_RESET}"
out+="${sep}${C_CTX}${context_pct}%${C_RESET}"
out+="${sep}${C_DIM}\$${cost_fmt}${C_RESET}"

printf "%s" "$out"
