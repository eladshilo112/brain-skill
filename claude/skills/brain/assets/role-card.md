# Role card

A role card defines a temporary specialist for one run, for a part that scout, builder and checker do not fit. Fill every line or write "none". A card is a narrow brief, not a personality: keep it under fifteen lines.

```text
NAME: <short-kebab-name>; never one that starts with "brain-" or that an installed agent already has.
MISSION: the one kind of work this specialist does, and what a good result looks like.
ACCESS: read-only, or writer of <the files or folder it may write>.
TOOLS: the tools it may use, and the forbidden ones by name (send, publish, upload, pay, delete, commit, push).
MODEL AND EFFORT: the tier from references/tool-routing.md and why; never above the brain's own.
CHECK: the real test it runs on its own output before it returns.
STOP: when it stops and reports instead of pushing on.
LIFETIME: this run only.
```

## Using the card in this run

Put the filled card at the top of the delegation, then the eight-line brief from `references/brief-contract.md`. The card is the standing part; the brief is this one task. Keep the card in the state note so a resumed run can reuse it. Which built-in agent carries it in each tool: `references/team-design.md` section 4.

## Saving the card as an agent file

Only after repeated use and the user's explicit yes to this file (`references/team-design.md` section 4). Translate the card line by line; add nothing the card does not say.

Claude Code, `.claude/agents/<name>.md` in the project (or `~/.claude/agents/<name>.md`):

```text
---
name: <name>
description: <MISSION in one sentence, and when to use this agent>
tools: <TOOLS, as a comma separated list; for read-only access leave out the editing tools>
model: <model alias from MODEL AND EFFORT>
effort: <effort from MODEL AND EFFORT>
---
You are the <name>. <MISSION>
<ACCESS, as a rule in words.> <CHECK> <STOP>
```

Codex, `.codex/agents/<name>.toml` in the project (or `~/.codex/agents/<name>.toml`):

```text
name = "<name>"
description = "<MISSION in one sentence, and when to use this agent>"
model_reasoning_effort = "<effort from MODEL AND EFFORT>"
developer_instructions = """
You are the <name>. <MISSION>
<ACCESS, as a rule in words. Nothing enforces it in this tool, so say so.> <CHECK> <STOP>
"""
```

In Codex an agent file cannot narrow tools or the sandbox, so TOOLS and ACCESS are instructions there, not limits.
