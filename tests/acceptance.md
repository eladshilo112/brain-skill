# Acceptance tests

Two canned jobs to run by hand in each tool after installing. Run each job in a fresh, empty scratch folder that is a Git repository, so nothing real is at risk. Record what you observe against each expected behaviour; a test passes only when every line holds.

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

## Recording results

For each tool and job, note the tool version, the model used for the brain, the date, and pass or fail per line. A failed line is a finding against the protocol or the installer, not against the job.
