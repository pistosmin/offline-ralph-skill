---
source: Geoffrey Huntley, "Ralph Wiggum as a software engineer"
source_urls:
  - https://ghuntley.com/ralph/
  - https://www.humanlayer.dev/blog/brief-history-of-ralph
captured: 2026-04-17
---

# Huntley's Ralph Pattern (Distilled)

## The core idea

Ralph is a deterministic agentic loop: a bash `while :` that pipes a stable `PROMPT.md` into an LLM agent repeatedly. The value is not in the shell syntax but in the invariants it enforces — fresh context each iteration, one small task per iteration, and backpressure (tests/lint/compile) used as the rejection signal.

## Key invariants Huntley emphasizes

- **One discrete task per iteration.** Forces prioritization; keeps working context small (< ~170k tokens practical).
- **Deterministic stack allocation.** The same structural inputs (`@specs/*`, `@fix_plan.md`, `@AGENT.md`) are attached every iteration. Non-deterministic model behavior is absorbed by deterministic inputs.
- **Monolithic execution, not microservices.** Single repo, single orchestrator process. Multi-agent coordination amplifies non-determinism.
- **Backpressure via validation.** Tests, compilation, static analysis are the only trustworthy reject signals. Speed of the feedback loop matters more than perfection.
- **Tune prompts, not tooling.** When the loop misbehaves, rewrite the "signs" (PROMPT.md), don't rewrite the runner.

## What Huntley warns against

- **"Functionality doesn't exist" false-negatives.** Models ripgrep once and give up. Require explicit instruction to search thoroughly (with subagents) before claiming absence.
- **Placeholder implementations.** Models chase compile/lint-green over correctness. Must prompt aggressively against stubs: *"DO NOT IMPLEMENT PLACEHOLDER IMPLEMENTATIONS."*
- **Overnight breakage.** Expect the loop to sometimes wreck the working tree. Have a reset-or-rescue strategy.
- **Brownfield projects.** Huntley himself says he would not use Ralph in an existing codebase; it's optimized for greenfield bootstrapping to ~90%.

## Representative quotes (fair-use)

> "Ralph is a technique. In its purest form, Ralph is a Bash loop."

> "Deterministically allocate the stack the same way every loop."

## How this skill relates

This skill implements Pattern D (Claude-orchestrated child spawns), which preserves Huntley's "fresh context each iteration" invariant while adding judgment at the parent (stop-decision quality, progress summarization). Our templates each encode his "one discrete task per iteration" principle.
