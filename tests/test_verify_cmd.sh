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
for i in 1 2 3 4; do echo "iter $i" > "script/$i.out"; done

# Side-effect: iter 1 creates DONE.md with failing verify,
# iter 2 creates DONE.md again with passing verify.
cat > "$TMP/side.sh" <<'EOF'
if [[ "$ITER" == "1" ]]; then
  echo "done" > DONE.md
  echo "fail" > verify.flag
fi
if [[ "$ITER" == "2" ]]; then
  echo "done" > DONE.md
  echo "pass" > verify.flag
fi
EOF

export MOCK_CLAUDE_SCRIPT="$TMP/script"
export MOCK_CLAUDE_COUNTER_FILE="$TMP/counter"
export MOCK_CLAUDE_SIDE_EFFECT="$TMP/side.sh"
export RALPH_CHILD_CMD="$MOCK"
export RALPH_MAX_ITER=10
export RALPH_NO_PROGRESS_N=99
export RALPH_VERIFY_CMD='[[ "$(cat verify.flag 2>/dev/null)" == "pass" ]]'

OUT=$("$RUN" 2>&1)

ITERS=$(cat "$TMP/counter")
assert_eq "3" "$ITERS" "verify failed on iter 1, passed on iter 2"
assert_contains "$OUT" "verify FAILED" "verify failure logged"
assert_contains "$OUT" "verify passed" "verify success logged"

rm -rf "$TMP"
finish "test_verify_cmd"
