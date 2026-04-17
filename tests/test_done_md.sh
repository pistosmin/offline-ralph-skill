#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

RUN="$REPO_DIR/skills/ralph/orchestrator/run.sh"
MOCK="$TESTS_DIR/mock-claude.sh"

TMP=$(mktmpdir)
cd "$TMP"
git init -q; git config user.email "t@t"; git config user.name "t"
git commit --allow-empty -q -m "init"
echo "goal" > PROMPT.md

mkdir -p script
for i in 1 2 3 4 5; do echo "iter $i" > "script/$i.out"; done

# Side-effect: iteration 3 creates DONE.md
cat > "$TMP/side.sh" <<'EOF'
if [[ "$ITER" == "3" ]]; then
  echo "done" > DONE.md
fi
EOF

export MOCK_CLAUDE_SCRIPT="$TMP/script"
export MOCK_CLAUDE_COUNTER_FILE="$TMP/counter"
export MOCK_CLAUDE_SIDE_EFFECT="$TMP/side.sh"
export RALPH_CHILD_CMD="$MOCK"
export RALPH_MAX_ITER=10
export RALPH_NO_PROGRESS_N=99

OUT=$("$RUN" 2>&1)

ITERS=$(cat "$TMP/counter")
assert_eq "4" "$ITERS" "ran 3 iterations then stopped (counter=4)"
assert_contains "$OUT" "DONE.md detected" "stop reason: DONE.md"
assert_file_exists "$TMP/DONE.md"

rm -rf "$TMP"
finish "test_done_md"
