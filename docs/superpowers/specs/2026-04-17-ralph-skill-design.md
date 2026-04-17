# Ralph Skill — Design

Date: 2026-04-17
Author: pistosmin
Target: Claude Code 2.1.110, Sonnet 4.6, offline/internal-network PC
Status: Approved for planning

## 1. Problem

A "Ralph Wiggum" loop (as popularized by Geoffrey Huntley) is a proven pattern for unattended, long-horizon coding tasks: Claude is invoked repeatedly in fresh sessions against a stable PROMPT.md until a goal is met. The technique is simple in spirit but fragile in practice without guardrails — runaway iterations, silent no-progress, ambiguous stop conditions.

The user needs to run this pattern on a corporate PC that has:
- Internal npm mirror only (limited packages)
- No general outbound internet (no WebFetch, WebSearch, context7)
- Playwright partially permitted via workaround; other MCP servers not generally available
- Sonnet 4.6 usable (Opus not available)
- No policy block on `claude -p` headless invocation or `--dangerously-skip-permissions`
- Bash available; PowerShell blocked

The goal is to produce a Claude Code skill (plus a companion slash command) that encapsulates a validated Ralph workflow, with reference material baked in so it works fully offline.

## 2. Success Criteria

1. A single zipped artifact can be carried into the internal PC and, after unzip + copy, makes `/ralph` and the "ralph" skill immediately usable with no further downloads.
2. Running the skill with one of the shipped templates produces a working PROMPT.md and starts a safe, bounded orchestrator loop.
3. The orchestrator halts correctly under all defined stop conditions (DONE.md, no-progress, max iterations, wall-time) — verified by at least one happy-path and one edge-case test.
4. All reference material (distilled from Huntley, Willison, and other cited originals) is present as static files under `references/`, citing source URLs and capture dates, so the skill works with zero runtime network access.

## 3. Scope

In scope:
- Bash-only orchestration
- Claude-as-orchestrator (spawns `claude -p` children) — "Pattern D"
- 5 PROMPT.md templates: `bug-hunt`, `refactor-sweep`, `spec-to-impl`, `test-backfill`, `doc-sweep`
- Balanced guardrails (max iterations, max wall time, DONE.md, N-consecutive-no-progress, log file)
- Skill auto-invocation (via `description`) and explicit `/ralph` slash command
- Transport zip + SHA256

Out of scope:
- PowerShell / Windows-native support
- Session-internal looping (already covered by `/loop`)
- External cron/systemd scheduling (user can add)
- Token/cost metering (not reliably observable from CLI)
- Non-git repositories (no-progress detection relies on `git`)

## 4. Architecture

### 4.1 Loop pattern (Pattern D)

Parent Claude session runs the orchestrator. Each iteration spawns a fresh, independent `claude -p` child via the Bash tool. Child writes/edits files in the working directory; parent observes repo state and decides whether to continue.

```
[Parent Claude session]
  loop until stop:
    1. Read PROMPT.md
    2. Bash: claude -p --dangerously-skip-permissions -- "$(cat PROMPT.md)"
    3. Append child output to ralph.log
    4. Check stop conditions:
       - exists(DONE.md) → stop (success)
       - elapsed > max_wall_minutes → stop (timeout)
       - iteration >= max_iterations → stop (cap)
       - git HEAD unchanged for N consecutive iterations → stop (stall)
    5. (Optional, off by default) Append a one-line progress note to PROMPT.md
       — enabled only if the template sets `allow_prompt_annotation: true`.
  emit summary
```

Child session has no memory across iterations — PROMPT.md is the sole persistent instruction. The working tree, `ralph.log`, and `DONE.md` (when the child chooses to create it) are the only communication channels.

### 4.2 Skill layout

```
.claude/skills/ralph/
  SKILL.md                    # entry: frontmatter + orchestrator protocol
  references/
    huntley-ralph-pattern.md  # distilled, cited
    willison-notes.md         # distilled, cited
    loop-protocol.md          # our D-mode algorithm in detail
    sonnet-4-6-tips.md        # orchestrator-quality notes for Sonnet
    stop-conditions.md        # exhaustive stop-condition rules
  templates/
    bug-hunt.md
    refactor-sweep.md
    spec-to-impl.md
    test-backfill.md
    doc-sweep.md
  examples/
    example-invocation.md     # a full /ralph run, annotated
  orchestrator/
    run.sh                    # optional pure-bash fallback (A-mode)
    README.md                 # when to prefer run.sh over Claude-orchestrated
```

### 4.3 Slash command

```
.claude/commands/ralph.md
```

Wraps the skill with an explicit invocation: `/ralph [template] [goal]`.
- If `template` is given, copies `templates/<template>.md` → `./PROMPT.md` (only if PROMPT.md absent or `--force`), fills in the goal.
- Invokes the `ralph` skill.

### 4.4 Guardrails (balanced)

Config file: `ralph.config.json` at repo root (auto-created on first run with defaults).

| Key | Default | Purpose |
|---|---|---|
| `max_iter` | 50 | Hard cap on iterations |
| `max_wall_min` | 120 | Wall-clock minutes cap |
| `no_progress_n` | 3 | N consecutive unchanged git HEADs → stop |
| `consec_err_n` | 3 | N consecutive child non-zero exits → stop |
| `log_file` | `ralph.log` | Append-only iteration log |
| `done_file` | `DONE.md` | Child creates this to signal success |
| `child_cmd` | `claude -p --dangerously-skip-permissions` | Override to use permission allowlist instead |
| `verify_cmd` | (empty) | Optional shell command to confirm `done_file` is legitimate |
| `prompt_file` | `PROMPT.md` | The persistent instruction file read each iteration |

All overridable; SKILL.md explains each.

### 4.5 Safety posture

- `--dangerously-skip-permissions` is the default only because the user has confirmed it is permitted in their environment. SKILL.md shows the allowlist alternative (`.claude/settings.json` `permissions.allow`) for users who prefer it.
- Parent refuses to start in a non-git directory (prevents wholesale destruction with no recovery path).
- Parent always commits (or notes) iteration boundaries in `ralph.log`, enabling rollback via `git reset` to any prior iteration.
- The skill's SKILL.md explicitly directs the parent to halt on any pattern of persistent child errors (e.g., 3 consecutive child exits with non-zero status) even if the child hasn't stalled `git`.

## 5. Data flow

```
user → /ralph bug-hunt "fix failing src/login.test.js"
     → slash command copies templates/bug-hunt.md → ./PROMPT.md, fills {goal}
     → slash command triggers Skill tool: ralph
     → parent Claude reads SKILL.md, loads ralph.config.json (or seeds defaults)
     → enters loop:
          bash(claude -p --dangerously-skip-permissions -- "$(cat PROMPT.md)")
          read child stdout → append ralph.log
          check DONE.md, git, iteration, time
     → on stop: parent emits summary (iterations used, final status, log path)
```

## 6. Error handling

| Failure | Response |
|---|---|
| `claude -p` child non-zero exit | Log, count toward consecutive-error counter. 3 consecutive errors → stop. |
| Child writes `DONE.md` but tests still fail | If the template declares `verify: <shell cmd>`, parent runs it before accepting DONE. Non-zero exit → delete DONE.md, continue loop, log the failure. |
| Git not initialized | Refuse to start, emit instruction. |
| PROMPT.md missing | Refuse to start, point at templates. |
| Config JSON malformed | Refuse to start, show schema. |
| Parent context bloat (long runs) | Rely on 2.1 auto-compaction; SKILL.md instructs parent to keep its own working notes terse, log verbatim output only to `ralph.log` file (not chat context). |

## 7. Testing strategy

Tests run in `tests/` inside the repo using a dummy project fixture.

1. **Unit-level (bash)**: `orchestrator/run.sh` standalone test with a mock `claude` binary that returns scripted outputs. Verifies stop-condition detection logic.
2. **Integration (Claude-orchestrated)**: Invoke the actual skill against a tiny fixture git repo with a deliberately failing test; confirm it runs 1-3 iterations and terminates correctly under a contrived `max_iterations: 2`.
3. **Template sanity**: For each of the 5 templates, verify the template file exists, renders with a goal placeholder, and produces a PROMPT.md that Claude can parse without syntactic error.
4. **Packaging test**: Unzip the transport artifact into a temp dir, copy to a mock `~/.claude/` layout, confirm the skill and slash command are detected by `claude --help` / Skill tool listing.

All tests runnable via one `make test` target.

## 8. Reference material plan

This machine has outbound internet. During implementation (not runtime), fetch and distill:

1. Geoffrey Huntley — "Ralph Wiggum as a software engineer" (original post)
2. Geoffrey Huntley — follow-up posts / code samples for Ralph
3. Simon Willison — Claude Code and headless-mode automation posts
4. Anthropic docs — Claude Code headless mode / `claude -p` reference
5. Anthropic docs — skill authoring and plugin spec (for correctness of our SKILL.md)

Each distilled reference in `references/` must include:
- Source URL
- Capture date (2026-04-17)
- Short summary (≤150 words)
- Direct quotes kept under fair-use length, attributed

## 9. Packaging & transport

Build output:

```
dist/
  ralph-skill-pkg-<YYYYMMDD>.zip
  ralph-skill-pkg-<YYYYMMDD>.zip.sha256
```

Zip contents:

```
ralph-skill-pkg/
  INSTALL.md                 # 2-step install: unzip, copy two dirs
  install.sh                 # optional automated install
  skills/ralph/              # → ~/.claude/skills/ralph/
  commands/ralph.md          # → ~/.claude/commands/ralph.md
  VERSION                    # semver
  LICENSE
```

`install.sh` rationale: one-line install reduces copy-paste mistakes on internal PC. The sha256 lets security review confirm the artifact wasn't tampered with in transit.

## 10. Open questions

None at design stage. Implementation plan (written next by writing-plans) will surface specifics.
