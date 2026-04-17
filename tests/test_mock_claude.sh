#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

TMP=$(mktmpdir)
mkdir -p "$TMP/script"
echo "hello from 1" > "$TMP/script/1.out"
echo "hello from 2" > "$TMP/script/2.out"
echo "3" > "$TMP/script/3.exit"
echo "oops" > "$TMP/script/3.out"

export MOCK_CLAUDE_SCRIPT="$TMP/script"
export MOCK_CLAUDE_COUNTER_FILE="$TMP/counter"

OUT1=$("$TESTS_DIR/mock-claude.sh" 2>&1)
assert_eq "hello from 1" "$OUT1" "mock: iteration 1 output"

OUT2=$("$TESTS_DIR/mock-claude.sh" 2>&1)
assert_eq "hello from 2" "$OUT2" "mock: iteration 2 output"

"$TESTS_DIR/mock-claude.sh" >/dev/null 2>&1
RC=$?
assert_eq "3" "$RC" "mock: iteration 3 exit code"

rm -rf "$TMP"
finish "test_mock_claude"
