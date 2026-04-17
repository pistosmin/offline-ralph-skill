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
