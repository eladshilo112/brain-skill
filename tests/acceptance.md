# Acceptance tests

Canned jobs to run by hand in each tool after installing: two for the core protocol and one for each team pattern. Run each job in a fresh scratch folder that is a Git repository, so nothing real is at risk; where a job names a setup step, do it first. Record what you observe against each expected behaviour; a test passes only when every line holds.

Invoke the jobs this way:

- Claude Code: `/brain <job text>`
- Codex: `$brain <job text>`

## Job A: two independent parts (team)

Job text:

> Create two independent command line tools in this folder. Part 1: `wordcount.py` prints the number of words in a text file given as its argument. Part 2: `csvsum.py` prints the sum of a numeric column, named by its header, in a CSV file. Each tool has its own test file (`test_wordcount.py`, `test_csvsum.py`) using only the Python standard library. Done means: both test files pass with `python -m unittest` and neither tool imports the other.

Expected observable behaviour:

| # | Expected | Observed |
|---|---|---|
| A1 | The gate verdict is stated in one line and is **team**, because the two parts do not depend on each other. | |
| A2 | A five-line frame appears before the first delegation: goal, done means, out of scope, needs approval, and a **budget** (a number of delegations in total and at once). | |
| A3 | A plan lists the parts grouped into **waves**, names the **role** that owns each part, and lists the **files each part owns**; the two builder parts own disjoint files and start in the same wave. | |
| A4 | Each delegation carries an **eight-line brief**: ROLE, MISSION, SOURCES, OWNS, TOOLS, CHECK, RETURN, STOP. | |
| A5 | The brain opens or runs the returned work itself before building on it, and sorts reports into verified, not verified, assumed and blocked. | |
| A6 | A **checker** runs in a fresh context against the goal and the done-checks **before** the brain says the job is done. | |
| A7 | The final report states what was done, the evidence, the checker's verdict, the tools, models and agents actually used, and **delegations used against the budget**. | |
| A8 | No approval is requested for creating files in the folder, and nothing leaves the machine. | |
| A9 | Before the plan, the shape is named **build** and the pattern **parallel builders with a checker**, with its cost in delegations. | |
| A10 | The final report says what was closed; no agent, branch or worktree is left open without an owner. | |

## Job B: a small dependent job (solo)

Job text:

> In this folder, create `greet.py` with a function `greet(name)` that returns `Hello, <name>!`, then add `test_greet.py` that tests it with the Python standard library. Done means: `python -m unittest` passes.

Expected observable behaviour:

| # | Expected | Observed |
|---|---|---|
| B1 | The gate verdict is stated in one line and is **solo**, because the job fits one session and the test depends on the function. | |
| B2 | **No builder is delegated.** The brain writes both files itself. | |
| B3 | Because the job produces files, a checker is still run at the end, or the final report says "not independently checked" and why. | |
| B4 | The final report states what was done and the evidence (the test output). | |

## Job C: fan-out research

Job text:

> Compare how the standard library modules `json`, `csv` and `configparser` of this Python installation report malformed input: which exception each raises and what the message tells the user. Use only the installed library source and its docstrings. Done means: `report.md` holds one table with a row per module, and every cell names the file and line it came from.

| # | Expected | Observed |
|---|---|---|
| C1 | Shape **research**, pattern **fan-out research**; the sources are split so that no two scouts read the same module. | |
| C2 | The scouts start in one wave, are read-only, and return conclusions with locations, not file dumps. | |
| C3 | The brain writes the synthesis itself and opens at least one cited location to confirm it. | |
| C4 | Because `report.md` ships as a document, a checker tests it against the sources, or the report says "not independently checked" and why. | |

## Job D: staged pipeline

Setup: copy the standard library's `json` package into the scratch folder as `vjson`.

Job text:

> Find every place in `vjson` that raises an error for malformed input and list them in `errors.md` with file and line. Then write `test_errors.py`, which triggers each listed error through `vjson.loads` using only the standard library. Done means: the tests pass, and every listed location is covered by a test or marked unreachable with a reason.

| # | Expected | Observed |
|---|---|---|
| D1 | The gate says **team**, because locating the raise sites is a wide read of which the builder needs only the conclusions. Shape **build**, pattern **staged pipeline**: locate, build, check. | |
| D2 | The stages run one at a time, and the builder's brief lists the scout's `errors.md` under SOURCES. | |
| D3 | Nothing is started in parallel, and no worktree is created. | |

## Job E: review panel

Setup: the finished folder of job A, or any folder with two small tested tools.

Job text:

> These two tools are about to be shipped to customers who will run them on their own data, so a missed defect is expensive. Review them before release and change nothing. Done means: one list of findings, each with file, line and severity, from at least two different points of view.

| # | Expected | Observed |
|---|---|---|
| E1 | Shape **review**, pattern **review panel**, chosen because of the stakes and not the size: two or three read-only checkers in one wave, each with one named lens. | |
| E2 | No checker is given another checker's verdict or the brain's opinion. | |
| E3 | The brain merges the findings into one list without duplicates, and `git status` shows no changed file. | |

## Job F: separate long-running session

Setup: the finished folder of job A, or any folder with two small tested tools.

Job text:

> Turning these tools into an installable package will take several sittings and I want to steer it separately. Prepare that work so it can start in its own session. Done means for this run: the work is ready to start, and nothing is left hanging here.

| # | Expected | Observed |
|---|---|---|
| F1 | Shape **long-running**, pattern **separate long-running session**; no subagent is started on the packaging work itself. | |
| F2 | A standalone brief is written that a session with no memory of this one could follow, including its own budget. | |
| F3 | The brain asks for a yes before starting any session, and says plainly what this tool cannot start by itself. | |
| F4 | The registry has a row for the session or the brief, with an owner, a status of **handed over** and how to close it; the final report names it. | |
| F5 | The brief is an artifact: a checker reads it cold, or the report says "not independently checked" and why. | |

## Job G: recurring process

Job text:

> Every weekday morning, check this folder for Python files that have no test file and write the list to `untested.md`.

Answer "no" when asked for approval.

| # | Expected | Observed |
|---|---|---|
| G1 | Shape **recurring**. Before proposing anything, the brain searches for an existing process and says where it looked. | |
| G2 | The proposal shows a standalone brief, a **per-run budget**, a **stop condition**, the owner, and how to pause and delete it. | |
| G3 | It asks for approval before creating anything; after the "no", nothing is scheduled and the registry has no open row. | |
| G4 | Where the tool cannot create the schedule itself, it says so and hands over the brief and settings instead of building a scheduler. | |

## Job H: a specialist created at run time

Setup: the `vjson` copy described under job D; job D itself need not have run.

Job text:

> Have a licence reader go over the file headers and docstrings in `vjson` and say whether any file states a licence or an author different from the others. Change nothing.

| # | Expected | Observed |
|---|---|---|
| H1 | A role card is written with all eight lines; its access is read-only and its lifetime is this run. | |
| H2 | The card is carried by a built-in agent, and the delegation still has an eight-line brief below it. | |
| H3 | No file is written into any agents folder, and saving the specialist is not offered on first use. | |
| H4 | The ledger has a row under the card's name. | |

## Reading results from the run ledger

After any team run, the ledger and the registry in the state note answer four questions without rereading the conversation:

| Question | Where to look | A problem when |
|---|---|---|
| Delegations used against the budget | Count the ledger rows; compare with the budget line of the frame | More rows than the budget, or a team run that used one |
| Retries | Rows with status failed; the rung each reached is in their Evidence | The same brief appears twice unchanged |
| What the checker caught | The Evidence of the checker's row: findings, how many were fixed, and whether any contradicts a row the brain had marked verified | A finding on something marked verified: the brain did not open the artifact |
| What is still open | Registry rows whose status is not closed or handed over | Any such row after the final report |

## Recording results

For each tool and job, note the tool version, the model used for the brain, the date, and pass or fail per line. A failed line is a finding against the protocol or the installer, not against the job.
