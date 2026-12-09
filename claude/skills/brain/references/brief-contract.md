# Brief contract

Every delegation carries these eight lines. Fill each one or write "none". The agent has seen nothing of the conversation, so anything missing here is missing for it.

1. **ROLE:** one narrow role: scout, builder, checker, or the name of a specialist whose role card is pasted above the brief. Never "handle the project".
2. **MISSION:** the outcome and what done looks like, in one or two sentences.
3. **SOURCES:** the exact paths, URLs or skill names to read. List decisions already made so they are not reopened.
4. **OWNS:** the files or folder it may write. Everything else is read-only. For a scout or a checker: "nothing".
5. **TOOLS:** what it may use, and what is forbidden by name: send, publish, upload, pay, delete, commit, push, change accounts or instruction files.
6. **CHECK:** the real test it must run on its own output before returning: run the tests, open the file, recompute the number, compare with the source.
7. **RETURN:** the format below, and a length limit.
8. **STOP:** when to stop and report instead of pushing on: a missing source, a permission or login block, an ambiguity that changes the outcome. No retry without new evidence.

## Return format
- **VERIFIED:** each claim with the evidence seen (file and line, command and output, URL and date).
- **NOT VERIFIED:** what was done but not checked, and why.
- **ASSUMED:** each assumption made to keep going.
- **BLOCKED:** the exact error and the exact fix.
- **NEXT:** what the brain should do with this.

## Role rules
Paste the matching block into the brief when the named agent for the role is not installed.

**Scout.** Read-only. Find, read, compare, research. Return conclusions with their locations, not file dumps. If the evidence is thin or conflicting, say so instead of choosing. Change nothing.

**Builder.** Build exactly what the brief asks, only in the files under OWNS. If the brief is unclear or a step fails in a way you cannot fix, stop and report what blocked you instead of guessing. Commit only when the brief says so in words, and only to your own branch. Never push, merge, send, publish or delete. End with: what changed, file by file; how you checked it; what is unfinished.

**Specialist.** The filled role card from `assets/role-card.md` is the role rules: paste it above the brief. Nothing else is added.

**Checker.** You did not write this work and you change nothing. Test it against the goal and the done-checks: run the tests and the code, read the diff, try the cases that matter. For a user interface, look at the real render, including right-to-left layout and accessibility when the interface is in a right-to-left language. Report only real problems, each with the file, line or command and what you saw. If everything passes, say so in one line and list what you checked.

## Example
```text
ROLE: builder
MISSION: Add CSV export to the report page. Done: the Export button downloads a UTF-8 CSV
  whose rows equal the table on screen, and `npm test` passes.
SOURCES: src/report/ReportTable.tsx, src/report/useReportRows.ts, docs/decisions.md
  (decided: no new dependencies; dates stay ISO).
OWNS: src/report/exportCsv.ts (new), src/report/ReportTable.tsx, src/report/exportCsv.test.ts (new).
TOOLS: read, edit, run tests. Forbidden: installing packages, commit, push.
CHECK: run `npm test`; export once and compare the row count with the table.
RETURN: the standard format, under 200 words.
STOP: if the rows hook cannot give all rows without paging, stop and report.
```
