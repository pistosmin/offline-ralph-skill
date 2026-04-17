#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

cd "$REPO_DIR"
bash build/build.sh >/dev/null

ZIP=$(ls dist/ralph-skill-pkg-*.zip | head -n1)
SHA="$ZIP.sha256"

assert_file_exists "$ZIP"
assert_file_exists "$SHA"

# Extract to a sandbox
TMP=$(mktmpdir)
unzip -q "$ZIP" -d "$TMP"
ROOT="$TMP/ralph-skill-pkg"

assert_file_exists "$ROOT/install.sh"
assert_file_exists "$ROOT/INSTALL.md"
assert_file_exists "$ROOT/VERSION"
assert_file_exists "$ROOT/LICENSE"
assert_file_exists "$ROOT/skills/ralph/SKILL.md"
assert_file_exists "$ROOT/skills/ralph/orchestrator/run.sh"
assert_file_exists "$ROOT/skills/ralph/templates/bug-hunt.md"
assert_file_exists "$ROOT/skills/ralph/templates/refactor-sweep.md"
assert_file_exists "$ROOT/skills/ralph/templates/spec-to-impl.md"
assert_file_exists "$ROOT/skills/ralph/templates/test-backfill.md"
assert_file_exists "$ROOT/skills/ralph/templates/doc-sweep.md"
assert_file_exists "$ROOT/skills/ralph/references/loop-protocol.md"
assert_file_exists "$ROOT/skills/ralph/references/stop-conditions.md"
assert_file_exists "$ROOT/commands/ralph.md"

# Mock-install into a fake HOME
FAKE_HOME=$(mktmpdir)
CLAUDE_HOME="$FAKE_HOME/.claude" bash "$ROOT/install.sh" >/dev/null

assert_file_exists "$FAKE_HOME/.claude/skills/ralph/SKILL.md"
assert_file_exists "$FAKE_HOME/.claude/commands/ralph.md"

# Verify sha256
pushd "$REPO_DIR/dist" >/dev/null
shasum -a 256 -c "$(basename "$SHA")" >/dev/null
SHA_RC=$?
popd >/dev/null
assert_eq "0" "$SHA_RC" "sha256 verification"

rm -rf "$TMP" "$FAKE_HOME"
finish "test_packaging"
