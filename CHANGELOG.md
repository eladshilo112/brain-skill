# Changelog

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
