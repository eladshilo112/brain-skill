# Changelog

## 2.2.0

The ledger now accumulates across runs, so routing decisions can come from numbers instead of impressions. No new infrastructure: four columns, one summary line, one learning rule.

### Added
- **Ledger columns.** Model/effort, Tokens/cost, Minutes and Verdict join the run ledger. Tokens/cost is only a number the tool itself reports, otherwise `unknown`, never an estimate. Verdict is `verified`, `false-done`, `failed` or `blocked`; `false-done` means the agent reported it had finished and the independent check found the work does not meet the done-checks.
- **Run summary line.** Every run closes in the state note with one line: delegations used/budget, verified, false-done, checker findings and how many were fixed, tokens/cost if known, minutes.
- **Learning rule.** After 5 team runs, summarize cost and minutes by role and model, the false-done rate and recurring checker findings. Change routing only on a repeated pattern, proposed to the user. If the ledgers answer none of those questions after 5 runs, remove the extra columns.

## 2.1.0

The brain now designs the team from the goal and manages everything it opens until it is closed. The generated skill grows by a dozen lines; the detail lives in two new references and one template.

### Added
- **Team design step.** After the frame, the brain names the shape of the work (research, build, review, recurring, long-running) and picks a named pattern: solo with a check, fan-out research, staged pipeline, parallel builders with a checker, review panel, separate long-running session, recurring process. Each pattern states when it fits, when it does not, its roles, its containers and its cost. New reference: `references/team-design.md`.
- **Placement by four questions.** Where each part runs (subagent, separate session, scheduled process, worktree and branch, another environment) is decided by: is the result needed in this run, does the work outlive the run, does it repeat on a schedule, do several writers touch the same code. A table says how each container is opened in Claude Code and in Codex, and where a tool cannot do it.
- **Specialists created at run time.** Besides the three fixed roles, the brain may write a role card from `assets/role-card.md`. A specialist is temporary by default and becomes a saved agent file only after repeated use and the user's explicit yes.
- **Registry and close-out.** Every session, branch, worktree, background command, scheduled process and agent file the run opens is recorded with owner, status and how to close it. A mandatory closing step closes or hands over each one, and a resumed run checks the registry against reality first. New reference: `references/lifecycle.md`.
- **Recurring processes.** Search for an existing process before creating one; a new one needs a standalone brief, a per-run budget, a stop condition and the user's approval.
- **Acceptance.** One acceptance job per pattern, one for run-time specialists, and a short way to read a run from its ledger.
- **Validator.** Checks that the version is the same everywhere and that the file counts stated in the documents match what the installers copy.

### Changed
- **Approvals** now name three more steps: starting a separate session, a task in another environment or a scheduled process, and saving an agent file.
- **Section numbers** of the protocol moved by one from section 4 on, because of the new step.
- The installers copy 25 files for both tools (19 before).

## 2.0.1

- **Agent install.** `AGENTS.md` tells a coding agent how to install, verify and report, and what to do when it is running in a cloud or remote sandbox where an install would not reach the user's computer. `CLAUDE.md` points to it.
- **One-line install.** The README files give a prompt to paste to an agent and a single command for each platform, with the real repository address.
- **Install check.** Running the installer again with a dry run is documented as the check: 19 files unchanged for both tools.

## 2.0.0

Version 2 rewrites the protocol from evidence: a count over seven real runs of version 1 (73 delegations). Each change below answers a failure seen there.

### Added
- **Gate.** Before planning, the brain decides in one line whether the job needs a team or should be done solo. One version 1 run delegated nothing, so the team overhead bought nothing.
- **Budget.** The five-line frame now includes a ceiling on delegations (default 8 in total, 3 at once), counted during the run. One version 1 run made 37 delegations.
- **Independent check before done.** A job is not done until a checker in a fresh context has tested it, or the report says "not independently checked" and why. One of six version 1 team runs never called a checker.
- **Scout role.** A read-only role for finding and comparing. In version 1, 17 delegations went to generic or search agents for read-only work.
- **Per-role effort.** Each agent file sets its own model and effort instead of inheriting the session's top effort, which consumed almost all tokens.
- **Retry ladder.** Fix the brief first, then raise effort or model once, then the brain does the part itself. Version 1 reran an unchanged brief at higher effort without asking why it failed.
- **Orchestration reference.** Waves, interface contracts before a wave, one worktree per parallel writer, the brain integrates, stalled agents, trust boundaries.
- **Run ledger.** One table per team run, so a run can be resumed and audited.
- **LOCAL.md.** Personal standing rules move to a private file that is never published and never overwritten by the installer.
- **Validator and CI.** `scripts/validate.py` and a GitHub Actions workflow check drift, metadata, references, agents, manifests, personal data and external links.

### Changed
- **One protocol source.** Both the Claude Code and the Codex `SKILL.md` are generated from `src/` by `scripts/build.py`; CI fails on drift. In version 1 the Codex form pointed at the Claude file by path and broke on another machine.
- **Installers** back up every file they replace, never delete anything and never write `LOCAL.md`.

### Removed
- **Bulk worker role.** It was called 0 times in 73 delegations. Repetitive checks go to a script or the scout.
