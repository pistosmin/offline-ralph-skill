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
for i in 1 2 3; do echo "iter $i" > "script/$i.out"; done

# Side-effect: sleep 2 seconds each iteration to blow past a 1-second cap
cat > "$TMP/side.sh" <<'EOF'
sleep 2
EOF

export MOCK_CLAUDE_SCRIPT="$TMP/script"
export MOCK_CLAUDE_COUNTER_FILE="$TMP/counter"
export MOCK_CLAUDE_SIDE_EFFECT="$TMP/side.sh"
export RALPH_CHILD_CMD="$MOCK"
export RALPH_MAX_ITER=10
export RALPH_NO_PROGRESS_N=99
# Allow sub-minute precision via seconds override
export RALPH_MAX_WALL_SEC=1

OUT=$("$RUN" 2>&1)

assert_contains "$OUT" "max_wall" "stop reason: max_wall"

rm -rf "$TMP"
finish "test_max_wall"
