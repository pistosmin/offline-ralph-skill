---
source_url: https://github.com/anthropics/claude-code/blob/main/plugins/ralph-wiggum/README.md
fetched: 2026-04-17
author: Anthropic
---

# Ralph Wiggum Plugin — Official Anthropic Implementation

## Execution Model — IMPORTANT DIFFERENCE FROM OUR SKILL

The official Anthropic plugin uses a **Stop hook** to intercept session exit, not subprocess spawning:

- Stop hook (`hooks/stop-hook.sh`) blocks normal session exit
- Prompt persists within the single session; same prompt feeds back each iteration
- Claude reads modified files and git history between iterations
- **Single session** with hook-based re-entry (vs. our Pattern D which spawns fresh `claude -p` children)

Our skill's Pattern D is closer to Huntley's original bash loop. Both are valid; pick based on whether you want fresh context per iteration (us) or single-session with memory (Anthropic's plugin).

## Commands

```
/ralph-loop "<prompt>" --max-iterations <n> --completion-promise "<text>"
/cancel-ralph
```

Example:
```
/ralph-loop "Build a REST API for todos. Requirements: CRUD, validation, tests. Output <promise>COMPLETE</promise> when done." --completion-promise "COMPLETE" --max-iterations 50
```

## Safety Mechanisms Anthropic Emphasizes

1. **`--max-iterations` is the PRIMARY safety** — always set it. Don't rely on completion-promise alone.
2. **Completion promise is exact-string match**, not fuzzy — cannot handle "SUCCESS" OR "BLOCKED".
3. **Escape-hatch pattern** in prompt:
   ```
   # After 15 iterations, if not complete:
   # - Document what's blocking progress
   # - List what was attempted
   # - Suggest alternative approaches
   ```

## Prompt Best Practices

### Clear Completion Criteria
```
Build a REST API for todos.
When complete:
- All CRUD endpoints working
- Input validation in place
- Tests passing (coverage > 80%)
- Output: <promise>COMPLETE</promise>
```

### Incremental Goals
Break work into phases, one completion signal at the end.

### TDD Pattern
```
Implement feature X following TDD:
1. Write failing tests
2. Implement feature
3. Run tests, debug if fail, refactor
4. Repeat until green
5. Output: <promise>COMPLETE</promise>
```

## Use-Case Fit

✅ Good for:
- Well-defined tasks with automatic verification (tests, linters)
- Iterative refinement (getting tests to pass)
- Greenfield projects

❌ Not suitable for:
- Tasks requiring human judgment
- One-shot operations
- Unclear success criteria
- Production debugging

## Validated Case Studies

- 6 complete repos overnight (Y Combinator hackathon)
- $50k contract delivered for $297 API cost
- Programming language built over 3 months

## Related

- Original technique: https://ghuntley.com/ralph/
- Third-party: https://github.com/mikeyobrien/ralph-orchestrator
