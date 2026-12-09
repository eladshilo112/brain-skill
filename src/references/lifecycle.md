# Lifecycle: registry, close-out, resume, recurring processes

Read this when the run opens anything that can outlive a single reply: an agent, a session or thread, a branch, a worktree, a background command, a scheduled process, a saved agent file. The rule is simple: whoever opens it writes it down, and the run does not end until every row is closed or has a named new owner.

## 1. The registry

Keep one table in the state note, next to the run ledger, and add a row at the moment something is opened, not afterwards. Once the registry holds a row, the state note must be a file, because a conversation does not survive into the session that resumes: use the place where the project keeps task records, and if there is none, `.brain/run-<date>.md` in the project root. Tell the user where it is, and do not commit it unless asked.

| # | Kind | Name or id | Opened for | Owner | Status | How to close |
|---|---|---|---|---|---|---|

- **Kind:** agent, session, cloud task, branch, worktree, background command, scheduled process, agent file.
- **Name or id:** what a later command needs: the agent or thread id, the session name, the branch, the worktree path, the schedule's id.
- **Owner:** the brain, a named session, or the user. Exactly one.
- **Status:** open, closed, or handed over. Nothing else.
- **How to close:** the exact command or step, written when the row is opened, while you still know it.

A subagent that ran inside one delegation needs no second row: its ledger row is its record. It is closed once its report has been read and, in Codex, its thread has been closed. A subagent still running in the background is open.

## 2. Close out, on every run

After the final check and before the final report, walk the registry and the ledger top to bottom. For each open row do one of two things:

- **Close it** with the step written in the row, then confirm it is gone (list again; do not trust the command's silence).
- **Hand it over** to a named owner, the user or a session, with what that owner needs to continue or to stop it: the brief, the branch, the id, the close step. A handover the owner was not told about is not a handover.

Limits that hold during close-out:
- Close only what this run opened. Something that was there before is not yours.
- Never delete a branch or worktree that holds unmerged or uncommitted work: hand it over.
- A scheduled process is never left running without an owner and a stop condition the user has seen.
- If a close step fails, the row stays open and the final report gives the exact error and the exact step for the user.

The final report lists what was closed and what was handed over to whom. "Nothing was opened" is a valid line; silence is not.

## 3. How each kind is closed

| Kind | Claude Code | Codex |
|---|---|---|
| Subagent | Closed when it returns. One running in the background: check `/tasks`, wait for it or stop it | Ask to close each completed thread; `/subagents` shows what is still open. Open threads hold slots |
| Background command | Stop it, or read its final output and let it end | End the command |
| Worktree | `git worktree remove <path>` once its branch is merged or handed over; `git worktree list` to confirm | The same `git` commands. A worktree the desktop app manages is removed by the app, not by the brain |
| Branch | Delete only when merged; otherwise hand over | The same |
| Separate session | `claude agents` lists background sessions; `claude stop <id>` stops one. A session the user opened is the user's to close | Hand over: a thread the user started is closed by the user. A non-interactive run ends by itself; record its session id so it can be resumed |
| Cloud task or session | Hand over with its id and its branch; the user archives it | The same |
| Scheduled process | Section 5 | Section 5 |
| Agent file | Stays, as handed over to the user; say where it is and how to remove it | The same |

## 4. Resume from the registry

A resumed run trusts the registry less than reality. Before starting anything new:

1. Find the state note: in the project's task records, or else the newest `.brain/run-*.md` in the project root. Read it, the ledger and the registry, and compare the goal with the user's latest request. If there is no note, say so and rebuild the registry from what you can see before going on.
2. For every row that says open, look at the real thing: list worktrees and branches, list running agents, sessions and schedules. Correct the row to what you see.
3. A part whose agent may still be running is not restarted; wait for it, read its partial output, or stop it first.
4. Anything real that the registry does not list (a stray worktree, an unknown schedule) is a finding to show the user, not something to clean up.

In Claude Code a subagent that already returned can be continued by its id with a follow-up message, which is cheaper than briefing a new one. In Codex a saved session is continued with `codex resume`, or `codex exec resume` for a non-interactive run.

## 5. Recurring processes

A scheduled process spends without anyone watching, so it has the strictest entry rule in this skill.

**Search before you create.** Look for a process that already does this job or one it could be added to, and say where you looked:
- the tool's own schedules (table below);
- the project's automation: its CI workflows and any scheduler configuration kept in the repository;
- the operating system's scheduler, read-only;
- any list of processes the local rules name.

Extend or reuse what exists. Two processes doing one job is a defect, and one found during the search is a finding to show the user.

**A new one needs all of these, written into its registry row and shown to the user before the yes:**
- a fixed, standalone brief: each run starts with no memory of this conversation;
- a per-run budget: a ceiling on delegations and on running time, and what the run does when it hits it (stop and report);
- a stop condition: an end date, a number of runs, or a state of the world after which it removes or pauses itself or asks to be removed;
- where each run leaves its record, and what a run with nothing to do does (exits without output);
- the owner, and the exact step that pauses and deletes it;
- the user's explicit approval for this process, this schedule and this budget.

Watch the first run before calling the setup done, or say that it has not run yet.

| | Claude Code | Codex |
|---|---|---|
| Inside the open session | `/loop` and the session's scheduling tools: they run only while the session is open and idle, and recurring ones expire by themselves. List and cancel by asking, or with the list and delete tools | None |
| On this computer | Scheduled tasks of the desktop app: they run only while the app is open and the computer is awake. Listed, paused and deleted in the app | Scheduled tasks of the desktop app (some versions call them automations), with the same condition. The command line tool has no scheduler: the brain writes the brief and the settings, and the user creates the task in the app |
| In the cloud | Cloud scheduled tasks, managed with `/schedule` or on the web: each run starts from a fresh clone of the repository and returns a branch | Scheduled tasks that run in the cloud are created by the user in the app or on the web; no command line route is documented, so the brain hands over the brief and the settings |
| Outside the tool | The operating system's scheduler or the project's CI running the tool non-interactively. This is a change outside the session: it needs approval like any other, and a registry row | The same |

The names of these features change between versions; check the tool's own help or documentation before naming a command to the user. Where the tool cannot create the schedule for you, say so and hand the user the finished brief and settings; do not build a substitute scheduler.
