# Wave 67 plan

156 rows from the 40 user findings (W66.N7-N46), tasks in `tasks.tsv`, one brief each in `briefs/`, evidence in `evidence/`, defaults Q1-Q20 in `questions.md` (applied, not open). Gate `tool/w67_gate.sh` (modes tf, tf-core, tf-py, check, core, py, app, typst), preflight `tool/w67_preflight.sh` (runs from `tool/wave_loop.sh 67`). One release at the end (REL-1) with all rows ticked and tests green.

## Phases and order
- **A1 issues (9)**: first. N16 classifier (A1-1/2) removes ~27k false issues that inflate every board count, then N15b dedupe (4/5), N15 card (6-9). A1-3 measures on a copy of the real index (manual).
- **A2 kanban (34)**: N14 children board, N19 Boards FAB, N20 columns (`column` property, status vocabulary unchanged, Q11), N22 timer on cards, N23 tap opens edit sheet, N24 "+" guard, N10 edge scroll, N11 optimistic add, N38 optimistic pill stop. A2-26 (N11 proof) and A2-29 (N38 CPU profile) are measure-first rows: their sonnet rows (A2-28, A2-31) wait for them; A2-29 appends the ANR fix rows.
- **B enrich (23)**: N29 article-title word matches, N30 links/self-links/Added lines, N31 card key, N33 reject x, N34 fill drafts + private persons, N32 article tag cards (Q19).
- **C editor (33)**: N40 labels + divider, N39 theme parity, N46 fold thumbnail, N43 code blocks, N44 ASCII trees, N18 table pin, N41 palette frames (C-29/30; block rows are appended after approval).
- **D problems wording (12)**, **E articles (15)**, **F audio + share (17)**, **G AI settings (10)**, **H search (2)**, **REL (1)**.

## Dependencies
- A1-2 before any count check on boards; A1-5 (board.dart) before A2-7/A2-10 (same file, serial).
- A2-5 (whiteboard/work_surface) before A2-32 (home_panes FAB); A2-33/34 (Add column) after A2-12; A2-8 evidence before A2-12; A2-10 (terra) before A2-12; A2-18 before A2-20 (TaskEditSheet); A2-15 before A2-16.
- C-14 (code block widget) before C-23 (tree view, test C-22); C-15/16 (parser) and C-17 (package) before C-19..21 (preview call); C-18 golden right after C-17; C-4 (divider spec) before C-6 (widget); C-25 before C-26/C-28 (table_grid.dart serial); C-2 and C-10 both edit `editor_parse.dart` (serial).
- B-1..B-4 touch `enrich.dart` (sonnet, serial); B-5/B-6 and E-9/E-10 touch `tool/enrich_worker.py` (serial).
- D-4, D-7, D-12, B-23, E-15, F-15 all edit `enrich_flow.dart` (sonnet, serial, one at a time).
- C-26 `?? true` is replaced by C-33 (database_screen, after C-28); C-12 before C-31/32 (shared const); F-8 before F-14/15 (labels); F-12 and F-16/17 (stub `lib/mobile_share_intake.dart` created by F-11); E-10 before E-14/15 (hint file); E-8 before E-12 (pipeline `worker.py`).
- G-2 and F-6 both edit `transcribe_worker.py` (serial).
- Manual rows (11) wait for the user, a device or the release: A1-3, A2-13 (after release), A2-25/26/29 (P30; A2-28 waits for A2-26, A2-31 for A2-29), C-18 (look at the render), C-30 (user approval gates new block rows), E-13 and REL-1 (release), F-13 (P30), G-10 (tonight, Q3).

## Lanes (disjoint files, may run in parallel; one Flutter tree at a time is enforced by the gate lock)
1. Core: A1, A2 core rows (6-10), B core rows, C-15/16 `ascii_tree` (files under `packages/tylog_core`).
2. Kanban UI: A2 widget rows, serial on `entity_board.dart`.
3. Editor: C rows, serial on `editor_parse.dart`, `editing_controller.dart`.
4. Review/enrich UI: B widget rows, D rows (serial on `enrich_flow.dart`).
5. Python/tool: B-5/6, B-16/17, E-9/10, F-3..6, G-1/2, and the pipeline repo rows (E-1..4, E-7/8, E-11/12 are Sonnet-run, outside this git tree).
6. Settings/search/share: G-3..9, H, F-1/2/7..12.
Lanes 1, 5 and parts of 6 touch no Flutter tree and can run beside lane 2 with `WAVE_WORKERS`.

## Executors
- `WAVE_WORKERS=flint,luna,terra tool/wave_loop.sh 67` runs the codex/pi rows in file order (flint then luna, terra only after two luna failures or on A2-10). It exits 3 whenever a claude/sonnet row is next; with WAVE_WORKERS those rows are skipped, so list rows that depend on them in `WAVE_SKIP=ID,ID`.
- Sonnet pair runner: all `sonnet` rows (files over 1,000 lines, widgets, pipeline repo, FigCraft), one file at a time, test row (flint) already green first; run the row's gate, tick the line with `[x]`, commit.
- Claude: manual rows (device, Mac, bench, approval, release). Device rows: P30 `.profiletest` only, one agent per phone, cleanup line.
- Sonnet and luna get `--only ID` runs where order matters.

## Release
REL-1 once: every `- [ ] W67.` ticked, `flutter test`, core `dart test`, python suites and `flutter analyze` green, version bump, tag, P30 verification on `.profiletest`, Mac install (Q15), then A2-13 and E-13.
