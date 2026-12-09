# Why each rule exists

The protocol was rewritten from evidence, not from taste. The evidence is a count over seven real runs of version 1 (73 delegations), read from session logs, together with the published specifications of the two tools and of the open skill format.

| Failure | Evidence | Rule that prevents it |
|---|---|---|
| A team is used where one session would do | One of seven runs delegated nothing at all; the team overhead bought nothing | Section 2, the gate |
| No ceiling on delegations | One run made 37 delegations | Section 3, the budget, and the count in section 9 |
| "Done" without an independent check | One of six team runs never called a checker | Section 10: not done until checked, or the report says so |
| A role nobody uses | The bulk worker was called 0 times in 73 delegations | Removed. Repetitive checks go to a script or the scout |
| A role that is missing | 17 delegations went to generic or search agents for read-only work | The scout role |
| Effort left to inheritance | No delegation set an effort; a separate audit found subagents inheriting top effort consumed almost all tokens | Each role file sets its own effort; `references/tool-routing.md` |
| Reruns of an unchanged brief | Version 1 said "run again at high" without asking why it failed | Section 9, the retry ladder starts by fixing the brief |
| Two texts that drift apart | The Codex version pointed at the Claude file by path and broke on another machine | One protocol source; both SKILL.md files are generated and CI fails on drift |
| Personal rules leaking into a shared skill | Version 1 mixed the owner's record-keeping rules into the skill | `LOCAL.md`, never published, never overwritten by the installer |
| Parallel builders whose work does not join | Builders guessing each other's interfaces, or writing in one checkout | `references/orchestration.md`: contracts before a wave, one worktree per parallel writer, the brain integrates |
| A run that cannot be resumed or audited | Long runs interrupted with no record of who owned what | The run ledger in `references/orchestration.md` |
| The same team for every job | Version 2 offered three roles and one table of team sizes; a research job and a build job got the same plan. Added by design in 2.1, not yet measured | Section 4 and `references/team-design.md`: shape, pattern, placement |
| A fixed role stretched over a part it does not fit | Seen in briefs that spent their first lines redefining the builder. Not yet counted | Temporary specialists from a role card; saved only after repeated use and a yes |
| Something opened and never closed | A follow-up test agent was started at the end of one version 2 run and its outcome was never recorded | The registry and the mandatory close-out in `references/lifecycle.md` |
| A second process for a job that already has one | A known risk of unattended schedules rather than a counted failure | Search before creating; a new schedule needs a per-run budget, a stop condition and approval |
| A report treated as proof | Standing delegation practice: a returned "done" is a claim | Section 9: open the artifact yourself on the critical path |
