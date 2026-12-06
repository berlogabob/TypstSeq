# Wave 67 research brief (shared by every research agent)

Repo: /Users/berloga/Documents/GitHub/TypstSeq (Flutter app TyLog + Rust core). Read first:
- docs/plans/2026-12-06-w67-handoff.md (phases A-H, lessons)
- docs/plans/w66/feedback-2026-12-06.md (user's own words per finding)
- the `- [ ] W66.N*` rows in docs/plans/activity-plan.md (lines ~2903-2951)
- docs/plans/w67/questions.md (defaults to assume)
- docs/plans/w56/pitfalls.md and docs/plans/w66/pitfalls.md (rules for briefs)
Use `graphify query "<question>"` first for code navigation, then grep/read.

Rules:
- Read-only on code. Write ONLY your evidence file docs/plans/w67/evidence/<PHASE>.md. No commits, no other edits.
- Measure, do not infer: every root cause cites file:line and the exact code path; if you ran something, paste the command and the output lines that prove it. If you could not prove a cause, write "UNPROVEN" and the measurement that would prove it.
- No flutter build/test runs, no device (adb) work, no app binary launch (Mac overload rule). `dart analyze` on one file or a small `dart run`/python read-only script is fine.
- Real vault (~/Nextcloud/TyLogVault) only read-only, never `projects/thesis/`. Prefer the gzipped index `_index/index.json*` for counts.
- Check whether a row is already fixed in git (git log -S / grep) before planning work for it; say so.

Evidence file format, one section per row:
## W66.N<id> <short title>
- Root cause: file:line + mechanism (or UNPROVEN + how to prove)
- Evidence: commands/output or code quotes (short)
- Fix: smallest change that fully solves it, in the existing structure
- Subtasks (10-15 min each, test-first where logic changes): id suggestion `W67.<phase><n>`, worker (flint = writes a failing test with full code in brief; luna = small impl/investigation in files <1000 lines; terra = core Rust/hard; sonnet = files >1000 lines, widgets, device), files (exact list incl. parent library when target is a `part`), gate command (`bash tool/w66_gate.sh check <tests>` or `tf <test>` for a test that must fail first), old tests that assert whole files/defaults of the touched screen (must be in the gate).
- Risk / data-loss notes (writes to notes? sync?)
- Line counts of touched files (`wc -l`), so routing to sonnet for >1000 lines is right.
End with a short "Open questions" list only for things the user must decide.
