# Databases phase 2: relations, then Board (Wave 56). Design

## Context

Phase 1 of the databases (every kind of note as a database: cards, table, record sheet, side panel, saved views) was released as 0.29.0+187 on 2026-12-02. The user, the same day: "lets start phase 2. plan first". At plan review: "are you using codex cli with luna and terra and claude simpler models? should we split tasks more, to have clean worflow? more tracible? do you remember any discovered problems on before work? will it help?"

Phase 2 was fixed in the phase 1 plan as "relations + reverse side + board". Today a field that links to another record is a read-only pill, so the job "link records" (the user's D1) cannot be done in a database, and the approved frames already show what is missing: "+ add" on Organization and Part of, a Board grouped by Organization, quick-filter chips, and a desktop header with New and Row height in it.

Outcome wanted: the user links records from a cell or the record sheet, sees the incoming links on the linked page, can rename and merge notes without breaking links, and then gets the Board layout, quick filters and the desktop header of the frame. Before that, one visible fault of 0.29.0 found while planning is fixed and released. The work runs as small traceable tasks through the codex loop, with the problems of phase 1 turned into checks.

Phase 1 plan and findings: `docs/superpowers/specs/2026-12-01-databases-design.md` and `docs/plans/activity-plan.md` "Wave 55" (this file replaced the phase 1 plan text).

## Decisions

User, 2026-12-02 (asked step by step; each was the recommended option):
- P2-D1 Two releases: **2a relations** first (0.30.0), then **2b Board** with quick filters and the desktop header (0.31.0).
- P2-D2 Design pipeline: a slim check now (each framed screen gets a rendered picture that the reviewer compares with the frame before the task closes); the full pipeline (W55.F1) after phase 2.
- P2-D3 Complex Typst tables (W55.T5) get their own wave after phase 2.
- P2-D4 Link form the app writes: `"[[<note id>|<Title>]]"`, an array of such strings when the field allows several. It resolves by id; the label keeps the file readable and may lag behind a rename until that field is next written; the app always shows the live title.
- P2-D5 The picker may create a missing record ("Create 'Name'": a note of the right kind, linked at once, the user stays in the table; an existing note with that title is offered first).
- P2-D6 Reverse side: chips beside "Contains" on the linked note's page, one per kind and field ("People · 12"); a tap opens the list with "Open database" filtered to this note.
- P2-D7 Quick filters: automatic chips "Recent" (changed in the last 7 days) and "No <field>" for each field of the kind that has empty values, with counts, followed by the saved views.
- P2-D8 Phone Board: columns scroll sideways, a card moves by long-press drag. In Cards and Table a long press stays unused (bulk selection is phase 3).
- P2-D9 The "Part of shows raw ids" fault ships as hot-fix **0.29.1 now**, before phase 2.
- P2-D10 (plan review) Executors are codex CLI (luna, terra) and simpler Claude models; tasks are split small and traceable; the problems found in earlier work are carried in as rules.
- Earlier, still in force: frames are approved before UI code (D11); desktop header follows frame `db_people_grid_desktop` (W55.T115); W55.T96 and T19 ride with phase 2.

Claude's calls (correct at will):
- C1 "Part of" keeps its file form (bare note ids in the header, written with `replaceNoteProperty(source, 'part_of', ids)`), becomes editable through the same picker and shows titles. Parents that come from `project:` or a body line (90 notes) show as pills without a remove control. No scanner change and no index version bump in 2a.
- C2 Reading stays tolerant: `[[Title]]`, `[[Title|label]]`, plain titles and bare ids still resolve (`LinkResolver.resolve`). Nothing in the vault is migrated.
- C3 The label is cleaned when written: `]`, a backtick and `//` would end or hide the link for the scanner (29, 10 and 7 titles in the vault have them); `|` is fine (406 titles).
- C4 The picker offers notes whose kind is the field's `range` or a subclass (`Ontology.isA`); any entity kind when the field has no range. External `olt:` entities are left out.
- C5 Rename and merge go through one core function that retargets links: title-form `[[Old]]` targets in header and body, plain-title `part_of` values to the id, and on merge the removed note's id to the kept one's (also inside `[[id|…]]`, which today's merge guard does not see).
- C6 Board: any field can group; a select field shows every option as a column, "No value" last; a card is draggable only when the group field is editable for that record; the write goes through `DatabaseController.commitRow`, which already shows first and rolls back; no drop while a write is running. A board with no group field shows "Choose a field to group by".
- C7 "Recent" needs a change time per row: a "Modified" column from the index (`modifiedMillis`), hidden by default.
- C8 The preset filter of "Open database" is never saved by itself: 0.29.x drops a condition it does not know and rewrites the views file on its next save.
- C9 Wave 56 in `docs/plans/activity-plan.md`; branch `w56-relations` from the 0.29.1 head. No release of 2a or 2b until its phase ends and the user asks.

Not needed, found by the design check: `pointingInto` (transitive and two full passes per call); a "one / several" change in the add-field dialog (it exists: `lib/table/add_field_dialog.dart:203`); any change to `TableData`.

## Execution: who does what, and how each task is traced

Phase 1 numbers (`docs/plans/w55-runs.tsv`, 132 runs):

| worker | runs | passed the gate | note |
|---|---|---|---|
| codex luna | 66 | 49 | tests 16 of 19, core 4 of 4, app code 29 of 43; 1 minute a run |
| codex terra | 39 | 14 | core 2 of 2, app code 12 of 37 (cannot run Flutter in its sandbox) |
| Sonnet implementer | 25 | 25 | 6 minutes a run; finished what codex left blocked |
| Ornith 35b (Studio) | 2 | 0 | edit loop; dropped for code |

Routing for Wave 56, from those numbers:
- **codex luna** writes every test task (the first half of every pair).
- **codex terra** implements core tasks under `packages/tylog_core` (pure Dart). One attempt, then the row goes to the Sonnet runner.
- **Sonnet pair runner** (one agent in the main tree per group of 3 to 5 pairs) starts each row with `tool/wave_loop.sh 56 --only <id>`, reads luna's tests against the brief and adds missing cases, implements app and widget tasks itself, finishes rows codex left blocked, runs the gate, ticks, commits.
- **Sonnet frames lane** in a worktree without Flutter: FigCraft specs and pictures. **Haiku**: changelog and handoff drafts.
- **Studio**: no code tasks (0 of 2). Kept out unless the user wants it tried again on documents.
- **Claude (this session)**: briefs, the preflight, a read of every diff that writes notes or files, group checkpoints, device passes, frame approvals with the user, releases.
- Codex quota can end at any time (loop exit 4): the Sonnet runner takes the row; nothing waits for codex.

Trace of one task (five places that must agree): a row in `docs/plans/w56/tasks.tsv` (id, worker, files, brief, gate, expect) → its brief `docs/plans/w56/briefs/<id>.md` with a scripted DONE WHEN → a row in `docs/plans/w56-runs.tsv` (model, minutes, files, gate result, attempt) → the ticked line in the activity plan with the same data → one commit named `W56.<n>: …`. `tool/wave_status.sh 56` prints the state.

Task size: one function or one file per pair; a pair is a test row `W56.n` (luna, gate `tf` or `tf-core`: the test must fail first on an assertion) and a code row `W56.nb` (gate `core` or `app`). No row spans more than three files; a row that grows is split and re-queued, never extended.

Problems of earlier work, each now a rule or an automatic check (`tool/w56_preflight.sh`, run before every loop start and by the gate):

| seen before | where | now |
|---|---|---|
| Two briefs said "later" with no plan line: the desktop half was missing at release | W55.T111, T113 | preflight fails when a brief's "Not in this task" names no existing `W56.` id |
| Two tasks shared one id, the loop ticked the wrong lines | W55.T50 | preflight fails on a duplicate id in `tasks.tsv` or the plan |
| The loop reverts every file changed outside the running task, including new briefs and rows | W49.48 | rows and briefs are added only between runs; one writer in the tree |
| codex cannot run Flutter or Dart gates in its sandbox, once copied a 4 GB SDK to `/tmp` | W36, W55 | gates run outside codex; every brief says "do not run flutter"; `/private/tmp` checked by the disk guard |
| An implementer wrote code before tests | W55 night run | test row and code row have different workers; the `tf` gate proves the test fails first |
| Green tests, wrong writer: header fields saved as strings | W55.M14 | every row that writes a note has a Typst compile test and a byte-diff test; Claude reads the diff |
| Green widget tests, broken on the phone (keyboard, menus, snack over a button) | W55 device pass | a device row for Claude right after the first screen of each release, not at the end |
| The built screen drifted from the approved frame | W55.T115 | a render row and a compare row per framed screen (P2-D2) |
| Three tests failed only on Linux CI on release day | W55.T117, T119, T120 | the branch is pushed after every group so CI runs during the wave; tests wait for a visible state, never a fixed number of pumps over real IO; a red run is diagnosed, not rerun |
| A killed `flutter test` exits 0 | reader work | the gate requires the "All tests passed" line and cuts a hung run after 600 s |
| codex sliced leftovers into endless "-rest" tasks | 2026-11-06 | leftovers go to one "later" line; no follow-up rows without Claude |
| Mac overload, disk full | several | one Flutter job at a time, gates under `nice`, disk guard 15/10 GB, no second Flutter tree |

Lanes: A main tree (the loop, every Flutter gate); B worktree without Flutter (frames); C worktree without Flutter (core rows with `dart test`) while lane A holds an app row. Group checkpoint after each group: Claude reads the diffs, runs the wider gate, logs every finding as a `- [ ]` line, pushes the branch, reads CI.

## Design in short

- One string per cell stays. At load each stored link becomes `[[<id>|<live title>]]` in the cell text (unresolved values keep their text), so display, sort, filter and group are pure functions of the string and no resolver travels into widgets or queries. Links are parsed by pattern, never by splitting on ", " (1,053 titles contain a comma).
- Core `table/cell_codec.dart`: `entityLinks(text)`, `entityLinkText(id, title)`, `entityDisplay(text)`; `cellText(stored, column, {resolve})` keeps links; `storedValue` parses with `entityLinks`.
- Core `table/table_query.dart`: entity cells sort and filter on the display text; `RowGroup` gets a `key` (target id) besides its name; new operator `linksTo`.
- Incoming relations: read `index.backlinksByTarget[note.path]` and test only those notes' link fields; memoised per index and path.
- "Open database" preset: `_openEntityKindTable` sets a working view with a `linksTo` condition on the controller before the screen builds; `DatabaseScreen` is keyed by the target.
- The scanner already reads `[[id|Title]]` from headers into `outgoingLinks` (`scanner.dart:1803`), so backlinks and the Atlas see relations with no index change; `Ontology.slotValues` already takes the part before `|`.

Reused as it is: `LinkResolver`, `findExistingPage`; `Ontology.slotFor`, `isA`; `NotePickerSheet`; `_writeEntityNote`, `_pagedPickerNotes` (`lib/app_mobile/magic_flow.dart`); `EntityTableSource.save` with its conflict check; `commitRowWithSnack`; `EntityRelationships`; `ViewLayout.board`, `groupRows`, `DatabaseController.groups`, `RowFilter`, `lib/table/filter_ops.dart`; `RecordCard`, `LibraryFilterChip`; the drag pattern of `GitHubProjectBoard`; `test/w55/desktop_render_test.dart`; frames `db_board_*`, `db_people_grid_desktop_*`; `tool/wave_loop.sh`, `tool/w55_gate.sh` and `tool/w55_tick.sh` (copied to `w56`).

## Steps

### Step 0: hot-fix release 0.29.1, on branch `w55-databases`

| id | what | worker | gate |
|---|---|---|---|
| H1 | Log every issue found while planning as `- [ ]` lines: W55.T120, W55.T121, and for phase 2: rename leaves `[[Old]]` and plain-title `part_of` untouched; merge would leave `[[id|…]]` dangling; entity cells split on ", "; "Open database" from "Contains N" lists fewer rows than the chip counts; `NotePickerSheet` hint text and create row | Claude | lines exist |
| H2 | W55.T120: `test/native_libs_fresh_test.dart` returns early when `CI` is set (on CI file times mean nothing; the release jobs run `tool/assert_source_built.sh`) | luna | test passes with `CI=true` and still guards without it |
| H3 | W55.T121 test: a note whose `part_of` holds an id shows the parent's title in the Part of cell; an unresolved value is shown as it is (`test/w50/entity_table_source_test.dart`) | luna | fails first |
| H3b | Fix in `lib/table/entity_table_source.dart:129`: ids to titles through the index notes; the row filter keeps raw values | Sonnet | app gate |
| H4 | Real-data check without the UI: opt-in test over the vault copy `~/.tylog/backups/w55-mac-check/vault`, no Part of cell is a resolvable id | Claude | 0 raw ids |
| H5 | Gates, changelog `0.29.1+188`, `pubspec.yaml` to `0.29.1+187`, push (with the waiting A24 record commit), CI green, `make release`, release run green, Mac indexer checked, A24 updated in place | Claude | release published |

Limit kept until 2a: a parent title with ", " in it splits into two pills.

### Step 1: open phase 2
Wave 56 in the activity plan (decisions, task lines, "later" lines); spec `docs/superpowers/specs/2026-12-02-databases-phase2-design.md` from this file; branch `w56-relations`; `docs/plans/w56/` with `tasks.tsv`, briefs, `pitfalls.md` (phase 1 list plus the table above); `tool/w56_gate.sh`, `tool/w56_tick.sh`, `tool/w56_preflight.sh`; memory notes updated (executor mix confirmed again by the user, task size, preflight).

### Release 2a: relations (0.30.0)

Each numbered row is a pair: `W56.n` test by luna, `W56.nb` code by the worker named. `[free]` starts before the frames are approved.

Group 1, core link form `[free]` (lane C):
| id | what | file | code by |
|---|---|---|---|
| 1 | `entityLinks`: every form (`[[id|T]]`, `[[T]]`, `[[T|l]]`, plain, bare id, several in one text, titles with a comma or `|`) | `core/table/cell_codec.dart` | terra |
| 2 | `entityLinkText` label cleaning and `entityDisplay` | same | terra |
| 3 | `cellText(..., resolve:)` keeps links with the live title; `storedValue` writes `[[id|Title]]`, one or list, empty removes | same | terra |
| 4 | A written link compiles with Typst, scans to the id as outgoing link, survives the page formatter | `test/w56/entity_link_compile_test.dart` | Sonnet, only if red |
| 5 | Sort and text filters on the display text | `core/table/table_query.dart`, `column_types.dart` | terra |
| 6 | `groupRows` for link fields: key is the id, name the title, several links in several groups | `core/table/table_query.dart` | terra |
| 7 | Operator `linksTo`, JSON round trip, label | `core/table/table_query.dart`, `lib/table/filter_ops.dart` | terra |

Group 2, source and Part of `[free]` (lane A):
| id | what | file | code by |
|---|---|---|---|
| 8 | Links normalised at load through one resolver closure | `lib/table/entity_table_source.dart`, `lib/app_mobile.dart` | Sonnet |
| 9 | Save writes the link form; conflict check per cell; bytes outside the property unchanged; compiles | `entity_table_source.dart` | Sonnet |
| 10 | Part of from the header value, written as bare ids; parents from `project:` or a body line listed as not removable | same | Sonnet |
| 11 | Part of row filter through the resolver: the table lists what "Contains N" counts | same | Sonnet |

Group 3, rename, merge, incoming `[free]` (core rows lane C, app rows lane A):
| id | what | file | code by |
|---|---|---|---|
| 12 | `retargetLinks(source, map, plainKeys)`: wiki targets in header and body, plain values, code spans and comments untouched | `core/scanner/link_retarget.dart` | terra |
| 13 | Rename: referrers by wiki title and by plain-title `part_of` rewritten, id form untouched, compiles | `lib/workspace_note_rename.dart` | Sonnet |
| 14 | Merge: removed id retargeted (bare and inside `[[id|…]]`), no self-parent, guard sees `[[id` | `lib/workspace_note_merge.dart` | Sonnet |
| 15 | `incomingRelations(index, note, ontology)` by kind and field, two fields of one kind kept apart | `core/ontology.dart` | terra |

Group 4, riders `[free]`:
| id | what | file | code by |
|---|---|---|---|
| 16 | `citekey` in `donorSafeProperties` (W55.T19); vault audit rerun by Claude | `core/index_donor.dart` | terra |
| 17 | W55.T118: reproduce the code-signing kill, then `install-indexer` compiles to a new file and moves it over; install run twice | `Makefile` | Claude |
| 18 | CSV relation cells edit as text in the cell and the sheet (W55.T96) | `cell_editor.dart`, `table_grid.dart`, `property_field.dart` | Sonnet |

Group 5, frames `[free]` (lane B):
| id | what | worker |
|---|---|---|
| 19 | Frames, fake data, light and dark: relation picker as phone sheet and desktop popover; record sheet and side panel with removable relation pills and "+ add"; entity page with reverse chips and list sheet, including two fields of one kind pointing at one note | Sonnet frames lane |
| 20 | The user approves the frames; changes go back to 19 | Claude with the user |

Group 6, picker (after 20):
| id | what | file | code by |
|---|---|---|---|
| 21 | Picker sheet: create row returns the typed text; neutral hint; old callers unchanged | `lib/widgets/note_picker_sheet.dart` | Sonnet |
| 22 | Popover form anchored at a cell on wide screens | same | Sonnet |
| 23 | `pickRelation`: range by `isA`, any entity kind without range, existing same-title note first, create writes a note of the range kind | new `lib/table/relation_picker.dart`, `magic_flow.dart` | Sonnet |

Group 7, fields and grid (after 23):
| id | what | file | code by |
|---|---|---|---|
| 24 | `PropertyField` link pills: live title, remove control, "+ add" callback; read-only and locked unchanged | `lib/widgets/ds/property_field.dart` | Sonnet |
| 25 | Record sheet and side panel: one replaces, several add; commit, Undo | `record_properties.dart`, `record_peek.dart` | Sonnet |
| 26 | Entity page header uses the same codec and picker | `lib/widgets/entity_header.dart` | Sonnet |
| 27 | Grid: link pills with titles; mouse click on a link cell opens the popover; touch opens the record | `table_grid.dart`, `database_screen.dart` | Sonnet |
| 28 | Part of in sheet, panel and grid through the picker; fixed parents without remove | `record_properties.dart`, `database_screen.dart` | Sonnet |
| D1 | Device pass on the A24 and P30 test packages with a fake vault, right after 25b | | Claude |

Group 8, reverse side (after 15, 20):
| id | what | file | code by |
|---|---|---|---|
| 29 | Reverse chips ("People · 12"; "People (Employer) · 3" when two fields point here), list sheet, memoised | `lib/widgets/entity_relationships.dart` | Sonnet |
| 30 | "Open database" with the unsaved `linksTo` preset; screen keyed by target | `lib/app_mobile.dart`, `database_screen.dart` | Sonnet |

Group 9, phase end:
| id | what | worker |
|---|---|---|
| 31 | Render pictures of each framed 2a screen (steps added to the render test) | Sonnet |
| 32 | Compare pictures with frames; every difference a `- [ ]` line, fixed or accepted by the user | Claude |
| 33 | Typed-edit check on the vault copy extended with link writes (pair) | luna, Sonnet |
| 34 | Gates, mixed-version check with the 0.29.0 core, second device pass, Mac build on a vault copy, changelog (Haiku draft), handoff. Release only when asked | Claude |

### Release 2b: Board, quick filters, desktop header (0.31.0)

Group 10, core and model `[free]`:
| id | what | file | code by |
|---|---|---|---|
| 40 | `groupRows` with every option as a column, "No value" last | `core/table/table_query.dart` | terra |
| 41 | `movedCell(text, column, fromKey, toKey)` for select, multi-select, link, checkbox, text | same | terra |
| 42 | "Modified" column from `modifiedMillis`, hidden by default | `lib/table/entity_table_source.dart` | Sonnet |
| 43 | `quickFilters(data, now)`: Recent and "No <field>" with counts; fields with no gaps left out | new `lib/table/quick_filters.dart` | Sonnet |

Group 11, frames:
| id | what | worker |
|---|---|---|
| 44 | Redraw the Board and desktop frames where today's decisions change them: automatic chips with counts, a card being dragged, a read-only board, a board with no group field | Sonnet frames lane |
| 45 | The user approves | Claude with the user |

Group 12, screen (after 45):
| id | what | file | code by |
|---|---|---|---|
| 46 | Layout state as `ViewLayout`; switch with three segments; Display sheet and saved views keep `board` | `database_screen.dart`, `display_sheet.dart` | Sonnet |
| 47 | Wide header as in frame `db_people_grid_desktop`: switch left, Row height and a filled New in the header row; the phone keeps the floating New (W55.T115) | `database_screen.dart` | Sonnet |
| 48 | Quick-filter chip row before the saved views; a tap writes no view file | `database_screen.dart` | Sonnet |

Group 13, board (after 46):
| id | what | file | code by |
|---|---|---|---|
| 49 | Board: 260 wide columns in one horizontal scroll, count badge, `RecordCard` cards, tap opens the record, empty state without a group field | new `lib/table/database_board.dart` | Sonnet |
| 50 | Long-press drag and drop through `commitRow`; rollback and message on refusal; no drop while busy; no drag where the field is not editable | same | Sonnet |
| 51 | Edge auto-scroll while dragging (new code) | same | Sonnet |
| 52 | Display sheet: Group by wording for Board and Table | `display_sheet.dart` | Sonnet |
| D2 | Device pass right after 50b | | Claude |

Group 14, phase end: 53 render pictures (Sonnet), 54 compare with frames (Claude), 55 gates, device pass, Mac build, changelog, handoff; release only when asked (Claude).

### Not in phase 2 (each gets a plan line in Wave 56 "later")
Rows grouped inside the table grid; bulk selection and edit (phase 3); gallery, calendar, Atlas hand-off, embedded views (phase 4); complex Typst tables (W55.T5); full design pipeline (W55.F1); one file form for Part of and other links (scanner change and index bump); links to external `olt:` entities; choosing which quick-filter chips show.

## Risks to settle early

1. A link written as a plain title or bare id is invisible to backlinks, so the reverse chips miss it. Row 15 counts such values in link fields of the real index; if any, `incomingRelations` also scans notes of kinds whose class has a link field.
2. "Recent" rests on a file time that is local to each device. Row 42 checks the values on the A24 after a sync; if a sync makes everything "recent", the chip is dropped or moved to a header date and the user is told.
3. The page formatter turns `[[x]]` into `ref-note` (`core/page_format.dart:338`); row 4 proves a header link survives it.
4. A device still on 0.29.x shows new links as raw ids (read-only), drops a saved "links to" condition on its next view save, and its merge leaves `[[id|…]]` links dangling. All devices are updated at each release; the changelog says so.
5. The cause of W55.T118 is unproven; row 17 reproduces before fixing.
6. terra passed 2 of 2 core rows in phase 1, a small sample; a failed row costs about 2 minutes and goes to Sonnet.

## Verification

- Per pair: the test fails before the change (gate `tf`) and passes after; every writer is checked by compiling the written note with Typst (`test/w48/typst_compile.dart`), never by parsing.
- Link form: a test writes a link through the table, the sheet and the picker's create row, then proves the file holds `"[[id|Title]]"`, every byte outside that property is unchanged, the target's page lists the source under the right chip, and backlinks see the link with index version 27 unchanged.
- Rename and merge: tests on notes holding id-form, title-form and plain-title links; after the change every link resolves and unrelated bytes are unchanged.
- Mixed versions: the 0.29.0 core kept in the scratchpad reads a note written by the new code without changing it.
- Phase gates: `flutter analyze` clean; `flutter test -j 4` (baseline 2,941 pass); core `dart test` (baseline 932); typed-edit check on the vault copy (baseline 426 edits, 0 failures); `make test-typst`; cargo tests; `uv run --with pytest pytest tool -q`; vault audit after any change under `packages/`; `test/design_tokens_test.dart`.
- Looks: rendered pictures per framed screen compared with the frames; device pass on the `.profiletest` package only (A24 and P30; `firstInstallTime` of the real app unchanged); Mac build on a vault copy with `CFFIXED_USER_HOME`.
- Trace: `tool/w56_preflight.sh` clean before every loop start; after each group `tasks.tsv`, the run log, the plan ticks and the commits agree (`tool/wave_status.sh 56`).
- CI on Linux green after every group and before any tag.

## Findings (2026-12-02)

- Real vault (index 27, 11,285 notes): `part_of` holds ids (243 values) or plain titles (111); 353 notes have a parent and for 90 of them it comes from `project:` or a body line, not the header; only 6 header values have the form `[[…]]`; 340 titles are shared by several notes; 1,053 titles contain a comma, 406 a `|`.
- `storedValue` writes `"[[Title]]"` and splits on ", " (`table/cell_codec.dart:23`). Rename rewrites only `#tylog.ref-note` arguments (`lib/workspace_note_rename.dart:177`). Merge throws only when the removed id remains as a whole quoted string (`lib/workspace_note_merge.dart:175`).
- The core ontology declares only `part_of` as a link field; other link fields come from the user's ontology file through the add-field dialog.
- `EntityBoard` is tied to tasks; no board auto-scrolls at the edges. The database header has no quick-filter row; its chips are saved views only (`database_screen.dart:472`).
- CI: three different tests failed on Linux on release day; two gave unawaited real IO a fixed wait (fixed), the third is W55.T120.
- Research: Notion relations are stored by page id, can be limited to one page and shown on the other database; Notion boards group by a property, can hide empty groups and have sub-groups; Obsidian Bases lists backlinks through `file.backlinks` and warns it is slow. Sources: https://www.notion.com/help/relations-and-rollups , https://www.notion.com/help/boards , https://www.notion.com/help/views-filters-and-sorts , https://obsidian.md/help/bases/syntax . Not verified: Notion's "create page" row in the relation picker, board dragging in Notion's phone app, whether Obsidian rewrites links in properties on rename.
