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
