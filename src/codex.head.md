---
name: brain
description: "Runs a large job as a coordinated team. The main agent designs the team from the goal, plans, decides and judges; scout, builder and checker subagents do the legwork; everything the run opens is closed or handed over; nothing is called done without an independent check. Use only when the user explicitly invokes $brain."
license: MIT
compatibility: Codex CLI or IDE extension with subagents enabled.
metadata:
  version: "2.1.0"
---
## This tool: Codex
- **Invocation:** run only when the user explicitly selects this skill. The text after the invocation is the job and its definition of done. If it is missing, ask for it.
- **Team:** the custom agents `brain-scout`, `brain-builder` and `brain-checker` (from `~/.codex/agents` or the project's `.codex/agents`). Fallback when one is missing: the built-in `explorer` for the scout, `worker` for the builder, and a fresh `default` agent with a read-only brief for the checker.
- **Starting them:** Codex spawns a subagent only on a direct instruction. When the plan delegates a part, spawn that agent explicitly, wait for it, and read its report. Spawn each agent fresh, without the parent's history, so a checker never sees your verdict. Close each thread once you have read its report; open threads hold slots. Respect the session's thread limit even when the budget would allow more.
- **Read-only is by instruction, not by sandbox:** an agent file cannot narrow permissions; children inherit the parent's. When a review must be enforced read-only, the user runs the parent session in a read-only sandbox.
- **Models:** agents inherit the session model. Each agent file sets its own reasoning effort, and a role file's effort wins over a value passed at spawn, so rung 2 of the retry ladder means the built-in `worker` at higher effort or a stronger session model. This skill does not authorize another provider's CLI or any paid service.
- **Local rules file:** `LOCAL.md` in this skill's folder.
- **References:** the `references/` folder next to this file.
- **Role card template:** `assets/role-card.md` next to this file.

<!-- PROTOCOL -->
