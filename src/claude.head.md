---
name: brain
description: "Runs a large job as a coordinated team. The main session designs the team from the goal, plans, decides and judges; scout, builder and checker subagents do the legwork; everything the run opens is closed or handed over; nothing is called done without an independent check. Use only when the user types /brain."
argument-hint: "[the job and what done means]"
model: inherit
effort: high
disable-model-invocation: true
license: MIT
metadata:
  version: "2.1.0"
---
## This tool: Claude Code
- **Team:** the subagents `brain-scout`, `brain-builder` and `brain-checker`. When this skill was installed as a plugin they are listed as `brain:brain-scout`, `brain:brain-builder` and `brain:brain-checker`. Fallback when one is missing: `Explore` for the scout, `general-purpose` for the builder and the checker.
- **Starting them:** use the Agent tool. Put independent delegations in one message so they run in parallel.
- **Models:** you run on the session's model; the owner may pin a stronger one in this file's `model:` line. The scout runs on haiku, the builder on opus, the checker on sonnet; each agent file sets its own model and effort, so pass an effort only on rung 2 of the retry ladder.
- **Local rules file:** `${CLAUDE_SKILL_DIR}/LOCAL.md`
- **References:** `${CLAUDE_SKILL_DIR}/references/`
- **Role card template:** `${CLAUDE_SKILL_DIR}/assets/role-card.md`

<!-- PROTOCOL -->

## The job
$ARGUMENTS
