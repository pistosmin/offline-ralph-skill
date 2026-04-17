---
source_url: https://code.claude.com/docs/en/headless
fetched: 2026-04-17
author: Anthropic
---

# Claude Code Headless Mode (`claude -p`)

## Core CLI

```bash
claude -p "Find and fix the bug in auth.py" --allowedTools "Read,Edit,Bash"
```

The CLI was previously called "headless mode." The `-p` (or `--print`) flag runs non-interactively. All CLI options work with `-p`.

## --bare mode — important for scripted calls

`--bare` skips auto-discovery of hooks, skills, plugins, MCP servers, auto memory, and CLAUDE.md. Reduces startup time and produces deterministic behavior across machines.

```bash
claude --bare -p "Summarize this file" --allowedTools "Read"
```

In bare mode:
- Access to Bash, file read, and file edit tools by default
- OAuth and keychain reads skipped
- Authentication must come from `ANTHROPIC_API_KEY` or `apiKeyHelper` in `--settings`

**Anthropic explicitly recommends `--bare` for scripted/SDK calls, and it will become the default for `-p` in a future release.**

Pass context explicitly:

| To load                 | Flag                                                    |
|-------------------------|---------------------------------------------------------|
| System prompt additions | `--append-system-prompt`, `--append-system-prompt-file` |
| Settings                | `--settings <file-or-json>`                             |
| MCP servers             | `--mcp-config <file-or-json>`                           |
| Custom agents           | `--agents <json>`                                       |
| A plugin directory      | `--plugin-dir <path>`                                   |

## Output formats

- `text` (default): plain text
- `json`: structured JSON with result, session_id, metadata
- `stream-json`: newline-delimited JSON for streaming

```bash
claude -p "Summarize this project" --output-format json | jq -r '.result'
```

## Permission modes

- `--allowedTools "Bash,Read,Edit"` — whitelist specific tools
- `--permission-mode dontAsk` — only allow tools in `permissions.allow` (locked-down CI)
- `--permission-mode acceptEdits` — auto-approve file writes + common FS commands (mkdir, touch, mv, cp)
- `--dangerously-skip-permissions` — bypass all permission prompts (documented elsewhere; use with caution)

## Session continuation

```bash
claude -p "Review this codebase for performance issues"
claude -p "Now focus on the database queries" --continue
```

Or capture session_id:
```bash
session_id=$(claude -p "Start a review" --output-format json | jq -r '.session_id')
claude -p "Continue that review" --resume "$session_id"
```

## Implications for Ralph

- For our fresh-context-each-iteration Pattern D, do **not** use `--continue`/`--resume` — each iteration must be independent.
- `--bare` is a good default for reproducibility but disables skills/plugins on the child side. Consider making it opt-in (not default) so Ralph's children can still use project-local skills if the user wants.
- For corporate PC: `ANTHROPIC_API_KEY` or internal-proxy settings via `--settings`.
