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

## Safety (non-negotiable)

- Refuse to run outside a git repo.
- Prefer `.claude/settings.json` `permissions.allow` over `--dangerously-skip-permissions` when possible (see `references/willison-notes.md` for the cautionary tale).
- If the user is running Ralph in their main working copy (not a branch/worktree), suggest they switch first — a bad iteration can wreck uncommitted work.
