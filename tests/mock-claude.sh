#!/usr/bin/env bash
# Mock replacement for `claude` CLI. Scripted outputs controlled by env vars:
#   MOCK_CLAUDE_SCRIPT: dir containing N.out and optional N.exit for iteration N
#   MOCK_CLAUDE_COUNTER_FILE: path to counter file (auto-created; starts at 1)
#   MOCK_CLAUDE_SIDE_EFFECT: path to a bash script; if present, sourced after output
#                            (lets tests simulate child-side file writes, git changes, etc.)

set -u

: "${MOCK_CLAUDE_SCRIPT:?MOCK_CLAUDE_SCRIPT not set}"
: "${MOCK_CLAUDE_COUNTER_FILE:?MOCK_CLAUDE_COUNTER_FILE not set}"

if [[ ! -f "$MOCK_CLAUDE_COUNTER_FILE" ]]; then
  echo 1 > "$MOCK_CLAUDE_COUNTER_FILE"
fi
N=$(cat "$MOCK_CLAUDE_COUNTER_FILE")

OUT_FILE="$MOCK_CLAUDE_SCRIPT/$N.out"
EXIT_FILE="$MOCK_CLAUDE_SCRIPT/$N.exit"

if [[ -f "$OUT_FILE" ]]; then
  cat "$OUT_FILE"
else
  echo "(mock: no scripted output for iteration $N)"
fi

# Side-effect hook: test controls file writes / git commits.
if [[ -n "${MOCK_CLAUDE_SIDE_EFFECT:-}" && -f "$MOCK_CLAUDE_SIDE_EFFECT" ]]; then
  ITER="$N" source "$MOCK_CLAUDE_SIDE_EFFECT"
fi

echo $((N + 1)) > "$MOCK_CLAUDE_COUNTER_FILE"

if [[ -f "$EXIT_FILE" ]]; then
  exit "$(cat "$EXIT_FILE")"
fi
exit 0
