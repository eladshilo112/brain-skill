# Tool and model routing

Read this when a plan needs more than the five-step order in the protocol.

## Order of routes
Stop at the first one that fits. Name the route for each part in the plan, and report what was actually used at the end.

| Route | Use it when | How |
|---|---|---|
| Existing skill | The session's skill list has a skill that owns this kind of work | Load it and follow it. Give its name to a delegated agent under SOURCES. |
| Connector or MCP server | The service is already connected in this session | Use the connected tool. Do not start a sign-in, enter credentials or add a server; hand that to the user. |
| Existing repository or script | The project already has code, a script or a prior output for this | Search before reading. If the project keeps a code graph or an index, query it first. Extend, do not duplicate. |
| Research | A fact could change a decision | Primary sources, at least two for anything that matters, with URL and date. Delegate wide sweeps to a scout. |
| Build new | Nothing above fits | Say so in the plan, and keep it small. |

## Model by step
Choose by the kind of thinking the step needs. Route by tier, not by version name, so the table survives new releases.

| Step | Tier | Claude Code | Codex |
|---|---|---|---|
| Plan, architecture, root cause, final judgement | Strongest available | the session model (fable, else opus) | the session model at high effort |
| Search, read, compare, collect | Cheapest fast | `brain-scout` (haiku) or `Explore` | `brain-scout` or `explorer`, low effort |
| Implement from a clear brief | Strong | `brain-builder` (opus) | `brain-builder` or `worker`, medium effort |
| Independent check | Different context, mid tier at high effort | `brain-checker` (sonnet) | `brain-checker`, medium to high effort |
| Arithmetic, counts, comparisons, validation | No model | a script | a script |

Rules that follow from real cost data:
- A subagent that inherits the session's top effort is the most common way a run becomes expensive. Every role file sets its own effort; do not override it except on rung 2 of the retry ladder.
- Do not downgrade the model for precision work (pricing, financial tables, legal text) to save cost.
- A review by a different model family finds different mistakes. When a second tool is installed and the user has allowed it, a read-only review of the finished work by the other tool is worth one delegation on high-stakes jobs.

## Learn from the ledgers
After 5 team runs, summarize from the run ledgers: cost and minutes by role and model, the false-done rate, and recurring checker findings. Change routing only when the data shows a repeated pattern, and propose the change to the user; never change standing rules on your own. If after 5 runs the ledgers answer none of those questions, remove the extra columns and return to the previous version.

## Other providers
- **Gemini:** no adapter is shipped, because none has been verified. If a Gemini CLI is present, its natural use is a scout over context too large for the session. It is another provider: section 11 of the protocol applies, so ask first.
- **Any other CLI or paid API:** same rule. The skill never authorizes one on its own.

## Subagent limits
- Claude Code: subagents may nest; keep the team one level deep so the brain sees every report.
- Codex: MCP servers are configured in the parent session, not in agent files; the session's thread limit caps parallel agents.
