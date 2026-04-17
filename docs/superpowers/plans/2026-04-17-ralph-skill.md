# Ralph Skill Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Claude Code skill + slash command that implements a validated "Ralph Wiggum" unattended-iteration pattern, packaged as an offline-installable zip for an internal-network corporate PC.

**Architecture:** Pattern D — parent Claude session orchestrates the loop, spawning fresh `claude -p` children each iteration. A pure-bash `run.sh` provides an A-mode fallback and is the testable artifact. Five PROMPT.md templates (bug-hunt, refactor-sweep, spec-to-impl, test-backfill, doc-sweep) ship with balanced guardrails (max-iter, max-wall, DONE.md, no-progress-N, consecutive-errors, verify-on-done).

**Tech Stack:** bash, `claude -p` (Claude Code 2.1.110 headless), zip, sha256sum, Makefile, git. Target execution environment: Sonnet 4.6, macOS/Linux bash, offline except internal npm.

**Working directory:** `/Users/pistosmin/develop/ralph-skill/`

---

## File Structure

```
ralph-skill/
├── Makefile                       # make test, make build, make install-local, make clean
├── VERSION                        # "0.1.0"
├── LICENSE                        # MIT
├── README.md                      # repo-level, dev-facing
├── .gitignore                     # dist/, tmp/, ~/.claude/…
├── docs/superpowers/
│   ├── specs/2026-04-17-ralph-skill-design.md  # (exists)
│   └── plans/2026-04-17-ralph-skill.md         # this file
├── research/                      # raw fetched pages (NOT shipped in zip)
│   ├── huntley-*.md
│   ├── willison-*.md
│   └── anthropic-*.md
├── skills/ralph/                  # → ships to ~/.claude/skills/ralph/
│   ├── SKILL.md
│   ├── references/
│   │   ├── loop-protocol.md
│   │   ├── stop-conditions.md
│   │   ├── huntley-ralph-pattern.md
│   │   ├── willison-notes.md
│   │   └── sonnet-4-6-tips.md
│   ├── templates/
│   │   ├── bug-hunt.md
│   │   ├── refactor-sweep.md
│   │   ├── spec-to-impl.md
│   │   ├── test-backfill.md
│   │   └── doc-sweep.md
│   ├── examples/
│   │   └── example-invocation.md
│   └── orchestrator/
│       ├── run.sh                 # A-mode bash fallback, also used for tests
│       └── README.md
├── commands/
│   └── ralph.md                   # → ships to ~/.claude/commands/ralph.md
├── tests/
│   ├── fixtures/
│   │   ├── tiny-repo/             # minimal git repo for integration
│   │   └── responses/             # scripted mock-claude outputs
│   ├── mock-claude.sh             # drop-in replacement for `claude`
│   ├── lib.sh                     # shared test helpers (assert, setup, teardown)
│   ├── test_max_iter.sh
│   ├── test_done_md.sh
│   ├── test_no_progress.sh
│   ├── test_max_wall.sh
│   ├── test_consecutive_errors.sh
│   ├── test_verify_cmd.sh
│   ├── test_require_git.sh
│   ├── test_templates.sh
│   └── test_packaging.sh
└── build/
    ├── build.sh                   # produces dist/ralph-skill-pkg-<date>.zip + .sha256
    └── install.sh                 # bundled into zip
```

**Design principle:** `skills/ralph/` and `commands/ralph.md` in the repo mirror their install destinations exactly, so building is a simple copy-and-zip. `research/` contains raw source material; `skills/ralph/references/` contains the distilled versions shipped to users.

---

## Task 1: Project scaffold

**Files:**
- Create: `VERSION`, `LICENSE`, `README.md`, `.gitignore`, `Makefile`

- [ ] **Step 1: Write VERSION**

Create `VERSION`:
```
0.1.0
```

- [ ] **Step 2: Write LICENSE**

Create `LICENSE` with standard MIT text, Copyright (c) 2026 pistosmin.

- [ ] **Step 3: Write .gitignore**

Create `.gitignore`:
```
dist/
tmp/
*.zip
*.sha256
.DS_Store
```

- [ ] **Step 4: Write README.md**

Create `README.md`:
```markdown
# Ralph Skill

A Claude Code skill implementing the Ralph Wiggum unattended-iteration pattern,
packaged for offline installation.

- Design: `docs/superpowers/specs/2026-04-17-ralph-skill-design.md`
- Plan: `docs/superpowers/plans/2026-04-17-ralph-skill.md`

## Development

    make test             # run bash unit+integration tests
    make install-local    # copy skills/ and commands/ to ~/.claude/
    make build            # build dist/ralph-skill-pkg-<date>.zip + .sha256
    make clean            # remove dist/ and tmp/

See `INSTALL.md` (generated into the zip) for end-user install steps.
```

- [ ] **Step 5: Write Makefile**

Create `Makefile`:
```makefile
.PHONY: test build install-local clean

SHELL := /bin/bash

test:
	@bash tests/run-all.sh

build:
	@bash build/build.sh

install-local:
	@mkdir -p ~/.claude/skills ~/.claude/commands
	@rm -rf ~/.claude/skills/ralph
	@cp -R skills/ralph ~/.claude/skills/ralph
	@cp commands/ralph.md ~/.claude/commands/ralph.md
	@echo "Installed to ~/.claude/"

clean:
	@rm -rf dist tmp
	@echo "Cleaned."
```

- [ ] **Step 6: Commit**

```bash
cd /Users/pistosmin/develop/ralph-skill
git add VERSION LICENSE README.md .gitignore Makefile
git commit -m "Add project scaffold"
```

---

## Task 2: Test harness — shared library and runner

**Files:**
- Create: `tests/lib.sh`, `tests/run-all.sh`

- [ ] **Step 1: Write tests/lib.sh**

Create `tests/lib.sh`:
```bash
# Shared test helpers. Source with: source "$(dirname "$0")/lib.sh"

set -u

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$TESTS_DIR/.." && pwd)"

PASS=0
FAIL=0
FAIL_MSGS=()

pass() {
  PASS=$((PASS + 1))
  echo "  PASS: $1"
}

fail() {
  FAIL=$((FAIL + 1))
  FAIL_MSGS+=("$1")
  echo "  FAIL: $1"
}

assert_eq() {
  # assert_eq <expected> <actual> <message>
  if [[ "$1" == "$2" ]]; then
    pass "$3"
  else
    fail "$3 — expected [$1] got [$2]"
  fi
}

assert_contains() {
  # assert_contains <haystack> <needle> <message>
  if [[ "$1" == *"$2"* ]]; then
    pass "$3"
  else
    fail "$3 — [$1] does not contain [$2]"
  fi
}

assert_file_exists() {
  if [[ -f "$1" ]]; then
    pass "file exists: $1"
  else
    fail "file missing: $1"
  fi
}

mktmpdir() {
  mktemp -d "${TMPDIR:-/tmp}/ralph-test.XXXXXX"
}

finish() {
  echo ""
  echo "=== $1: $PASS pass, $FAIL fail ==="
  if [[ $FAIL -gt 0 ]]; then
    for m in "${FAIL_MSGS[@]}"; do echo "  - $m"; done
    exit 1
  fi
}
```

- [ ] **Step 2: Write tests/run-all.sh**

Create `tests/run-all.sh`:
```bash
#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"

TOTAL_FAIL=0

for t in test_*.sh; do
  echo ""
  echo "### Running $t"
  if bash "$t"; then
    :
  else
    TOTAL_FAIL=$((TOTAL_FAIL + 1))
  fi
done

echo ""
if [[ $TOTAL_FAIL -eq 0 ]]; then
  echo "ALL TESTS PASSED"
else
  echo "$TOTAL_FAIL test file(s) failed"
  exit 1
fi
```

Make it executable:
```bash
chmod +x tests/run-all.sh
```

- [ ] **Step 3: Run the (empty) suite to confirm harness works**

Run: `cd /Users/pistosmin/develop/ralph-skill && make test`
Expected: "ALL TESTS PASSED" (no test_*.sh files yet → empty loop succeeds).

- [ ] **Step 4: Commit**

```bash
git add tests/lib.sh tests/run-all.sh
git commit -m "Add test harness library and runner"
```

---

## Task 3: Mock claude binary for tests

**Files:**
- Create: `tests/mock-claude.sh`

The mock reads a scripted response from an env var `MOCK_CLAUDE_SCRIPT` (path to a directory containing `1.out`, `2.out`, … one per iteration) and optionally an exit code from `N.exit`. This lets each test script control exactly what each child "returns".

- [ ] **Step 1: Write tests/mock-claude.sh**

Create `tests/mock-claude.sh`:
```bash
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
```

```bash
chmod +x tests/mock-claude.sh
```

- [ ] **Step 2: Write a smoke test for the mock itself**

Create `tests/test_mock_claude.sh`:
```bash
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
```

- [ ] **Step 3: Run the mock smoke test**

Run: `cd /Users/pistosmin/develop/ralph-skill && bash tests/test_mock_claude.sh`
Expected: "=== test_mock_claude: 3 pass, 0 fail ==="

- [ ] **Step 4: Commit**

```bash
git add tests/mock-claude.sh tests/test_mock_claude.sh
git commit -m "Add mock claude binary and smoke test"
```

---

## Task 4: run.sh — skeleton + require-git check (TDD)

**Files:**
- Create: `skills/ralph/orchestrator/run.sh`
- Create: `tests/test_require_git.sh`

- [ ] **Step 1: Write the failing test**

Create `tests/test_require_git.sh`:
```bash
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
```

- [ ] **Step 2: Run it, confirm FAIL**

Run: `bash tests/test_require_git.sh`
Expected: FAIL (run.sh doesn't exist yet).

- [ ] **Step 3: Write minimal run.sh**

Create `skills/ralph/orchestrator/run.sh`:
```bash
#!/usr/bin/env bash
# Ralph orchestrator — A-mode bash fallback.
# Also used as the canonical testable implementation of the algorithm
# described by SKILL.md for the Claude-orchestrated D-mode.
#
# Config can be overridden by ralph.config.json or CLI flags.

set -u

# --- defaults ---
MAX_ITER="${RALPH_MAX_ITER:-50}"
MAX_WALL_MIN="${RALPH_MAX_WALL_MIN:-120}"
NO_PROGRESS_N="${RALPH_NO_PROGRESS_N:-3}"
LOG_FILE="${RALPH_LOG_FILE:-ralph.log}"
DONE_FILE="${RALPH_DONE_FILE:-DONE.md}"
CHILD_CMD="${RALPH_CHILD_CMD:-claude -p --dangerously-skip-permissions}"
VERIFY_CMD="${RALPH_VERIFY_CMD:-}"
PROMPT_FILE="${RALPH_PROMPT_FILE:-PROMPT.md}"

# --- preflight ---
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "ralph: refuse to run — not a git repository" >&2
  exit 1
fi

if [[ ! -f "$PROMPT_FILE" ]]; then
  echo "ralph: refuse to run — $PROMPT_FILE missing" >&2
  exit 1
fi

# --- loop (placeholder; real logic added in subsequent tasks) ---
echo "ralph: starting (max_iter=$MAX_ITER max_wall=${MAX_WALL_MIN}min)" | tee -a "$LOG_FILE"
```

```bash
chmod +x skills/ralph/orchestrator/run.sh
```

- [ ] **Step 4: Run test, confirm PASS**

Run: `bash tests/test_require_git.sh`
Expected: "=== test_require_git: 2 pass, 0 fail ==="

- [ ] **Step 5: Commit**

```bash
git add skills/ralph/orchestrator/run.sh tests/test_require_git.sh
git commit -m "Add run.sh skeleton with require-git check"
```

---

## Task 5: run.sh — max-iterations stop (TDD)

**Files:**
- Modify: `skills/ralph/orchestrator/run.sh`
- Create: `tests/test_max_iter.sh`

- [ ] **Step 1: Write the failing test**

Create `tests/test_max_iter.sh`:
```bash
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
```

- [ ] **Step 2: Run, confirm FAIL**

Run: `bash tests/test_max_iter.sh`
Expected: FAIL (loop not implemented yet).

- [ ] **Step 3: Implement loop with max-iter stop**

Replace the placeholder line `echo "ralph: starting (max_iter=$MAX_ITER max_wall=${MAX_WALL_MIN}min)" | tee -a "$LOG_FILE"` and the `# --- loop (placeholder; real logic added in subsequent tasks) ---` comment in `skills/ralph/orchestrator/run.sh` with:
```bash
# --- loop ---
START_EPOCH=$(date +%s)
ITER=0
echo "ralph: starting (max_iter=$MAX_ITER max_wall=${MAX_WALL_MIN}min)" | tee -a "$LOG_FILE"

while :; do
  ITER=$((ITER + 1))
  if [[ $ITER -gt $MAX_ITER ]]; then
    echo "ralph: STOP max_iter reached ($MAX_ITER)" | tee -a "$LOG_FILE"
    exit 0
  fi

  echo "--- iteration $ITER ---" | tee -a "$LOG_FILE"
  # shellcheck disable=SC2086
  $CHILD_CMD -- "$(cat "$PROMPT_FILE")" 2>&1 | tee -a "$LOG_FILE"
done
```

- [ ] **Step 4: Run test, confirm PASS**

Run: `bash tests/test_max_iter.sh`
Expected: "=== test_max_iter: 2 pass, 0 fail ==="

- [ ] **Step 5: Commit**

```bash
git add skills/ralph/orchestrator/run.sh tests/test_max_iter.sh
git commit -m "Add max-iterations stop condition"
```

---

## Task 6: run.sh — DONE.md stop (TDD)

**Files:**
- Modify: `skills/ralph/orchestrator/run.sh`
- Create: `tests/test_done_md.sh`

- [ ] **Step 1: Write the failing test**

Create `tests/test_done_md.sh`:
```bash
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
```

- [ ] **Step 2: Run, confirm FAIL**

Run: `bash tests/test_done_md.sh`
Expected: FAIL.

- [ ] **Step 3: Add DONE.md check after each child call**

In `skills/ralph/orchestrator/run.sh`, after the `$CHILD_CMD ...` line, add:
```bash
  if [[ -f "$DONE_FILE" ]]; then
    if [[ -n "$VERIFY_CMD" ]]; then
      echo "ralph: DONE.md detected, running verify: $VERIFY_CMD" | tee -a "$LOG_FILE"
      if bash -c "$VERIFY_CMD" 2>&1 | tee -a "$LOG_FILE"; then
        echo "ralph: STOP DONE.md detected + verify passed" | tee -a "$LOG_FILE"
        exit 0
      else
        echo "ralph: verify FAILED, deleting DONE.md and continuing" | tee -a "$LOG_FILE"
        rm -f "$DONE_FILE"
      fi
    else
      echo "ralph: STOP DONE.md detected" | tee -a "$LOG_FILE"
      exit 0
    fi
  fi
```

- [ ] **Step 4: Run test, confirm PASS**

Run: `bash tests/test_done_md.sh`
Expected: "=== test_done_md: 3 pass, 0 fail ==="

- [ ] **Step 5: Commit**

```bash
git add skills/ralph/orchestrator/run.sh tests/test_done_md.sh
git commit -m "Add DONE.md stop condition with optional verify"
```

---

## Task 7: run.sh — no-progress stop (TDD)

**Files:**
- Modify: `skills/ralph/orchestrator/run.sh`
- Create: `tests/test_no_progress.sh`

- [ ] **Step 1: Write the failing test**

Create `tests/test_no_progress.sh`:
```bash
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
```

- [ ] **Step 2: Run, confirm FAIL**

Run: `bash tests/test_no_progress.sh`
Expected: FAIL.

- [ ] **Step 3: Implement no-progress detection**

In `skills/ralph/orchestrator/run.sh`, **before** the `while :; do`, add:
```bash
LAST_HEAD=$(git rev-parse HEAD 2>/dev/null || echo "none")
NO_PROGRESS=0
```

Then, **after the DONE.md block** (inside the loop), add:
```bash
  CUR_HEAD=$(git rev-parse HEAD 2>/dev/null || echo "none")
  if [[ "$CUR_HEAD" == "$LAST_HEAD" ]]; then
    NO_PROGRESS=$((NO_PROGRESS + 1))
    echo "ralph: no git change this iteration ($NO_PROGRESS / $NO_PROGRESS_N)" | tee -a "$LOG_FILE"
    if [[ $NO_PROGRESS -ge $NO_PROGRESS_N ]]; then
      echo "ralph: STOP no_progress ($NO_PROGRESS_N consecutive iterations without git change)" | tee -a "$LOG_FILE"
      exit 0
    fi
  else
    NO_PROGRESS=0
    LAST_HEAD="$CUR_HEAD"
  fi
```

- [ ] **Step 4: Run test, confirm PASS**

Run: `bash tests/test_no_progress.sh`
Expected: "=== test_no_progress: 2 pass, 0 fail ==="

- [ ] **Step 5: Verify prior tests still pass**

Run: `bash tests/run-all.sh`
Expected: all tests pass.

- [ ] **Step 6: Commit**

```bash
git add skills/ralph/orchestrator/run.sh tests/test_no_progress.sh
git commit -m "Add no-progress stop condition"
```

---

## Task 8: run.sh — max wall-time stop (TDD)

**Files:**
- Modify: `skills/ralph/orchestrator/run.sh`
- Create: `tests/test_max_wall.sh`

- [ ] **Step 1: Write the failing test**

Create `tests/test_max_wall.sh`:
```bash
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

# Side-effect: sleep 2 seconds each iteration to blow past a 0-minute cap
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
```

- [ ] **Step 2: Run, confirm FAIL**

Run: `bash tests/test_max_wall.sh`
Expected: FAIL.

- [ ] **Step 3: Implement wall-time check**

In `skills/ralph/orchestrator/run.sh`, at the top of the defaults section, add:
```bash
MAX_WALL_SEC="${RALPH_MAX_WALL_SEC:-$((MAX_WALL_MIN * 60))}"
```

Then at the very top of the loop body (right after `ITER=$((ITER + 1))`), add:
```bash
  ELAPSED=$(( $(date +%s) - START_EPOCH ))
  if [[ $ELAPSED -ge $MAX_WALL_SEC ]]; then
    echo "ralph: STOP max_wall reached (${ELAPSED}s >= ${MAX_WALL_SEC}s)" | tee -a "$LOG_FILE"
    exit 0
  fi
```

- [ ] **Step 4: Run test, confirm PASS**

Run: `bash tests/test_max_wall.sh`
Expected: "=== test_max_wall: 1 pass, 0 fail ==="

- [ ] **Step 5: Full suite**

Run: `bash tests/run-all.sh`
Expected: all tests pass.

- [ ] **Step 6: Commit**

```bash
git add skills/ralph/orchestrator/run.sh tests/test_max_wall.sh
git commit -m "Add max wall-time stop condition"
```

---

## Task 9: run.sh — consecutive-errors stop (TDD)

**Files:**
- Modify: `skills/ralph/orchestrator/run.sh`
- Create: `tests/test_consecutive_errors.sh`

- [ ] **Step 1: Write the failing test**

Create `tests/test_consecutive_errors.sh`:
```bash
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
for i in 1 2 3 4 5; do
  echo "iter $i" > "script/$i.out"
  echo "7" > "script/$i.exit"   # every child exits 7
done

export MOCK_CLAUDE_SCRIPT="$TMP/script"
export MOCK_CLAUDE_COUNTER_FILE="$TMP/counter"
export RALPH_CHILD_CMD="$MOCK"
export RALPH_MAX_ITER=10
export RALPH_NO_PROGRESS_N=99

OUT=$("$RUN" 2>&1)

ITERS=$(cat "$TMP/counter")
assert_eq "4" "$ITERS" "stopped after 3 consecutive errors (counter=4)"
assert_contains "$OUT" "consecutive_errors" "stop reason: consecutive_errors"

rm -rf "$TMP"
finish "test_consecutive_errors"
```

- [ ] **Step 2: Run, confirm FAIL**

- [ ] **Step 3: Capture child exit code + add consecutive-errors stop**

In `skills/ralph/orchestrator/run.sh`:

Before `while :; do` add:
```bash
CONSEC_ERR=0
CONSEC_ERR_N="${RALPH_CONSEC_ERR_N:-3}"
```

Replace the `$CHILD_CMD -- "$(cat "$PROMPT_FILE")" ...` line with:
```bash
  if $CHILD_CMD -- "$(cat "$PROMPT_FILE")" 2>&1 | tee -a "$LOG_FILE"; then
    CHILD_RC=${PIPESTATUS[0]}
  else
    CHILD_RC=${PIPESTATUS[0]}
  fi

  if [[ $CHILD_RC -ne 0 ]]; then
    CONSEC_ERR=$((CONSEC_ERR + 1))
    echo "ralph: child exited $CHILD_RC ($CONSEC_ERR / $CONSEC_ERR_N consecutive errors)" | tee -a "$LOG_FILE"
    if [[ $CONSEC_ERR -ge $CONSEC_ERR_N ]]; then
      echo "ralph: STOP consecutive_errors ($CONSEC_ERR_N in a row)" | tee -a "$LOG_FILE"
      exit 2
    fi
  else
    CONSEC_ERR=0
  fi
```

- [ ] **Step 4: Run test, confirm PASS**

- [ ] **Step 5: Full suite**

Run: `bash tests/run-all.sh`
Expected: all tests pass.

- [ ] **Step 6: Commit**

```bash
git add skills/ralph/orchestrator/run.sh tests/test_consecutive_errors.sh
git commit -m "Add consecutive-errors stop condition"
```

---

## Task 10: run.sh — verify-cmd on DONE (TDD)

**Files:**
- Create: `tests/test_verify_cmd.sh`

The verify branch in `run.sh` already exists from Task 6. This task adds the explicit test to lock in its behavior.

- [ ] **Step 1: Write the test**

Create `tests/test_verify_cmd.sh`:
```bash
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
```

- [ ] **Step 2: Run, confirm PASS**

Run: `bash tests/test_verify_cmd.sh`
Expected: "=== test_verify_cmd: 3 pass, 0 fail ==="

(If it fails, fix the verify-branch wording in run.sh so the assertions match.)

- [ ] **Step 3: Commit**

```bash
git add tests/test_verify_cmd.sh
git commit -m "Add verify-cmd-on-DONE test"
```

---

## Task 11: run.sh — CLI flags and config file

**Files:**
- Modify: `skills/ralph/orchestrator/run.sh`

- [ ] **Step 1: Add --help, --config, --template flag parsing**

Near the top of `run.sh` (after `set -u`), before the defaults, insert:
```bash
usage() {
  cat <<EOF
Usage: run.sh [--config FILE] [--help]
Env var overrides:
  RALPH_MAX_ITER, RALPH_MAX_WALL_MIN, RALPH_MAX_WALL_SEC, RALPH_NO_PROGRESS_N,
  RALPH_CONSEC_ERR_N, RALPH_LOG_FILE, RALPH_DONE_FILE, RALPH_CHILD_CMD,
  RALPH_VERIFY_CMD, RALPH_PROMPT_FILE
EOF
}

CONFIG_FILE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --help) usage; exit 0 ;;
    --config) CONFIG_FILE="$2"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; usage; exit 2 ;;
  esac
done

if [[ -z "$CONFIG_FILE" && -f "ralph.config.json" ]]; then
  CONFIG_FILE="ralph.config.json"
fi

if [[ -n "$CONFIG_FILE" ]]; then
  # Flat JSON {"key": value} → export RALPH_KEY=value for each
  if command -v python3 >/dev/null; then
    eval "$(python3 -c "
import json, sys, os
c = json.load(open('$CONFIG_FILE'))
for k, v in c.items():
    print(f'export RALPH_{k.upper()}={json.dumps(str(v))}')
")"
  else
    echo "ralph: python3 required to parse $CONFIG_FILE" >&2
    exit 1
  fi
fi
```

- [ ] **Step 2: Verify full suite still passes**

Run: `bash tests/run-all.sh`
Expected: all tests pass.

- [ ] **Step 3: Commit**

```bash
git add skills/ralph/orchestrator/run.sh
git commit -m "Add CLI flags and config-file parsing to run.sh"
```

---

## Task 12: Research fetch — collect reference material

**Files:**
- Create: `research/*.md` (raw fetched content)

Use WebFetch (available on this machine; will not work on target PC — that's why we fetch now).

- [ ] **Step 1: Search and fetch Huntley's Ralph posts**

Use WebSearch for "Geoffrey Huntley Ralph Wiggum software engineer" to locate the canonical post URL on ghuntley.com. Fetch the result(s) and save the extracted text:

```
research/huntley-ralph-original.md
research/huntley-ralph-followup.md   (if a follow-up post exists)
```

Each file's front matter must include:
```
---
source_url: <URL>
fetched: 2026-04-17
---
```

- [ ] **Step 2: Fetch Simon Willison's Claude Code / headless automation notes**

Use WebSearch for "Simon Willison Claude Code headless loop" on simonwillison.net. Save as:
```
research/willison-claude-code.md
```

- [ ] **Step 3: Fetch Anthropic's Claude Code headless-mode doc**

Use WebSearch for "Claude Code headless mode claude -p documentation" on docs.anthropic.com / docs.claude.com. Save as:
```
research/anthropic-headless.md
```

- [ ] **Step 4: Fetch Anthropic's skill authoring doc (if public)**

Use WebSearch for "Claude Code skills SKILL.md frontmatter authoring". Save as:
```
research/anthropic-skills.md
```

If nothing public, skip and rely on the already-loaded skill-creator plugin for conventions.

- [ ] **Step 5: Commit (research only — not shipped)**

```bash
git add research/
git commit -m "Add raw reference material from Huntley, Willison, Anthropic docs"
```

---

## Task 13: Distill reference — huntley-ralph-pattern.md

**Files:**
- Create: `skills/ralph/references/huntley-ralph-pattern.md`

- [ ] **Step 1: Write the distilled reference**

Using content from `research/huntley-*.md`, create `skills/ralph/references/huntley-ralph-pattern.md` with this exact structure:
```markdown
---
source: Geoffrey Huntley, "Ralph Wiggum as a software engineer"
source_urls:
  - <URL of primary post>
  - <URL of follow-up, if any>
captured: 2026-04-17
---

# Huntley's Ralph Pattern (Distilled)

## The core idea (1-2 sentences)

<one-paragraph summary of what Ralph is and why it works>

## Key invariants Huntley emphasizes

- <bullet>
- <bullet>
- <bullet>

## What Huntley warns against

- <bullet>

## Representative quote (fair-use)

> "<short direct quote, attributed>"
```

Total length: 200–350 words. No interpretation beyond what the source supports.

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/references/huntley-ralph-pattern.md
git commit -m "Add distilled Huntley Ralph-pattern reference"
```

---

## Task 14: Distill reference — willison-notes.md

**Files:**
- Create: `skills/ralph/references/willison-notes.md`

- [ ] **Step 1: Write the distilled reference**

Using content from `research/willison-*.md`, create `skills/ralph/references/willison-notes.md` with this exact structure:
```markdown
---
source: Simon Willison — Claude Code / headless automation notes
source_urls:
  - <URL(s) of cited posts>
captured: 2026-04-17
---

# Willison Notes (Distilled)

## Relevance to Ralph

<1-2 sentences. If Willison hasn't written directly about Ralph, note that explicitly: "Willison does not use the term Ralph but documents analogous unattended-loop patterns in…">

## Headless-mode tips

- <bullet from source>
- <bullet from source>

## PROMPT construction observations

- <bullet from source>

## Cautions

- <bullet from source>

## Representative quote (fair-use)

> "<short direct quote, attributed>"
```

Length: 150–300 words. No interpretation beyond what the source supports.

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/references/willison-notes.md
git commit -m "Add distilled Willison notes reference"
```

---

## Task 15: Distill reference — loop-protocol.md

**Files:**
- Create: `skills/ralph/references/loop-protocol.md`

This is our own algorithm spec, not a distillation.

- [ ] **Step 1: Write loop-protocol.md**

Create `skills/ralph/references/loop-protocol.md`:
```markdown
# Ralph D-Mode Loop Protocol

The parent Claude session executes this algorithm. The semantics match
`orchestrator/run.sh` exactly — that script is the canonical implementation
and is what the test suite verifies.

## State

- `iter` (int, starts 0)
- `start_epoch` (int, set once at start)
- `last_head` (string, last seen `git rev-parse HEAD`)
- `no_progress` (int, starts 0)
- `consec_err` (int, starts 0)

## Config (loaded from `ralph.config.json` or env)

| Key | Default |
|---|---|
| `max_iter` | 50 |
| `max_wall_min` | 120 |
| `no_progress_n` | 3 |
| `consec_err_n` | 3 |
| `log_file` | `ralph.log` |
| `done_file` | `DONE.md` |
| `child_cmd` | `claude -p --dangerously-skip-permissions` |
| `verify_cmd` | (empty) |
| `prompt_file` | `PROMPT.md` |

## Preflight (fail fast)

1. `git rev-parse --is-inside-work-tree` — must succeed.
2. `prompt_file` must exist.

## Iteration

```
iter += 1
if iter > max_iter: STOP (reason=max_iter)
if now - start_epoch >= max_wall_min*60: STOP (reason=max_wall)

run: child_cmd -- "$(cat prompt_file)"; capture rc; tee log_file

if exists(done_file):
    if verify_cmd is set:
        run verify_cmd; if rc==0: STOP (reason=done_verified)
                        else: delete done_file; continue
    else: STOP (reason=done)

cur_head = git rev-parse HEAD
if cur_head == last_head:
    no_progress += 1
    if no_progress >= no_progress_n: STOP (reason=no_progress)
else:
    no_progress = 0
    last_head = cur_head

if rc != 0:
    consec_err += 1
    if consec_err >= consec_err_n: STOP (reason=consec_err)
else:
    consec_err = 0

repeat
```

## Parent's responsibilities each iteration

1. Append a delimiter + child output to `log_file` (not to chat context).
2. Keep a short human-readable status line in chat: `"iter N/max | no_progress X/N_max | elapsed Ym"`.
3. On STOP, emit a one-paragraph summary: iterations used, stop reason, final `git log --oneline -n 5`, path to `log_file`.

## Non-negotiable safety rules

- Never run outside a git repo.
- Never modify `prompt_file` unless the template declares `allow_prompt_annotation: true`.
- Never edit config at runtime.
- If any two stop conditions fire simultaneously, prefer the safer (done_verified > done > consec_err > no_progress > max_wall > max_iter).
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/references/loop-protocol.md
git commit -m "Add loop-protocol reference (D-mode algorithm spec)"
```

---

## Task 16: Distill reference — stop-conditions.md

**Files:**
- Create: `skills/ralph/references/stop-conditions.md`

- [ ] **Step 1: Write stop-conditions.md**

Create `skills/ralph/references/stop-conditions.md`:
```markdown
# Stop Conditions

Ralph stops when *any* of these fire. Each is independent; whichever triggers first wins.

| Condition | Trigger | Log tag | Exit |
|---|---|---|---|
| `done_verified` | `DONE.md` exists AND `verify_cmd` passes (or none set) | `STOP DONE.md detected + verify passed` / `STOP DONE.md detected` | 0 |
| `no_progress` | `no_progress_n` consecutive iterations with unchanged `git rev-parse HEAD` | `STOP no_progress` | 0 |
| `max_wall` | Elapsed seconds ≥ `max_wall_min * 60` (or `max_wall_sec` override) | `STOP max_wall reached` | 0 |
| `max_iter` | `iter > max_iter` | `STOP max_iter reached` | 0 |
| `consec_err` | `consec_err_n` consecutive child exits with non-zero rc | `STOP consecutive_errors` | 2 |

## Tuning guide

- **Fast-converging tasks** (bug-hunt with one failing test): `max_iter=20, no_progress_n=2`.
- **Broad sweeps** (refactor-sweep across many files): `max_iter=100, no_progress_n=5, max_wall_min=240`.
- **Overnight runs**: set `max_wall_min` to room for ~8h but keep `consec_err_n=3` so a broken child loop doesn't burn tokens until morning.

## Tripwires not included (and why)

- **Token/cost cap**: CLI does not expose reliable per-call token counts. Rely on `max_iter` + `max_wall`.
- **File-count cap**: easily circumvented (child could rewrite same file). `no_progress` on git is the real signal.
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/references/stop-conditions.md
git commit -m "Add stop-conditions reference"
```

---

## Task 17: Distill reference — sonnet-4-6-tips.md

**Files:**
- Create: `skills/ralph/references/sonnet-4-6-tips.md`

- [ ] **Step 1: Write sonnet-4-6-tips.md**

Create `skills/ralph/references/sonnet-4-6-tips.md`:
```markdown
# Running Ralph Under Sonnet 4.6

The parent (orchestrator) runs at whatever model the user's Claude Code session
is configured to. When that is Sonnet 4.6, expect these differences from Opus:

- **Shorter working-memory for implicit state.** Keep iteration bookkeeping in
  files (`ralph.log`, `PROMPT.md`, `DONE.md`), not in chat. The loop-protocol
  already enforces this — don't deviate.
- **More conservative stop decisions.** If in doubt whether to stop, stop.
  `ralph.log` preserves everything; user can resume trivially.
- **Child sessions are also Sonnet 4.6.** Do not expect child to do
  multi-file synthesis that Opus handles casually. Templates should be
  narrow and concrete.
- **Retries don't help unless PROMPT.md changes.** If `consec_err` is rising,
  stop rather than hoping the next child will behave differently — it won't
  have any new information unless the user intervenes.

## Template-authoring implications

- Each template's `goal` placeholder should be filled with a single, concrete
  target (one file, one spec section, one failing test).
- Templates should explicitly instruct the child to write `DONE.md` *only*
  when a stated, checkable condition holds (e.g., `pytest tests/foo.py::bar -v`
  passes), and should ship a matching `verify_cmd` in the config.
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/references/sonnet-4-6-tips.md
git commit -m "Add Sonnet 4.6 tips reference"
```

---

## Task 18: SKILL.md — skill entry

**Files:**
- Create: `skills/ralph/SKILL.md`

- [ ] **Step 1: Write SKILL.md**

Create `skills/ralph/SKILL.md`:
```markdown
---
name: ralph
description: Use when the user wants to run an unattended, iterative "Ralph Wiggum" loop to drive a specific coding goal to completion across many fresh Claude sessions — examples include "keep iterating until this test passes", "refactor all X to Y across the repo overnight", "implement spec.md step by step", "backfill tests", or "fill docstrings across the public API". Not for single-session work (use `/loop` instead).
---

# Ralph — Unattended Iteration Skill

You (the parent Claude session) are the orchestrator of a Ralph loop. You spawn fresh `claude -p` child sessions via Bash, each reading the same PROMPT.md, until a stop condition fires.

## When to use this skill

The user wants to run a long-horizon coding task unattended, where each iteration should start with a fresh context. Typical signals:
- "Keep trying until X is true"
- "Run overnight to…"
- "Use Ralph / run the Ralph loop"
- The user explicitly invokes `/ralph`

Do NOT use this skill for:
- Single-session iterative work (use `/loop` or just iterate normally).
- Tasks that genuinely need accumulated context (Ralph's strength is fresh contexts).

## What to do — checklist

1. Read `references/loop-protocol.md` and follow it exactly.
2. Read `references/stop-conditions.md` to know when to halt.
3. If the user named a template, copy `templates/<name>.md` to `./PROMPT.md` (refuse to overwrite unless user confirms) and substitute the goal. If the user did not, read all five templates and propose the best fit.
4. Load or create `ralph.config.json` (values in `references/loop-protocol.md`).
5. Run preflight: verify `git rev-parse --is-inside-work-tree` succeeds and `PROMPT.md` exists.
6. Enter the loop per `loop-protocol.md`. Each iteration:
   - Spawn child: `Bash("claude -p --dangerously-skip-permissions -- \"$(cat PROMPT.md)\"")`.
   - Append output to `ralph.log` via `Bash`. Do NOT paste child output into chat — only a one-line status.
   - Check stop conditions in the priority order from `stop-conditions.md`.
7. On stop, emit a short summary (see `loop-protocol.md` "Parent's responsibilities").

## Offline constraints

This skill runs on machines with no outbound internet. All reference material needed is under `references/`. Do NOT attempt WebFetch, WebSearch, or context7.

## Fallback: pure-bash mode

If the user prefers to run without a parent Claude session, point them at `orchestrator/run.sh`, which implements the same algorithm as a standalone bash script. They run it in a terminal; they can close their Claude Code session.

## Model notes

Read `references/sonnet-4-6-tips.md` before starting if the session is on Sonnet 4.6 (default in the target environment).
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/SKILL.md
git commit -m "Add SKILL.md entry for ralph skill"
```

---

## Task 19: Template — bug-hunt.md

**Files:**
- Create: `skills/ralph/templates/bug-hunt.md`

Each template is a PROMPT.md body with:
- Frontmatter: `template_name`, `verify_cmd` (recommended), `allow_prompt_annotation` (default false)
- `{{goal}}` placeholder

- [ ] **Step 1: Write bug-hunt.md**

Create `skills/ralph/templates/bug-hunt.md`:
```markdown
---
template_name: bug-hunt
verify_cmd: "{{verify_cmd}}"
allow_prompt_annotation: false
---

# Ralph Task: Bug Hunt

## Goal

{{goal}}

## Definition of done

The command `{{verify_cmd}}` exits 0.

## Your job this iteration

You are a fresh session. You remember nothing from past iterations — read the repo and `ralph.log` (tail it) to see what was tried.

1. Run `{{verify_cmd}}`. If it passes, write `DONE.md` with a one-line reason and exit.
2. If it fails, read the failure output carefully.
3. Form one concrete hypothesis. Pick the smallest change that would test it.
4. Make the change. Commit with message `ralph: <short hypothesis>`.
5. Run `{{verify_cmd}}` again. If it now passes, write `DONE.md` and exit.
6. If not, commit anyway (so the parent sees progress), and exit — the next iteration will pick up.

## Rules

- Do not alter `PROMPT.md`.
- One hypothesis per iteration. Do not accumulate speculative changes.
- If you cannot form a hypothesis, append one paragraph describing the blocker to `ralph.log` and exit without committing — the parent will stop via no_progress.
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/templates/bug-hunt.md
git commit -m "Add bug-hunt template"
```

---

## Task 20: Template — refactor-sweep.md

**Files:**
- Create: `skills/ralph/templates/refactor-sweep.md`

- [ ] **Step 1: Write refactor-sweep.md**

Create `skills/ralph/templates/refactor-sweep.md`:
```markdown
---
template_name: refactor-sweep
verify_cmd: "{{verify_cmd}}"
allow_prompt_annotation: false
---

# Ralph Task: Refactor Sweep

## Goal

{{goal}}

## Definition of done

Every occurrence of the pattern described in the goal is converted, and the full build/test command `{{verify_cmd}}` passes.

## Your job this iteration

1. Run `git grep -l <pattern-from-goal>` (adapt to the pattern). If zero results AND `{{verify_cmd}}` passes, write `DONE.md` and exit.
2. Otherwise pick **one** file with remaining occurrences.
3. Convert *that file only*. Run `{{verify_cmd}}` scoped to anything that could be affected.
4. If the scoped check passes, `git commit -m "ralph refactor: <file>"`.
5. Exit. Do not touch other files this iteration.

## Rules

- One file per iteration. This is deliberate — keeps diffs small and reviewable.
- Do not invent new abstractions. Mechanical conversion only.
- If the goal is ambiguous when applied to a concrete file, log the ambiguity to `ralph.log` and exit without commit — the parent will stop via no_progress.
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/templates/refactor-sweep.md
git commit -m "Add refactor-sweep template"
```

---

## Task 21: Template — spec-to-impl.md

**Files:**
- Create: `skills/ralph/templates/spec-to-impl.md`

- [ ] **Step 1: Write spec-to-impl.md**

Create `skills/ralph/templates/spec-to-impl.md`:
```markdown
---
template_name: spec-to-impl
verify_cmd: "{{verify_cmd}}"
allow_prompt_annotation: true
---

# Ralph Task: Spec to Implementation

## Goal

Implement the spec in `{{spec_path}}` section by section. Overall goal: {{goal}}

## Definition of done

All sections of `{{spec_path}}` are implemented and `{{verify_cmd}}` passes.

## Your job this iteration

1. Read `{{spec_path}}`. Each top-level section (`##`) is a unit of work.
2. Read `ralph.log` tail to see which sections have already been committed (look for `ralph spec: §<section>` commits).
3. Pick the **next** unimplemented section.
4. Use TDD: write a failing test derived from the section's acceptance criteria, then implement, then verify.
5. `git commit -m "ralph spec: §<section heading>"`.
6. If this was the last section AND `{{verify_cmd}}` passes, write `DONE.md` and exit.

## Rules

- One section per iteration.
- If a section requires design decisions not present in the spec, append a one-line "QUESTION:" to `ralph.log` and exit without commit. The parent may annotate `PROMPT.md` with a clarification (this template has `allow_prompt_annotation: true`).
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/templates/spec-to-impl.md
git commit -m "Add spec-to-impl template"
```

---

## Task 22: Template — test-backfill.md

**Files:**
- Create: `skills/ralph/templates/test-backfill.md`

- [ ] **Step 1: Write test-backfill.md**

Create `skills/ralph/templates/test-backfill.md`:
```markdown
---
template_name: test-backfill
verify_cmd: "{{verify_cmd}}"
allow_prompt_annotation: false
---

# Ralph Task: Test Backfill

## Goal

Add tests for untested modules. Scope: {{goal}}

## Definition of done

Every file in the scope has at least one test targeting its public API, and `{{verify_cmd}}` passes.

## Your job this iteration

1. Identify untested files in scope. Heuristic: file `src/foo/bar.py` is "untested" if no file under `tests/` grep-matches `import .*bar` or `from .*bar`. Adapt the heuristic to the repo's test conventions — check `ralph.log` tail for any prior heuristic notes.
2. If no untested files remain AND `{{verify_cmd}}` passes, write `DONE.md` and exit.
3. Pick **one** untested file. Read it to understand the public API (exported names).
4. Write tests for the happy path of each exported symbol, plus one obvious edge case per symbol. Do not over-reach into internals.
5. Run `{{verify_cmd}}`. If it passes, `git commit -m "ralph tests: <target file>"` and exit.
6. If new tests fail due to bugs in the target file, revert the tests and append a one-line "BUG:" to `ralph.log` instead — Ralph's job here is test coverage, not bug fixing.

## Rules

- One target file per iteration.
- No mocking the unit under test.
- Keep tests terse and focused — if a test is longer than the code it tests, simplify.
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/templates/test-backfill.md
git commit -m "Add test-backfill template"
```

---

## Task 23: Template — doc-sweep.md

**Files:**
- Create: `skills/ralph/templates/doc-sweep.md`

- [ ] **Step 1: Write doc-sweep.md**

Create `skills/ralph/templates/doc-sweep.md`:
```markdown
---
template_name: doc-sweep
verify_cmd: "{{verify_cmd}}"
allow_prompt_annotation: false
---

# Ralph Task: Documentation Sweep

## Goal

Fill in missing docstrings / doc comments for public API symbols. Scope: {{goal}}

## Definition of done

Every public symbol in scope has a docstring, and `{{verify_cmd}}` (typically a linter or docstring checker) passes.

## Your job this iteration

1. Run a scope grep for public symbols without docstrings. If zero AND `{{verify_cmd}}` passes, write `DONE.md` and exit.
2. Pick **one** file with missing docstrings.
3. For each missing docstring: write one that explains *what the symbol does and when to use it* — not *how it is implemented*. Include parameter types and return type if the language conventions expect them.
4. Do NOT modify runtime behavior. If a change would be needed to make the docstring honest, append a "CODE-DOC-MISMATCH:" note to `ralph.log` and skip that symbol this iteration.
5. `git commit -m "ralph docs: <file>"`.
6. Exit.

## Rules

- One file per iteration.
- Never write speculative or vague docstrings. "Does the thing" is worse than no docstring.
- Do not touch implementation.
```

- [ ] **Step 2: Commit**

```bash
git add skills/ralph/templates/doc-sweep.md
git commit -m "Add doc-sweep template"
```

---

## Task 24: Template validator test

**Files:**
- Create: `tests/test_templates.sh`

- [ ] **Step 1: Write template validator test**

Create `tests/test_templates.sh`:
```bash
#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

TPL_DIR="$REPO_DIR/skills/ralph/templates"
EXPECTED=(bug-hunt refactor-sweep spec-to-impl test-backfill doc-sweep)

for name in "${EXPECTED[@]}"; do
  f="$TPL_DIR/$name.md"
  assert_file_exists "$f"

  if [[ -f "$f" ]]; then
    head1=$(head -n1 "$f")
    assert_eq "---" "$head1" "$name: starts with frontmatter"

    content=$(cat "$f")
    assert_contains "$content" "template_name: $name" "$name: has template_name"
    assert_contains "$content" "{{goal}}" "$name: has {{goal}} placeholder"
    assert_contains "$content" "allow_prompt_annotation:" "$name: declares allow_prompt_annotation"
  fi
done

finish "test_templates"
```

- [ ] **Step 2: Run**

Run: `bash tests/test_templates.sh`
Expected: `=== test_templates: 20 pass, 0 fail ===` (5 templates × 4 checks).

- [ ] **Step 3: Commit**

```bash
git add tests/test_templates.sh
git commit -m "Add template structure validator test"
```

---

## Task 25: Slash command — commands/ralph.md

**Files:**
- Create: `commands/ralph.md`

- [ ] **Step 1: Write commands/ralph.md**

Create `commands/ralph.md`:
```markdown
---
description: Start a Ralph (unattended-iteration) loop using a bundled template
argument-hint: "[template-name] [goal]"
---

# /ralph — Start a Ralph loop

Usage: `/ralph <template-name> <goal>`

Templates: `bug-hunt`, `refactor-sweep`, `spec-to-impl`, `test-backfill`, `doc-sweep`.

## What you do

Before invoking the ralph skill:

1. Parse `$1` as template name and the rest as the goal. If `$1` is missing or not in the list above, list the five templates and ask the user which one.
2. Verify `./PROMPT.md` does NOT already exist. If it does, ask the user: overwrite or use the existing file?
3. Copy `~/.claude/skills/ralph/templates/<template-name>.md` to `./PROMPT.md`.
4. Replace `{{goal}}` in `./PROMPT.md` with the goal string. If the template references other placeholders (`{{verify_cmd}}`, `{{spec_path}}`), ask the user for them one at a time.
5. Ensure a git repo exists (`git rev-parse --is-inside-work-tree`). If not, refuse.
6. Invoke the `ralph` skill.

Arguments: $ARGUMENTS
```

- [ ] **Step 2: Commit**

```bash
git add commands/ralph.md
git commit -m "Add /ralph slash command"
```

---

## Task 26: Examples and orchestrator README

**Files:**
- Create: `skills/ralph/examples/example-invocation.md`
- Create: `skills/ralph/orchestrator/README.md`

- [ ] **Step 1: Write example-invocation.md**

Create `skills/ralph/examples/example-invocation.md`:
```markdown
# Example: Bug Hunt with Ralph

```
User: /ralph bug-hunt fix the failing test in src/auth/login.test.js
Claude: I'll use the bug-hunt template. I need a verify command for this —
        what command runs just that failing test?
User: npm test -- src/auth/login.test.js
Claude: [copies templates/bug-hunt.md → PROMPT.md,
         substitutes goal and verify_cmd,
         writes ralph.config.json with max_iter=20, no_progress_n=2,
         invokes the ralph skill]

[… orchestrator runs 5 iterations, each spawning `claude -p` …]

Claude: Ralph stopped. Reason: DONE.md detected + verify passed.
        5 iterations, 11 minutes elapsed, 3 commits.
        ralph.log at ./ralph.log.
```

## Example: Overnight refactor sweep

```
User: /ralph refactor-sweep convert all CommonJS require() to ES imports in src/
Claude: Verify command? (what should pass at the end?)
User: npm test && npm run typecheck
Claude: [sets max_iter=100, max_wall_min=480, no_progress_n=5]

[runs overnight, one file per iteration, committing each]

Claude (next morning): Stopped at iteration 47 — max_wall reached.
       39 files converted, 0 errors. `npm test` passes. 8 files remain —
       resume with `/ralph refactor-sweep ...` again to continue.
```
```

- [ ] **Step 2: Write orchestrator/README.md**

Create `skills/ralph/orchestrator/README.md`:
```markdown
# orchestrator/run.sh

Pure-bash implementation of the Ralph loop. Use this when you want Ralph to run without keeping a parent Claude Code session open.

## Usage

```bash
cd <your-repo>
echo "<goal text>" > PROMPT.md
<path-to>/run.sh
```

Or with a config file:

```bash
cat > ralph.config.json <<EOF
{ "max_iter": 30, "no_progress_n": 2, "verify_cmd": "npm test" }
EOF
<path-to>/run.sh --config ralph.config.json
```

## Env var overrides

See `run.sh --help`.

## When to prefer run.sh over the skill

- You want to close your Claude Code session and have Ralph keep going.
- You're running under `nohup` / `tmux` / `screen` for persistence.
- You want zero parent-side context accumulation (run.sh has no LLM in the parent at all).

## When to prefer the skill

- You want the parent to make judgment calls (is progress stalled for a real reason?).
- You want a short human summary in chat without tailing `ralph.log`.
```

- [ ] **Step 3: Commit**

```bash
git add skills/ralph/examples/ skills/ralph/orchestrator/README.md
git commit -m "Add example invocations and orchestrator README"
```

---

## Task 27: install.sh (bundled into zip)

**Files:**
- Create: `build/install.sh`

- [ ] **Step 1: Write install.sh**

Create `build/install.sh`:
```bash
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
```

```bash
chmod +x build/install.sh
```

- [ ] **Step 2: Commit**

```bash
git add build/install.sh
git commit -m "Add install.sh for offline package"
```

---

## Task 28: INSTALL.md for end user

**Files:**
- Create: `build/INSTALL.md`

- [ ] **Step 1: Write INSTALL.md**

Create `build/INSTALL.md`:
```markdown
# Ralph Skill — Install

## Prerequisites

- Claude Code 2.1 or later, with bash shell available.
- The machine is inside a git-managed project when you run Ralph.

## Install (automated)

```bash
unzip ralph-skill-pkg-<date>.zip
cd ralph-skill-pkg
bash install.sh
```

This copies:
- `skills/ralph/` → `~/.claude/skills/ralph/`
- `commands/ralph.md` → `~/.claude/commands/ralph.md`

Any existing `~/.claude/skills/ralph/` is backed up with a timestamp.

## Install (manual)

```bash
unzip ralph-skill-pkg-<date>.zip
cp -R ralph-skill-pkg/skills/ralph ~/.claude/skills/
cp ralph-skill-pkg/commands/ralph.md ~/.claude/commands/
```

## Verify integrity

```bash
sha256sum -c ralph-skill-pkg-<date>.zip.sha256
# Expected: ralph-skill-pkg-<date>.zip: OK
```

## First run

```bash
cd <your git project>
# Ask Claude:  /ralph bug-hunt "fix failing tests in src/foo.test.js"
# Or:          "use the ralph skill to refactor all X to Y"
```

## Uninstall

```bash
rm -rf ~/.claude/skills/ralph ~/.claude/commands/ralph.md
```
```

- [ ] **Step 2: Commit**

```bash
git add build/INSTALL.md
git commit -m "Add end-user INSTALL.md"
```

---

## Task 29: build.sh — produce zip + sha256

**Files:**
- Create: `build/build.sh`

- [ ] **Step 1: Write build.sh**

Create `build/build.sh`:
```bash
#!/usr/bin/env bash
set -eu

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

DATE=$(date +%Y%m%d)
VERSION=$(cat VERSION)
STAGE="tmp/ralph-skill-pkg"
ZIP="dist/ralph-skill-pkg-${DATE}.zip"

rm -rf tmp dist
mkdir -p "$STAGE" dist

# Layout inside zip:
cp -R skills "$STAGE/"
cp -R commands "$STAGE/"
cp build/install.sh "$STAGE/"
cp build/INSTALL.md "$STAGE/"
cp LICENSE "$STAGE/"
echo "$VERSION" > "$STAGE/VERSION"

(
  cd tmp
  zip -qr "$REPO_DIR/$ZIP" "ralph-skill-pkg"
)

shasum -a 256 "$ZIP" > "$ZIP.sha256"

echo "Built: $ZIP"
echo "       $ZIP.sha256"
shasum -a 256 "$ZIP"
```

```bash
chmod +x build/build.sh
```

- [ ] **Step 2: Smoke-test the build**

Run:
```bash
cd /Users/pistosmin/develop/ralph-skill
make build
ls dist/
```
Expected: `ralph-skill-pkg-<YYYYMMDD>.zip` and `.zip.sha256` present.

- [ ] **Step 3: Commit**

```bash
git add build/build.sh
git commit -m "Add build.sh that produces dist zip and sha256"
```

---

## Task 30: Packaging integration test

**Files:**
- Create: `tests/test_packaging.sh`

- [ ] **Step 1: Write test_packaging.sh**

Create `tests/test_packaging.sh`:
```bash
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
(cd dist && shasum -a 256 -c "$(basename "$SHA")") >/dev/null
assert_eq "0" "$?" "sha256 verification"

rm -rf "$TMP" "$FAKE_HOME"
finish "test_packaging"
```

- [ ] **Step 2: Run**

Run: `bash tests/test_packaging.sh`
Expected: all assertions pass.

- [ ] **Step 3: Full suite**

Run: `make test`
Expected: all test files pass.

- [ ] **Step 4: Commit**

```bash
git add tests/test_packaging.sh
git commit -m "Add packaging integration test"
```

---

## Task 31: Local-install smoke test + end-to-end hand verification

**Files:**
- (no new files — verification)

- [ ] **Step 1: Install locally**

Run:
```bash
cd /Users/pistosmin/develop/ralph-skill
make install-local
```
Expected: files copied to `~/.claude/skills/ralph/` and `~/.claude/commands/ralph.md`.

- [ ] **Step 2: In a scratch repo, invoke the skill**

```bash
SCRATCH=$(mktemp -d)
cd "$SCRATCH"
git init -q
git config user.email "t@t"; git config user.name "t"
git commit --allow-empty -q -m "init"
echo "print('hello')" > script.py
git add script.py; git commit -q -m "script"
```

Then in a Claude Code session, run:
```
/ralph bug-hunt "make script.py print 'goodbye' instead of 'hello'. verify with: python3 script.py | grep -q goodbye"
```

Expected: Claude copies template to PROMPT.md, prompts for `verify_cmd` if not provided, then starts the loop. A single iteration should suffice — child edits script.py, writes DONE.md, parent verifies, stops with success.

Record the observed iteration count, stop reason, and final `ralph.log` in a scratch note for reference.

- [ ] **Step 3: Uninstall local copy to avoid clutter**

```bash
rm -rf ~/.claude/skills/ralph ~/.claude/commands/ralph.md
```

- [ ] **Step 4: Commit a run-log artifact if useful**

(If the end-to-end produced a notable log worth keeping, copy a sanitized version to `docs/end-to-end-log.md` and commit.)

---

## Task 32: Produce the final transport artifact

**Files:**
- (builds into `dist/`)

- [ ] **Step 1: Clean build**

```bash
cd /Users/pistosmin/develop/ralph-skill
make clean
make test
make build
```

Expected:
- all tests pass
- `dist/ralph-skill-pkg-<YYYYMMDD>.zip` and `.zip.sha256` produced

- [ ] **Step 2: Record hash for the reviewer**

```bash
cat dist/ralph-skill-pkg-*.zip.sha256
```

Copy the output into `docs/release-<date>.md` for easy reference when the internal-network security reviewer asks.

- [ ] **Step 3: Final commit (release tag optional)**

```bash
git add docs/release-*.md
git commit -m "Record release hash for v$(cat VERSION)"
# Optional:
git tag "v$(cat VERSION)"
```

- [ ] **Step 4: Handoff**

The artifact at `dist/ralph-skill-pkg-<YYYYMMDD>.zip` is ready for transport. On the corporate PC:

```bash
unzip ralph-skill-pkg-<YYYYMMDD>.zip
cd ralph-skill-pkg
sha256sum -c ../ralph-skill-pkg-<YYYYMMDD>.zip.sha256
bash install.sh
```

Done.

---

## Final checklist (all tasks complete)

- [ ] `make test` passes
- [ ] `make build` produces zip + sha256
- [ ] Local install (`make install-local`) succeeds and `/ralph` is discoverable
- [ ] End-to-end scratch-repo test succeeded in at least one template
- [ ] Zip verified by extracting into sandbox and running mock install
- [ ] All distilled references cite source URL + capture date
- [ ] `research/` present in repo but *not* in the zip
