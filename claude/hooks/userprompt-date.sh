#!/usr/bin/env bash
# UserPromptSubmit hook — inject today's date so Claude isn't guessing.
# Training data has a cutoff; explicit date prevents wrong assumptions about "now."

today=$(date '+%Y-%m-%d (%A)')
tz=$(date '+%Z')

jq -n --arg t "$today" --arg z "$tz" \
  '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: ("Today'\''s date: " + $t + " " + $z)}}'
exit 0
