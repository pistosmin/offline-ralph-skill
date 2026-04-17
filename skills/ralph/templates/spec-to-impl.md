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
