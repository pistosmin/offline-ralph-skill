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
- Before claiming a function/file doesn't exist, `rg` / `git grep` for related identifiers — models commonly false-negative on this (per Huntley).
- No placeholder implementations. If the fix requires a real implementation, do the real one — if you can't finish it this iteration, commit what you have and exit.
- If you cannot form a hypothesis, append one paragraph describing the blocker to `ralph.log` and exit without committing — the parent will stop via no_progress.
