# Team design: shape, pattern, placement, specialists

Read this at step 4 of the protocol. The team follows from the goal: name the shape of the work, pick the pattern that fits it, place each part, and only then plan. Facts about each tool were checked against its official documentation when this version was written; both tools change quickly, so when a command below fails, read the tool's own help before you improvise.

## 1. Name the shape

| Shape | You can tell by | Usual pattern |
|---|---|---|
| Research | The output is knowledge: a comparison, a decision, a list of sources. Nothing is written but a report | Fan-out research |
| Build | The output is code or files that must work | Solo with a check when the steps depend on each other and fit one session; staged pipeline when they depend on each other but one stage is a wide read or too large to hold with the rest; parallel builders with a checker when the parts are independent |
| Review | The work already exists and the output is a verdict | Review panel |
| Recurring | The same job is wanted again, on a schedule or a trigger | Recurring process |
| Long-running | The work will not finish in this session, or the user wants to steer it apart | Separate long-running session |

A mixed job is a sequence of stages, each with its own shape: "find out which library to use, then migrate to it" is research, then build. Design the first stage now and the next one when its input exists.

## 2. Pick the pattern

Cost is counted in delegations against the budget of the frame. If no pattern fits, the job is probably solo.

| Pattern | Fits when | Does not fit when | Roles | Containers | Cost |
|---|---|---|---|---|---|
| Solo with a check | The steps depend on each other and fit one session | Two parts could proceed without each other | The brain, one checker | Inline, then one subagent | 1 |
| Fan-out research | The question splits into source lists that do not overlap | One search answers it, or every scout would read the same sources | 2 to 4 scouts; the brain synthesizes; a checker only when the synthesis ships as a document | Subagents, one wave | Scouts, plus 1 if checked |
| Staged pipeline | Each stage needs the output of the one before, and at least one stage is a wide read or too large for the brain to hold with the rest: locate, build, check | The stages are independent (use parallel builders), or the whole chain fits one session (the gate already said solo) | Scout, then builder, then checker, one at a time | Subagents in sequence | One per stage, usually 3 |
| Parallel builders with a checker | Two or more parts own different files and the seams between them can be written down first | The parts share files, or the interface is still undecided | Optional scout; one builder per part in one wave; the brain integrates; one checker | Subagents; a worktree and branch each when they write the same code | Builders plus 1, plus 1 if scouted |
| Review panel | Finished, high-stakes work that one reader would under-test, whatever its size | A low-stakes change (one checker is enough), unfinished work, or nobody will act on the findings | 2 or 3 checkers, each with one lens (for example correctness, security, the user's view); none sees another's verdict; the brain merges the findings | Read-only subagents, one wave | One per lens |
| Separate long-running session | The work outlives this run or ends in its own branch, and this run can finish without it | This run's done-checks need the result (use a subagent) | One owner session with a standalone brief; this brain only hands over | A separate session or thread; a branch of its own | 0 or 1 here; its own budget is written in its brief |
| Recurring process | The same bounded job is wanted repeatedly and nothing existing does it | A one-off, or a job an existing process could take on | One process with a fixed brief; the brain only sets it up | A scheduled process | Per-run budget times the number of runs |

The last two patterns need the user's yes (section 11) and a registry row before they start; `references/lifecycle.md` covers both.

## 3. Place each part: four questions

Answer all four for every part. Each yes places a piece of work; the fourth adds isolation on top.

| # | Question | If yes | Notes |
|---|---|---|---|
| 1 | Is the result needed in this run? | Subagent | Inline by the brain when it is a few tool calls; a script or background command when no judgement is needed |
| 2 | Does the work outlive this run? | Separate session or thread | Needs approval and a standalone brief; it reports back, it shares no state |
| 3 | Does it repeat on a schedule? | Scheduled process | Search for an existing one first; needs a per-run budget, a stop condition and approval |
| 4 | Do several writers touch the same code? | A worktree and branch per writer | On top of the answer above; see `references/orchestration.md` section 4 |

Question 1 wins a tie. A part that is needed now and also continues or repeats is two parts: the piece this run's done-checks need runs here as a subagent, and only the continuation goes to a separate session or a schedule. A part with no yes at all is not needed: drop it or ask.

Another environment (a remote machine or a cloud task) is never chosen by the brain alone: use it when the user named it, or when the part cannot run here and the user approved.

How each container is opened:

| Container | Claude Code | Codex |
|---|---|---|
| Subagent | The Agent tool. Independent delegations in one message run in parallel | A direct instruction to spawn the named agent. Open threads are capped by `agents.max_concurrent_threads_per_session` |
| Background command | A background shell command; read its output when it ends | A shell command; keep it short, or let the user run long ones |
| Worktree and branch | `isolation: worktree` in a saved agent file, or `git worktree add` by hand, naming the folder in the brief. A clean worktree made by isolation is removed automatically; one with changes stays and goes into the registry | The documentation describes no worktree command in the command line tool: `git worktree add` by hand. The desktop app creates and removes its own managed worktrees, outside the brain's control |
| Separate session | A background session started with `claude --bg "<brief>"`, listed with `claude agents`, or a new session the user opens with the brief. Not a subagent: it does not report into this run by itself | No documented way for a running session to open another interactive thread. Hand the user the standalone brief to start it, or, with approval, run one non-interactive `codex exec` as a background command and read its output |
| Another environment | A cloud session, started by the user or with `claude --cloud`; it works from a hosted repository and branch and returns a branch | A cloud task, started by the user from the app or the web; it works from a configured environment and returns a diff or a pull request |
| Scheduled process | See `references/lifecycle.md` section 5 | See `references/lifecycle.md` section 5 |

## 4. Specialists created at run time

Scout, builder and checker cover most parts. When a part needs a narrower expert (a migration planner, a licence reader, a performance profiler), write a role card from `assets/role-card.md` instead of stretching a fixed role. Rules:

- **A specialist is a card plus a brief.** The card says who it is for the whole run; the eight-line brief still says what this one delegation must do. A specialist counts against the budget like any delegation and gets a row in the ledger under its card name.
- **Least access.** A card is read-only unless it names the files it writes. It never gets more tools, a stronger model or a higher effort than the part needs, and never a permission the protocol withholds.
- **Temporary by default.** The card lives in the state note and stops being an agent when the run ends. Nothing is written to an agents folder. The final report lists each card the run used, by name, so that later runs can count.
- **Never a checker of its own work.** A specialist that wrote something is checked by a different context.

Using a temporary specialist:

| | Claude Code | Codex |
|---|---|---|
| How | Start the built-in `general-purpose` agent (a writer) or `Explore` (read-only) with the card as the first lines of the brief | Spawn the built-in `worker` (a writer), `explorer` (read-heavy) or `default` with the card as the first lines of the instruction |
| Model and effort | Pass the card's model with the delegation when the Agent tool offers the choice; otherwise it inherits the session's | Pass the model and reasoning effort with the spawn; otherwise it inherits the parent's |
| What enforces read-only | `Explore` cannot edit. For `general-purpose`, only the instruction | Only the instruction: children inherit the parent's sandbox and approvals, and no agent file can narrow them |
| Enforced tool limits without a saved file | Only when the user starts the session with agent definitions passed on the command line (`--agents`); the brain cannot add one mid-run | Not available |

Saving a specialist as an agent file. Offer it only on the third use: the project's task records, or the user, show the same card in two earlier runs. Where no records of earlier runs exist the brain cannot count, so it does not offer; the user may still ask. Do it only after the user's explicit yes to that file:

1. Choose a name that does not start with `brain-` and that no existing agent has. Never overwrite an agent file.
2. Prefer the project's folder over the user's home, so the agent travels with the project it serves and nothing outside the project changes.
3. Write the file in the tool's own form, as shown in `assets/role-card.md`: Claude Code reads `.claude/agents/<name>.md` in the project or `~/.claude/agents/<name>.md` for the user, and its documentation says a new file is picked up within seconds; Codex reads `.codex/agents/<name>.toml` in the project or `~/.codex/agents/<name>.toml` for the user, and its documentation does not say when. In either tool, if the agent is not listed, it appears in a new session.
4. Record the file in the registry as handed over to the user, and say in the final report where it is and how to remove it. This skill's installer never touches it.
