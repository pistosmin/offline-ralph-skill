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
