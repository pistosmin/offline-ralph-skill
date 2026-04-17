#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

RUN="$REPO_DIR/skills/ralph/orchestrator/run.sh"
MOCK="$TESTS_DIR/mock-claude.sh"

TMP=$(mktmpdir)
cd "$TMP"
git init -q
git config user.email "t@t"; git config user.name "t"
git commit --allow-empty -q -m "init"
echo "goal" > PROMPT.md

mkdir -p script
# three no-op outputs
for i in 1 2 3; do echo "iter $i" > "script/$i.out"; done

export PATH="$TESTS_DIR:$PATH"                    # so `mock-claude.sh` shadows claude via CHILD_CMD
export MOCK_CLAUDE_SCRIPT="$TMP/script"
export MOCK_CLAUDE_COUNTER_FILE="$TMP/counter"
export RALPH_CHILD_CMD="$MOCK"
export RALPH_MAX_ITER=2                            # cap at 2
export RALPH_NO_PROGRESS_N=99                      # disable no-progress stop for this test

OUT=$("$RUN" 2>&1)

ITERS=$(cat "$TMP/counter")
assert_eq "3" "$ITERS" "ran exactly 2 iterations (counter becomes 3)"
assert_contains "$OUT" "max_iter" "stop reason: max_iter"

rm -rf "$TMP"
finish "test_max_iter"
