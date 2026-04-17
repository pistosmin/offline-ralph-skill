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
