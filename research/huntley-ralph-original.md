---
source_url: https://ghuntley.com/ralph/
fetched: 2026-04-17
author: Geoffrey Huntley
---

# Ralph Wiggum: The AI Agentic Loop Technique (ghuntley.com/ralph/)

## Core Concept

Ralph is a deterministic agentic loop pattern for leveraging LLMs to autonomously build software. Named after the Simpsons character, it represents a technique where an AI iteratively develops code with minimal human intervention through carefully structured prompts and feedback loops.

## The Basic Pattern

```bash
while :; do cat PROMPT.md | claude-code ; done
```

This simple bash loop encapsulates the entire approach: continuously feed specifications and context to an LLM, capture output, and repeat.

## Key Principles

**Single Task Per Loop**
- Execute exactly one discrete task per iteration
- Allows better context window management (~170k practical limit)
- Forces prioritization of what's "most important"

**Deterministic Stack Allocation**
- Allocate the same structural elements every loop: specifications (@specs/*), plan (@fix_plan.md), and agent knowledge (@AGENT.md)
- Enables consistent reasoning across iterations despite non-deterministic model behavior

**Monolithic, Not Microservices**
- Single repository, single process, vertical scaling
- Avoids complexity of inter-agent coordination with non-deterministic actors
- Ralph works "hands-off" with full autonomy

**Backpressure Through Validation**
- Testing, compilation, static analysis act as rejection mechanisms
- Speed of the feedback loop matters more than perfect correctness
- Language choice affects iteration velocity (Rust = slow compilation but high correctness)

## Critical Warnings

**Don't Assume Code Doesn't Exist**
Ralph frequently concludes via ripgrep that functionality is unimplemented when it actually exists. Explicit instruction required: *"search codebase (don't assume not implemented) using subagents."*

**Avoid Placeholder Implementations**
Models chase compilation rewards, generating minimal stubs instead of full implementations. Requires aggressive prompt tuning: *"DO NOT IMPLEMENT PLACEHOLDER IMPLEMENTATIONS. WE WANT FULL IMPLEMENTATIONS."*

**Breaking Codebases Happen**
Expect overnight compilation failures. Recovery options: hard reset or craft rescue prompts. This tests operational discipline.

**Not for Brownfield Projects**
Huntley explicitly states: *"There's no way in heck would I use Ralph in an existing code base."* Technique optimized for greenfield bootstrapping (90% completion target).

## Representative Quotes

> "Ralph is a technique. In its purest form, Ralph is a Bash loop."

> "Deterministically allocate the stack the same way every loop."

## The Evolution Loop

1. Planning Phase: Generate @fix_plan.md via comprehensive codebase audit using subagents (up to 500 parallel)
2. Building Phase: Implement single high-priority item with full test coverage
3. Documentation: Capture *why* tests matter—future loops lack context history
4. Git Discipline: Commit, push, tag (0.0.1 increment) only when tests pass
5. Tuning: When Ralph fails, update prompts (the "signs"), not the tooling

## Context Window Extension

Rather than loading everything into primary context, spawn subagents for expensive operations (test summarization, code search, documentation). Orchestrator remains thin; parallelism handles scale.
