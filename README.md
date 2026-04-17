# offline-ralph-skill

A Claude Code skill that implements the Ralph Wiggum unattended-iteration pattern, built to be installed and run on an **air-gapped corporate workstation** where the general internet is unreachable.

## Why I built this

I work in an environment with these constraints:
- Internal npm mirror only; public registries are blocked.
- No outbound internet, so runtime `WebFetch`, `WebSearch`, and `context7` are unusable.
- Only Sonnet 4.6 is available (Opus is not provisioned).
- Bash is available; PowerShell is blocked.

I wanted to use the Ralph Wiggum loop — Geoffrey Huntley's technique of repeatedly feeding a stable `PROMPT.md` to fresh Claude sessions until a goal converges — but the existing options didn't fit:

**Anthropic's official `ralph-wiggum` plugin.** Excellent work, but it's installed through the plugin marketplace (needs network) and uses a different mechanism: a Stop hook that re-injects the prompt inside a **single** session. The accumulated context is sometimes helpful and sometimes hurts — for mechanical sweeps (refactors, test backfills) it adds noise.

**Huntley's original bash one-liner.** Closer to what I wanted (fresh context per iteration) but has no stop conditions beyond `Ctrl+C`, no safety rails, and no templates. Running it overnight against a corporate codebase unsupervised felt irresponsible.

So this repo is my answer:

- **Pattern D — orchestrated fresh context.** The parent Claude session spawns `claude -p` child sessions via `Bash`, each reading the same `PROMPT.md` in an empty context. Same fresh-context discipline as Huntley's original, but the parent makes judgment calls about when to stop and summarizes progress in chat.
- **Balanced guardrails.** `max_iter`, `max_wall`, `DONE.md` + executable `verify_cmd`, `no_progress` on git HEAD, `consec_err`. Every one of them is unit-tested with a mock `claude` binary.
- **Five battle-tested templates.** `bug-hunt`, `refactor-sweep`, `spec-to-impl`, `test-backfill`, `doc-sweep` — each encodes Huntley's "one discrete task per iteration" rule with language-neutral instructions.
- **Baked-in references.** Huntley, Willison, Anthropic headless docs, HumanLayer history — distilled at build time into `skills/ralph/references/` so the skill runs with zero network access.
- **Single offline artifact.** `make build` produces one zip + sha256. Drop it on a USB stick, carry it in, run `install.sh`. No pip/npm/plugin-marketplace round-trips.

The tradeoff is explicit: this skill is closer to Huntley's bash-loop philosophy than to Anthropic's single-session plugin. If your work benefits from accumulated context inside a session, the official plugin is probably the better fit.

## Usage

    make test             # run bash unit + integration tests
    make install-local    # copy skills/ and commands/ to ~/.claude/
    make build            # build dist/ralph-skill-pkg-<date>.zip + .sha256
    make clean            # remove dist/ and tmp/

After install (locally or on the target PC), invoke:

    /ralph bug-hunt "fix the failing test in src/login.test.js"
    /ralph refactor-sweep "convert all CommonJS require() to ES imports in src/"
    /ralph spec-to-impl "implement the sections of docs/spec.md in order"

Run `--help` on the orchestrator script for full config:

    skills/ralph/orchestrator/run.sh --help

## Design docs

- Spec: [`docs/superpowers/specs/2026-04-17-ralph-skill-design.md`](docs/superpowers/specs/2026-04-17-ralph-skill-design.md)
- Implementation plan: [`docs/superpowers/plans/2026-04-17-ralph-skill.md`](docs/superpowers/plans/2026-04-17-ralph-skill.md)
- Release notes: [`docs/release-2026-04-17.md`](docs/release-2026-04-17.md)

## Credits and prior art

- Geoffrey Huntley — [Ralph Wiggum as a software engineer](https://ghuntley.com/ralph/), the technique this skill implements.
- Anthropic — [official `ralph-wiggum` plugin](https://github.com/anthropics/claude-code/tree/main/plugins/ralph-wiggum), a different take on the same pattern.
- Simon Willison — cautionary writing on headless-mode safety and the December 2025 `rm -rf ~/` incident.
- HumanLayer — [A Brief History of Ralph](https://www.humanlayer.dev/blog/brief-history-of-ralph), for the community-wide picture.

## License

MIT. See [`LICENSE`](LICENSE).
