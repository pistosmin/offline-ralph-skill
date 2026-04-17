#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

RUN="$REPO_DIR/skills/ralph/orchestrator/run.sh"

TMP=$(mktmpdir)          # NOT a git repo
cd "$TMP"
echo "dummy" > PROMPT.md

OUT=$("$RUN" 2>&1)
RC=$?

assert_eq "1" "$RC" "exits 1 outside git repo"
assert_contains "$OUT" "not a git repository" "emits not-a-git-repository message"

rm -rf "$TMP"
finish "test_require_git"
