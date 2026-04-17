# orchestrator/run.sh

Pure-bash implementation of the Ralph loop. Use this when you want Ralph to run without keeping a parent Claude Code session open.

## Usage

```bash
cd <your-repo>
echo "<goal text>" > PROMPT.md
<path-to>/run.sh
```

Or with a config file:

```bash
cat > ralph.config.json <<EOF
{ "max_iter": 30, "no_progress_n": 2, "verify_cmd": "npm test" }
EOF
<path-to>/run.sh --config ralph.config.json
```

## Env var overrides

See `run.sh --help`.

## When to prefer run.sh over the skill

- You want to close your Claude Code session and have Ralph keep going.
- You're running under `nohup` / `tmux` / `screen` for persistence.
- You want zero parent-side context accumulation (run.sh has no LLM in the parent at all).

## When to prefer the skill

- You want the parent to make judgment calls (is progress stalled for a real reason?).
- You want a short human summary in chat without tailing `ralph.log`.
