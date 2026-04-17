# Running Ralph Under Sonnet 4.6

The parent (orchestrator) runs at whatever model the user's Claude Code session
is configured to. When that is Sonnet 4.6, expect these differences from Opus:

- **Shorter working-memory for implicit state.** Keep iteration bookkeeping in
  files (`ralph.log`, `PROMPT.md`, `DONE.md`), not in chat. The loop-protocol
  already enforces this — don't deviate.
- **More conservative stop decisions.** If in doubt whether to stop, stop.
  `ralph.log` preserves everything; user can resume trivially.
- **Child sessions are also Sonnet 4.6.** Do not expect child to do
  multi-file synthesis that Opus handles casually. Templates should be
  narrow and concrete.
- **Retries don't help unless PROMPT.md changes.** If `consec_err` is rising,
  stop rather than hoping the next child will behave differently — it won't
  have any new information unless the user intervenes.

## Template-authoring implications

- Each template's `goal` placeholder should be filled with a single, concrete
  target (one file, one spec section, one failing test).
- Templates should explicitly instruct the child to write `DONE.md` *only*
  when a stated, checkable condition holds (e.g., `pytest tests/foo.py::bar -v`
  passes), and should ship a matching `verify_cmd` in the config.

## Huntley's "don't assume absence" rule is doubly important on Sonnet

On Opus, "search the codebase before claiming feature X doesn't exist" is
reliable with a light nudge. On Sonnet 4.6, be explicit in the template:
"Run `git grep` or `rg` for related identifiers BEFORE concluding something
needs to be created from scratch." Child sessions have no memory of prior
iterations — they will re-learn this each time.

## About `--bare` on the child command

Anthropic recommends `--bare` for scripted calls (faster, deterministic, no
skill/plugin loading). Our default child_cmd does NOT include `--bare` because:

1. Ralph's child may benefit from project-local skills the user has configured.
2. `--bare` disables hooks that might be part of the user's safety setup.

If you want bare-mode children (closer to Anthropic's own scripted-call
recommendation), set:

```
"child_cmd": "claude --bare -p --allowedTools 'Bash,Read,Edit'"
```

in `ralph.config.json`.
