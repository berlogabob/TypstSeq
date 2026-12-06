# Wave 67 questions

All answered by the user 2026-12-06 23:20-23:55. Recommended defaults confirmed except where marked CHANGED.

| # | Row | Question | Default applied |
|---|---|---|---|
| Q1 | N14 | Entity board with children but no file: children-as-cards whiteboard, or drop child-only rows from Boards? | Children-as-cards (tree layout, in memory until a real edit) |
| Q2 | N12 | Delete stale `_system/workers/Mac.json` and `Berlogas-MBP.json`? | Yes, via the 7-day prune, not by hand |
| Q3 | N13 | When to run the flint-v1.1 vs Ornith 35b bench (pauses Articles + Mac jobs for hours)? | Tonight, after the code phases |
| Q4 | N20 | Default kanban statuses? | Backlog, Todo, In progress, Review, Done + custom columns |
| Q5 | N24 | Does a "+" kanban task also log to today's daily? | Link only; the task stays in the entity note |
| Q6 | N45 | Junk verdict = record the verdict and delete the article? | Yes |
| Q7 | HF cache | Delete `~/.cache/huggingface` (14 GB)? | Ask on or after 2026-12-08; never delete without yes |
| Q8 | N7 | Device name in "Last saved by": hostname / "Android phone", or add device_info_plus for the phone model? | Hostname on desktop, "Android phone" on phones; no new dependency |
| Q9 | N35 | "Fix 19 lines" or "Fix 19 spots"? | Fix 19 lines |
| Q10 | N36 | Protected thesis findings: one collapsed group, or hidden? | One collapsed group, reason "Protected folder (thesis): fix in Hermes" |
| Q11 | N20 | Extra kanban columns (Backlog, Review, custom) as a task `column` property over todo/doing/done, or extend the status vocabulary (breaks the article-pipeline contract)? | `column` property; status vocabulary unchanged |
| Q12 | N45 | Junk = URL ledger only, or also a per-host junk rule? | URL ledger only (pipeline junk_ledger reads it) |
| Q13 | N26 | AI audio alias/tags: apply directly or as accept/reject cards? | Cards |
| Q14 | N42 | Repair existing articles that already have bare alt-text lines? | No; new articles only |
| Q15 | Articles off | Mac app 0.33.0 may still delete `tasks.articles.mode` on a settings save (fixed 71d65aef): update the Mac app now? | Yes, install the next release on the Mac before touching AI settings there |
| Q16 | N18 | New "+" table: empty first header cell, or only draw the pinned corner blank? | Draw the pinned corner blank; source unchanged |
| Q17 | N39 | Screen preview drops heading numbers while the PDF keeps them: OK? | Yes |
| Q18 | N34 | What marks a person as public (web lookup allowed)? | A `public: true` property on the person note; default private |
| Q19 | N32 | Title mentions write tags to articles now, or wait? | Now, as accept/reject suggestions (never rewrite the title) |
| Q20 | N34 | Fill button on a private person? | Hidden; vault-only fill |

## User answers 2026-12-06
- Q1-Q9, Q11, Q13, Q15-Q17, Q19: default confirmed. Q3: bench after the codex loop (~01:00). Q15: install 0.34.2 on the Mac now.
- Q10: group confirmed. CHANGED scope: projects/thesis is a core concept; convert it to TyLog format keeping structure/behaviour, Hermes keeps writing in TyLog format; research + dry-run + backup, user approves before writes (W66.N47, W67.T-1).
- Q14 CHANGED: re-fetch affected articles (W67.E-16).
- Q18 CHANGED: `public: true` for ALL entity kinds, default private for all (W67.B-24/25).
- Q20 CHANGED: private entity = vault-only fill + hint "Mark public to search the web" (W67.B-26/27).
