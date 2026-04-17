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
