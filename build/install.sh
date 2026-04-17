#!/usr/bin/env bash
# Ralph skill installer. Run from the unzipped package directory.

set -eu

PKG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_HOME:-$HOME/.claude}"

if [[ ! -d "$PKG_DIR/skills/ralph" ]]; then
  echo "error: run install.sh from inside the unzipped ralph-skill-pkg directory" >&2
  exit 1
fi

mkdir -p "$CLAUDE_DIR/skills" "$CLAUDE_DIR/commands"

if [[ -d "$CLAUDE_DIR/skills/ralph" ]]; then
  echo "Existing ~/.claude/skills/ralph found — backing up to ralph.bak.$(date +%s)"
  mv "$CLAUDE_DIR/skills/ralph" "$CLAUDE_DIR/skills/ralph.bak.$(date +%s)"
fi

cp -R "$PKG_DIR/skills/ralph" "$CLAUDE_DIR/skills/ralph"
cp "$PKG_DIR/commands/ralph.md" "$CLAUDE_DIR/commands/ralph.md"

echo "Ralph skill installed:"
echo "  $CLAUDE_DIR/skills/ralph/"
echo "  $CLAUDE_DIR/commands/ralph.md"
echo ""
echo "Verify: in Claude Code, type '/ralph --help' or ask Claude to list available skills."
