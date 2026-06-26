#!/usr/bin/env bash
# Install this Claude Code setup into ~/.claude
#
# Usage:
#   ./install.sh           # symlink (edits in this repo stay live) — default
#   ./install.sh --copy    # copy a snapshot instead of symlinking
#
# Safe by design: any existing file it would overwrite is moved into a
# timestamped backup under ~/.claude/.backup-setup-<ts>/ first.
# settings.json and CLAUDE.md are installed ONLY if absent — your own are never clobbered.

set -euo pipefail

MODE="symlink"
[ "${1:-}" = "--copy" ] && MODE="copy"

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO/claude"
DEST="$HOME/.claude"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP="$DEST/.backup-setup-$TS"

command -v claude >/dev/null 2>&1 || echo "  warning: 'claude' CLI not found on PATH — install Claude Code first."
command -v jq >/dev/null 2>&1     || echo "  warning: 'jq' not found — the hooks require it (brew install jq)."

mkdir -p "$DEST"/{agents,hooks,commands,skills}

place() { # $1 = source path, $2 = dest path
  local s="$1" d="$2" rel
  rel="${d#"$DEST"/}"
  if [ -e "$d" ] || [ -L "$d" ]; then
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$d" "$BACKUP/$rel"
    echo "  backed up: $rel"
  fi
  if [ "$MODE" = "copy" ]; then cp -R "$s" "$d"; else ln -s "$s" "$d"; fi
  echo "  $MODE: $rel"
}

for f in "$SRC"/agents/*.md;   do place "$f" "$DEST/agents/$(basename "$f")"; done
for f in "$SRC"/hooks/*.sh;    do place "$f" "$DEST/hooks/$(basename "$f")"; done
for f in "$SRC"/commands/*.md; do place "$f" "$DEST/commands/$(basename "$f")"; done
for d in "$SRC"/skills/*/;     do place "${d%/}" "$DEST/skills/$(basename "$d")"; done
place "$SRC/statusline.sh" "$DEST/statusline.sh"

# settings.json + CLAUDE.md — never overwrite an existing one
if [ ! -e "$DEST/settings.json" ]; then
  cp "$SRC/settings.json" "$DEST/settings.json"
  echo "  installed: settings.json"
else
  echo "  settings.json already exists — left untouched."
  echo "    -> merge the \"hooks\" and \"statusLine\" blocks from claude/settings.json yourself."
fi
if [ ! -e "$DEST/CLAUDE.md" ]; then
  cp "$SRC/CLAUDE.md.example" "$DEST/CLAUDE.md"
  echo "  installed: CLAUDE.md (from template — customize it!)"
else
  echo "  CLAUDE.md already exists — left untouched (see claude/CLAUDE.md.example)."
fi

chmod +x "$DEST"/hooks/*.sh "$DEST/statusline.sh" 2>/dev/null || true

echo
echo "Done (mode: $MODE)."
[ -d "$BACKUP" ] && echo "Backups of anything replaced: ${BACKUP/#$HOME/~}"
echo
echo "Last step — add the agent aliases to your shell:"
echo "  echo 'source $REPO/zsh/aliases.zsh' >> ~/.zshrc && source ~/.zshrc"
