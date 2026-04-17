# Stop Conditions

Ralph stops when *any* of these fire. Each is independent; whichever triggers first wins.

| Condition | Trigger | Log tag | Exit |
|---|---|---|---|
| `done_verified` | `DONE.md` exists AND `verify_cmd` passes (or none set) | `STOP DONE.md detected + verify passed` / `STOP DONE.md detected` | 0 |
| `no_progress` | `no_progress_n` consecutive iterations with unchanged `git rev-parse HEAD` | `STOP no_progress` | 0 |
| `max_wall` | Elapsed seconds ≥ `max_wall_min * 60` (or `max_wall_sec` override) | `STOP max_wall reached` | 0 |
| `max_iter` | `iter > max_iter` | `STOP max_iter reached` | 0 |
| `consec_err` | `consec_err_n` consecutive child exits with non-zero rc | `STOP consecutive_errors` | 2 |

## Tuning guide

- **Fast-converging tasks** (bug-hunt with one failing test): `max_iter=20, no_progress_n=2`.
- **Broad sweeps** (refactor-sweep across many files): `max_iter=100, no_progress_n=5, max_wall_min=240`.
- **Overnight runs**: set `max_wall_min` for ~8h but keep `consec_err_n=3` so a broken child loop doesn't burn tokens until morning.

## Tripwires not included (and why)

- **Token/cost cap**: CLI does not expose reliable per-call token counts. Rely on `max_iter` + `max_wall`.
- **File-count cap**: easily circumvented (child could rewrite same file). `no_progress` on git is the real signal.
- **Child output pattern match**: Anthropic's plugin uses exact string matching on completion promises. That's brittle (no OR/AND). Our `DONE.md` + `verify_cmd` is the equivalent with an actual executable check.
