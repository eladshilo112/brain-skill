# Instructions for coding agents

This file is for an AI coding agent (Codex, Claude Code or another) that was asked to install, update, verify or change this repository. People should read `README.md`.

## Installing for a user

The goal is a working `/brain` in Claude Code and `$brain` in Codex **on the machine where the user runs those tools**. Do every step yourself; the user should not have to type anything.

1. **Check where you are running.** If you are in a cloud task, a remote container, a CI job or any sandbox that is thrown away after the session, an install here does not reach the user's computer and usually does not survive into the next session. Signs: you were started from a web or mobile app against a repository checkout; the home folder is new and nearly empty; the user's own `~/.claude` or `~/.codex` folders are missing or hold nothing of theirs. In that case do **not** report the skill as installed. Say so in one sentence and offer the two routes under "Cloud and remote environments". If you cannot tell, say what you observed and ask the user one question.
2. **Get the repository** if you are not already inside it: `git clone --depth 1 https://github.com/eladshilo112/brain-skill.git`. Without Git, download and unpack `https://github.com/eladshilo112/brain-skill/archive/refs/heads/main.zip`.
3. **Read the installer before you run it** (`scripts/install.ps1` or `scripts/install.sh`). It copies 25 files into the user's home folders, backs up every file it replaces, deletes nothing, needs no elevated rights and makes no network calls.
4. **Install for both tools**, even if only one is present today; the other one only gets a few small files.
   - Windows: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install.ps1`
   - macOS, Linux or WSL: `bash scripts/install.sh`
   - If the user runs a tool inside WSL, install inside WSL as well, because each side has its own home folder.
   - Leave the brain model at its default unless the user named a model (`-BrainModel NAME` or `--brain-model NAME`).
   - The targets are `~/.claude` (Claude Code skills and agents), `~/.agents` (where Codex reads user skills) and `~/.codex` (Codex agents). Only for a non-standard setup, point the installer elsewhere with `-ClaudeHome`, `-AgentsHome`, `-CodexHome` or `--claude-home`, `--agents-home`, `--codex-home`.
5. **Verify.** Run the same installer again with `-DryRun` or `--dry-run`. It must report `0 new` and `0 replaced`; a first install of both tools shows `25 unchanged` (fewer when only one tool was chosen). Then confirm these exist: `~/.claude/skills/brain/SKILL.md`, `~/.claude/agents/brain-checker.md`, `~/.agents/skills/brain/SKILL.md`, `~/.codex/agents/brain-checker.toml`.
6. **Report in the user's language:** what was installed and where, the backup folder if one was made, that a new session is needed, how to invoke (`/brain <job>` in Claude Code, `$brain <job>` in Codex), and what you could not test, for example the other tool's invocation.

Never create, overwrite or delete a `LOCAL.md`. Never delete or edit the user's other skills, agents, settings or instruction files. Never install packages for this.

## Cloud and remote environments

- **The user wants it on their own computer:** they open Codex or Claude Code on that computer and repeat the request there, or they paste the one-line command from `README.md` into a terminal.
- **The user wants it in a cloud environment for every session:** propose adding these lines to that environment's setup script, which is the user's setting to change. Check that product's documentation for where user-level skills are read in cloud tasks before promising that it works.

```sh
git clone --depth 1 https://github.com/eladshilo112/brain-skill.git /tmp/brain-skill
bash /tmp/brain-skill/scripts/install.sh
```

## Updating

Pull the repository and run the installer again. Replaced files are backed up first; `LOCAL.md` is left alone.

## Changing this repository

Edit only the sources in `src/`, then run `python scripts/build.py`. Before any commit run `python scripts/build.py --check` and `python scripts/validate.py`; both must pass. No `LOCAL.md`, no personal data and no link to anything outside this repository.
