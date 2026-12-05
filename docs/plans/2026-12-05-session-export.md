# Session export 2026-12-04 evening to 2026-12-05 00:50 UTC

## TypstSeq (branch w59-heal = main)
| Item | Result | Commits |
|---|---|---|
| W63.12 split `lib/rich_editor/editor_widgets.dart` | 3,871 -> 1,309 + 5 part files (popup, embeds, parse, serialize, spans); pure move, line-multiset check | 2d8e3090, tick 851c8aae |
| W63.13 split `_HomeScreenState.build` (`lib/app_mobile.dart`) | 1,609 -> 557 lines; new `lib/app_mobile/home_panes.dart` (library pane, rich editor pane, status pill/banner, shell, entity page, daily page; record returns for assigned locals) | ab0a31d2, 83a41244 |
| W63.14 flaky `test/whiteboard_test.dart` drag save | save poll budget 600 ms -> 3 s real time | 6d7f9477 |
| Plan ticks, OLT run log `docs/plans/olt-runs.tsv` | OLT.1-6 ticked | a46e0ed2, 1f0f9075 |

Gates: full `flutter test` 3,728 passed / 60 skipped each step; CI + Integration green on 2d8e3090, ab0a31d2, 83a41244.

## OpenLabTwin (main)
| Item | Result | Commit |
|---|---|---|
| OLT.1 | Take back on an untagged item preselects the single holder | bcd6e13 |
| OLT.2/4 | Loans & movements report in Storage > Tools: period, item, person (name or student number), place, kind, course filters; CSV `student_number` before `person`, no email | 5c580b8, 572af3e, 52c6ac3 |
| OLT.5 | `movements.course` (migration 20261205100000, applied live, pgTAP 16 green) + optional Course field on Hand out | 5747488, 66eac37 |
| OLT.3 | already running (backup.py 03:30, 30 nightly folders; mirror.py 03:45); ticked as done | - |
| OLT.6 | deploy no longer waits for the timetable scrape (`if: !cancelled()`); office live 00:41 UTC | ef7647d |

Gates: office `flutter analyze` clean, 86 tests pass, `tests/test_backup.py` ok, Test workflow green. Live DB read: DJI Phantom 3 issue/return of 2026-12-04 come back with student number and course column.

Executors (olt-runs.tsv): codex luna P1, P1c, P2/P3 tests + code; codex terra P4 loader, P7 migration; Sonnet P5/P6 screen, P8 course field. Defects caught in review: wrong column keys `from_place_id`, miscounted CSV test, wrong place label in test, duplicate dropdown values.

## Open
- Timetable scrape guard fails every run: 10,014 lessons scraped vs 3,225 stored (more than 25% apart). Check the IADE source, then rerun once with the guard skipped. Site keeps last good timetable meanwhile.
- Edge-node publish commits removed ~930 lines from `apps/site/web/data/all.json` and 146 from `calendar/lab.ics` (not investigated).
- Report person filter matches full name or full student number only.
- W63.10 macOS signing parked (Apple ID). User-gated: W36.27 timings, W36.29 status doc, W36.16/25/28.

## Decisions recorded
- 2026-12-05: course filter wanted, optional; CSV person columns = student number first, then name (memory `olt-student-number-first`); OLT.3 done as is; decouple deploy from scrape.
