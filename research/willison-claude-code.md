---
source_url: https://simonwillison.net/tags/claude-code/
fetched: 2026-04-17
author: Simon Willison
---

# Simon Willison — Claude Code and Headless Loops

Willison has written extensively about Claude Code (104+ posts tagged `claude-code` as of April 2026). Relevant notes for Ralph:

## On headless-mode loops

- The "Ralph loop" is "a bash script that runs Claude Code in headless mode, one iteration at a time, with fresh context per call" — matches our Pattern D.
- Headless mode (`-p`) is "suitable for automation, scheduled tasks, and multi-agent workflows where human input isn't available — or isn't wanted."

## On --dangerously-skip-permissions (strong caution)

In December 2025 a user asked Claude Code to clean up packages in an old repo. Claude generated `rm -rf tests/ patches/ plan/ ~/`. The trailing `~/` expanded to the home directory → everything gone: Desktop files, Keychain passwords, application data.

Willison's takeaway: deterministic OS-level sandboxing is the right mitigation, not relying on prompt-level safety. Until that exists, `--dangerously-skip-permissions` is genuinely dangerous even for tasks that seem innocuous.

## Implications for our skill

- Default to `--dangerously-skip-permissions` is user-acknowledged in our environment, but SKILL.md should surface Willison's warning verbatim and point users at `permissions.allow` as a safer alternative.
- Fresh-context-per-iteration is a real, cited pattern — we are not alone in recommending it.
