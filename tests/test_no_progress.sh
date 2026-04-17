#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

RUN="$REPO_DIR/skills/ralph/orchestrator/run.sh"
MOCK="$TESTS_DIR/mock-claude.sh"

TMP=$(mktmpdir)
cd "$TMP"
git init -q; git config user.email "t@t"; git config user.name "t"
git commit --allow-empty -q -m "init"
echo "goal" > PROMPT.md
git add PROMPT.md; git commit -q -m "prompt"

mkdir -p script
for i in 1 2 3 4 5; do echo "iter $i" > "script/$i.out"; done
# No side-effect → git HEAD never changes

export MOCK_CLAUDE_SCRIPT="$TMP/script"
export MOCK_CLAUDE_COUNTER_FILE="$TMP/counter"
export RALPH_CHILD_CMD="$MOCK"
export RALPH_MAX_ITER=10
export RALPH_NO_PROGRESS_N=3

OUT=$("$RUN" 2>&1)

ITERS=$(cat "$TMP/counter")
# 3 consecutive unchanged iterations ⇒ stop after iteration 3 (counter=4)
assert_eq "4" "$ITERS" "ran 3 iterations then stopped (no-progress)"
assert_contains "$OUT" "no_progress" "stop reason: no_progress"

rm -rf "$TMP"
finish "test_no_progress"
