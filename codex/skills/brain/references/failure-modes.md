# Why each rule exists

The protocol was rewritten from evidence, not from taste. The evidence is a count over seven real runs of version 1 (73 delegations), read from session logs, together with the published specifications of the two tools and of the open skill format.

| Failure | Evidence | Rule that prevents it |
|---|---|---|
| A team is used where one session would do | One of seven runs delegated nothing at all; the team overhead bought nothing | Section 2, the gate |
| No ceiling on delegations | One run made 37 delegations | Section 3, the budget, and the count in section 8 |
| "Done" without an independent check | One of six team runs never called a checker | Section 9: not done until checked, or the report says so |
| A role nobody uses | The bulk worker was called 0 times in 73 delegations | Removed. Repetitive checks go to a script or the scout |
| A role that is missing | 17 delegations went to generic or search agents for read-only work | The scout role |
| Effort left to inheritance | No delegation set an effort; a separate audit found subagents inheriting top effort consumed almost all tokens | Each role file sets its own effort; `references/tool-routing.md` |
| Reruns of an unchanged brief | Version 1 said "run again at high" without asking why it failed | Section 8, the retry ladder starts by fixing the brief |
| Two texts that drift apart | The Codex version pointed at the Claude file by path and broke on another machine | One protocol source; both SKILL.md files are generated and CI fails on drift |
| Personal rules leaking into a shared skill | Version 1 mixed the owner's record-keeping rules into the skill | `LOCAL.md`, never published, never overwritten by the installer |
| Parallel builders whose work does not join | Builders guessing each other's interfaces, or writing in one checkout | `references/orchestration.md`: contracts before a wave, one worktree per parallel writer, the brain integrates |
| A run that cannot be resumed or audited | Long runs interrupted with no record of who owned what | The run ledger in `references/orchestration.md` |
| A report treated as proof | Standing delegation practice: a returned "done" is a claim | Section 8: open the artifact yourself on the critical path |
