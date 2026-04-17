# Ralph D-Mode Loop Protocol

The parent Claude session executes this algorithm. The semantics match
`orchestrator/run.sh` exactly — that script is the canonical implementation
and is what the test suite verifies.

## State

- `iter` (int, starts 0)
- `start_epoch` (int, set once at start)
- `last_head` (string, last seen `git rev-parse HEAD`)
- `no_progress` (int, starts 0)
- `consec_err` (int, starts 0)

## Config (loaded from `ralph.config.json` or env)

| Key | Default |
|---|---|
| `max_iter` | 50 |
| `max_wall_min` | 120 |
| `no_progress_n` | 3 |
| `consec_err_n` | 3 |
| `log_file` | `ralph.log` |
| `done_file` | `DONE.md` |
| `child_cmd` | `claude -p --dangerously-skip-permissions` |
| `verify_cmd` | (empty) |
| `prompt_file` | `PROMPT.md` |

Override any key via `ralph.config.json` at repo root (flat JSON), or via `RALPH_<KEY>` env vars.

## Preflight (fail fast)

1. `git rev-parse --is-inside-work-tree` — must succeed.
2. `prompt_file` must exist.

## Iteration

```
iter += 1
if now - start_epoch >= max_wall_min*60: STOP (reason=max_wall)
if iter > max_iter: STOP (reason=max_iter)

run: child_cmd -- "$(cat prompt_file)"; capture rc; tee log_file

if rc != 0:
    consec_err += 1
    if consec_err >= consec_err_n: STOP (reason=consec_err)
else:
    consec_err = 0

if exists(done_file):
    if verify_cmd is set:
        run verify_cmd; if rc==0: STOP (reason=done_verified)
                        else: delete done_file; continue
    else: STOP (reason=done)

cur_head = git rev-parse HEAD
if cur_head == last_head:
    no_progress += 1
    if no_progress >= no_progress_n: STOP (reason=no_progress)
else:
    no_progress = 0
    last_head = cur_head

repeat
```

## Parent's responsibilities each iteration

1. Append a delimiter + child output to `log_file` (not to chat context).
2. Keep a short human-readable status line in chat: `"iter N/max | no_progress X/N_max | elapsed Ym"`.
3. On STOP, emit a one-paragraph summary: iterations used, stop reason, final `git log --oneline -n 5`, path to `log_file`.

## Non-negotiable safety rules

- Never run outside a git repo.
- Never modify `prompt_file` unless the template declares `allow_prompt_annotation: true`.
- Never edit config at runtime.
- If any two stop conditions fire simultaneously, prefer the safer (done_verified > done > consec_err > no_progress > max_wall > max_iter).

## Relationship to the Anthropic ralph-wiggum plugin

Anthropic ships an official plugin using a **Stop hook** inside a single session (the session's exit is blocked and the prompt re-fed). This skill uses subprocess spawning for fresh contexts per iteration — closer to Huntley's original bash loop. Both are valid; see `huntley-ralph-pattern.md` for when each makes sense.
