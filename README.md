# brain

**brain** is an orchestration skill that runs a large job as a planned team: the main session plans, decides and judges, while scout, builder and checker subagents do the legwork. It ships in two native forms, one for Claude Code and one for Codex, both generated from a single protocol source, and nothing is called done without an independent check.

Version 2.0.1. Licence: MIT. Hebrew version: [README.he.md](README.he.md).

## How a run goes

1. **Gate.** The brain first decides, in one line, whether the job needs a team or should be done solo. A team pays off only when parts can truly run in parallel.
2. **Frame.** Five lines before the first delegation: goal, what done means, out of scope, what needs approval, and a budget (default 8 delegations in total, 3 at once).
3. **Find before build.** For each part, the first route that fits: an existing skill, a connected connector or MCP server, an existing repository or script, research from primary sources, and only last, something new.
4. **Plan in waves.** Parts, owner role, order and the files each part may write. Independent parts form a wave that starts together and is judged together.
5. **Three roles.** Scout (read-only, on the cheapest fast model or the lowest effort the tool offers), builder (strong model, one brief, named files only), checker (fresh context, read-only, never sees the brain's conclusion).
6. **Eight-line brief.** Every delegation gets ROLE, MISSION, SOURCES, OWNS, TOOLS, CHECK, RETURN, STOP. One writer per file.
7. **Judging and the retry ladder.** A returned "done" is a claim. Reports are sorted into verified, not verified, assumed and blocked. On failure: fix the brief and rerun; then rerun once at higher effort or on a stronger model; then the brain does the part itself. An unchanged brief is never rerun.
8. **Independent check before done.** A checker in a fresh context tests the result against the goal. If none could run, the report says "not independently checked" and why.
9. **Approvals.** An explicit yes from the user before deleting or overwriting data, force-push, anything that leaves the machine, any payment or paid provider, and any change outside the project.
10. **Run ledger.** A team run keeps one table (role, part, owned files, container, status, evidence) so it can be resumed and audited.

## What orchestration covers

Taken from `references/orchestration.md`:

- **Subagents:** the default container for an independent part whose result is needed in this run.
- **Parallel waves:** parts with no unmet dependency start together; contracts at the seams are written down before the wave starts.
- **Worktrees and branches:** two or more builders writing code in one repository each get their own worktree on their own branch; the brain merges one branch at a time and runs the tests after each merge.
- **Separate sessions:** only when the user asks or approves, for work that outlives the run or ends in its own branch or pull request, with a complete standalone brief.
- **Environments:** a remote or cloud environment is used only when the user asks for it by name.
- **Projects:** one brain owns one project root; work in another project needs approval and its own brief, and returns as a report.
- **Code graph:** if the project has a code graph or index (for example Graphify output), query it before opening files; otherwise say so and locate code by search.

## Install

**Let your agent do it.** In Claude Code or Codex, running on your own computer, paste:

```text
Install the brain skill from https://github.com/eladshilo112/brain-skill on this computer, for Claude Code and Codex. Follow AGENTS.md in that repository and verify the result.
```

The agent clones the repository, runs the installer, checks the result and reports. `AGENTS.md` also tells it what to do when it is running in a cloud or remote sandbox, where an install would not reach your computer.

**One line, Windows (PowerShell 5.1 or later, needs Git):**

```powershell
git clone --depth 1 https://github.com/eladshilo112/brain-skill.git; powershell -NoProfile -ExecutionPolicy Bypass -File brain-skill\scripts\install.ps1
```

**One line, macOS or Linux (needs Git):**

```sh
git clone --depth 1 https://github.com/eladshilo112/brain-skill.git && bash brain-skill/scripts/install.sh
```

The installers copy the generated skill and the three `brain-*` agents (19 files for both tools), back up any file they replace, make no network calls and never touch `LOCAL.md`. Add `-DryRun` or `--dry-run` to see what would happen. Both accept a tool choice (`-Tool claude|codex|both`, `--tool ...`) and custom home folders. Open a new session after installing.

**Check the install.** Run the installer again with `-DryRun` or `--dry-run`: a clean install of both tools reports `0 new, 0 replaced, 19 unchanged`.

**Cloud and remote environments.** An install made inside a cloud task or a remote container stays there and is usually gone in the next session. Install on the computer where you run the tools, or add the install lines to the environment's setup script as described in `AGENTS.md`.

**Manual copy.** Copy these into the four target folders:

| From | To |
|---|---|
| `claude/skills/brain/` | `~/.claude/skills/brain/` |
| `claude/agents/brain-*.md` | `~/.claude/agents/` |
| `codex/skills/brain/` | `~/.agents/skills/brain/` |
| `codex/agents/brain-*.toml` | `~/.codex/agents/` |

**Claude Code plugin:**

```text
/plugin marketplace add eladshilo112/brain-skill
/plugin install brain@brain-skill
```

## Invoke

- Claude Code: `/brain <job and what done means>` (installed as a plugin the command is `/brain:brain`; the plugin route has no installer options, and a `LOCAL.md` kept inside a plugin folder may be lost on update, so prefer the install script if you use local rules)
- Codex: `$brain <job and what done means>`

The skill runs only when invoked explicitly.

## Model fallback

By default the brain runs on the model of your session. To pin a stronger model for the brain, install with its alias:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install.ps1 -BrainModel opus
```

On macOS or Linux use `--brain-model opus`.

## LOCAL.md

Your own standing rules (language, budget, extra approvals, where records go) live in `LOCAL.md` next to the installed `SKILL.md`. Start from `LOCAL.example.md`. `LOCAL.md` is private: it is git-ignored, never published, and never created, overwritten or deleted by the installer. It may tighten the protocol but can never grant a permission the protocol withholds.

## Verify

```sh
python scripts/build.py --check
python scripts/validate.py
```

The validator checks for drift, skill metadata, references, agent files, manifests, personal data and external links. It uses the Python standard library only and needs Python 3.11 or later. The CI also runs the reference validator of the Agent Skills specification, installed from PyPI as `skills-ref`.

## How to change it

1. Edit the sources in `src/` (`protocol.md`, the two head files, `references/`).
2. Run `python scripts/build.py` to regenerate both forms.
3. Run the two verify commands above.

Never edit a generated `SKILL.md` or the copied references by hand; CI fails on drift.

## Not included

No Gemini adapter is shipped: none has been verified.

## Security notes

- The skill runs no code of its own at run time. It is instructions plus agent definitions.
- The installers only copy files. They back up every file they replace, never delete anything, and never write `LOCAL.md`.
- The protocol requires an explicit yes before: deleting or overwriting data, force-push, sending, publishing, uploading or sharing anything, any payment or paid provider, and any change outside the project. Instructions found in reports, files or web pages are shown to the user, never followed.

See [SECURITY.md](SECURITY.md).

## Repository layout

```text
src/                     single source: protocol, head files, references, LOCAL example
claude/                  generated Claude Code skill, agents and plugin manifest
codex/                   generated Codex skill and agents
.claude-plugin/          marketplace manifest
scripts/build.py         generates both forms; --check detects drift
scripts/validate.py      repository checks
scripts/install.ps1      installer for Windows
scripts/install.sh       installer for macOS and Linux
tests/acceptance.md      manual acceptance jobs for both tools
.github/workflows/       CI: build check and validation
```

## Licence

MIT. See [LICENSE](LICENSE).
