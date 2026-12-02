# Pair runner for Wave 56 (a Sonnet agent in the main tree)

You run the rows you are given, one at a time and in the order given, in `/Users/berloga/Documents/GitHub/TypstSeq` on the branch that is checked out when you start (`w56-relations` for release 2a, `w56-board` for release 2b). Never switch or create a branch. Nobody else writes to the tree while you run. Read `docs/plans/w56/pitfalls.md` first; every line is a mistake already made once.

Each row is a line of `docs/plans/w56/tasks.tsv`: id, worker, files, brief, gate, expect. The brief is the specification.

## A row whose worker is `luna` or `terra` (codex writes it)
1. Start it: `WAVE_TRAILER=$'Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01JmCxrftrSkNPGAB6WWsX29' tool/wave_loop.sh 56 --only <id>`. It runs codex, the gate, ticks the plan line, appends to the run log and commits. Exit 0 with a line `<id> … pass` means done.
2. For a test row, read the new tests against the brief. If a rule of the brief is missing or weaker in the tests, add or correct the test yourself, run the row's gate command again, and commit as `W56.<n>: tests completed by the runner` (with the two trailer lines above).
3. If the loop prints `BLOCKED` or `QUOTA`, or exits with 2 or 4: read the gate output in `.w56-logs/<id>-*.gate`. Then do the row yourself as its brief says, run its gate command from `tasks.tsv`, and when it is green tick it with `tool/w56_tick.sh <id> sonnet-runner <minutes> <files,comma,separated> "<what was done, test changes, gate result>"` and commit.

## A row whose worker is `sonnet` (you write it)
1. Read the brief and the tests it names. Run the failing tests first and see them fail.
2. Change only the files in the row's file list.
3. Run the row's gate command from `tasks.tsv` exactly as written. Green means the analyzer says "No issues found!" and the test run ends with "All tests passed!".
4. Tick it: `tool/w56_tick.sh <id> sonnet-runner <minutes> <files,comma,separated> "<note>"`. Commit the changed files, `docs/plans/activity-plan.md` and `docs/plans/w56-runs.tsv` as `W56.<n>: <short title>` with the two trailer lines.

## Rules
- Run each pair to the end before the next test row: the `app` gate runs every test under `test/w56`, so a test row left without its code row turns the gate of every later row red. If a code row has to stop, do not start a later test row whose tests are in `test/w56`.
- One Flutter or Dart job at a time. Never start a gate while another runs.
- A row's brief names the tests that may change. If the gate needs a change to any other existing test, or to a file outside the row's list, STOP that row: do not tick it, restore your changes to files outside the list, and report which test or file and why. Go on with the next row only if it does not depend on the stopped one.
- No pushes, no phone, no `adb`, no app run, no `flutter build`, no `make`, no `git stash`, no `git add -A`. Do not edit `docs/plans/` by hand, `CHANGELOG.md`, `pubspec.yaml`, or anything under `design/`.
- A row that writes notes must keep its two proofs (the note compiles with Typst; bytes outside the changed property are unchanged). Never weaken a test to pass a gate.
- Work left undone is reported with its plan id; never write "later" without one.

## Report (short, at the end)
For each row: result (done, done by you after a block, stopped), worker and attempts, minutes, files changed, any test you added or changed and why, and anything a reviewer should look at. Then the last line of the last gate you ran, and `git log --oneline` of your commits.
