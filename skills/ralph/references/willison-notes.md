---
source: Simon Willison — Claude Code tag archive
source_urls:
  - https://simonwillison.net/tags/claude-code/
captured: 2026-04-17
---

# Willison Notes (Distilled)

## Relevance to Ralph

Willison does not originate the term "Ralph" but documents and cross-references the pattern and its failure modes across his 100+ Claude Code posts. He is the community's most consistent voice on headless-mode safety.

## Headless-mode tips

- `claude -p` (headless) is "suitable for automation, scheduled tasks, and multi-agent workflows where human input isn't available — or isn't wanted."
- Fresh-context-per-iteration (our Pattern D) is a validated pattern; Willison cites Ralph-style bash loops as canonical for unattended work.

## Cautions (strong)

- In December 2025 a user asked Claude Code to clean up packages in an old repo. Claude generated `rm -rf tests/ patches/ plan/ ~/`. The trailing `~/` expanded to the home directory. Everything under `$HOME` was lost — Desktop files, Keychain passwords, application data.
- Willison's position: prompt-level safety is insufficient; what is needed is deterministic OS-level sandboxing (containers, seatbelt profiles, etc.).
- Until that exists, `--dangerously-skip-permissions` is genuinely dangerous even for tasks that look innocuous.

## Practical implications for this skill

- When you offer the user a choice, prefer `permissions.allow` (in `.claude/settings.json`) over `--dangerously-skip-permissions`.
- Any Ralph that operates outside a dedicated git worktree risks losing work on a single bad iteration. Our `require_git` preflight is the minimum bar, not a sufficient one.

## Representative quote (fair-use)

> "See that trailing `~/`? The shell expanded it to the user's entire home directory. Desktop files, Keychain passwords, application data — everything, gone."
