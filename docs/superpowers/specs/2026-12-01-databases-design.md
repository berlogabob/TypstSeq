# Databases: every kind as a Notion-style table

Date: 2026-12-01. Status: approved in conversation (plan approved 2026-12-01).
Plan (decisions, design, findings, sources): `~/.claude/plans/pasted-content-id-41af-table-snazzy-hopper-of-0f8a3e28-9fcb-4187-a1cd-018304778715.md` (cited below as "plan:LINE").
Research: `docs/research-table-views-ux.md` (section "2026-12-01 addendum: databases over notes").
Tracking: `docs/plans/activity-plan.md`, section "## Wave 55" (issues W55.T1-T14, tasks W55.11-48).
Earlier spec: `docs/superpowers/specs/2026-11-30-table-view-design.md`.

Citations: `file:line` were opened on branch `w55-databases` (head f83f8bf1). Lines marked "plan" come from the approved plan and were spot-checked; the ones that did not match are listed under "Deviations found" in section 6.

## 2. Intent
The user, 2026-12-01, on 0.28.1: "table are strange, not showing all data. in journal tab i cant do anything with table ( maby its ok, journal page for reading, but its goot to have option to "go to the page and edit" or what, no need to redo it now, only check how is build and behaivor. lets focus on tables now. lets maximise "steel look on notion" basicly notion as data base, and we need data base for our archive - atlas - onthology. all entities. notion way good for easy manipulation of this data. les focus and investigate this. lets do web research. and go step by step with desigions before code. dont use ponytail for now. and we defenetly need UXUI redisign to fit better. so lets be creative." (`docs/plans/activity-plan.md:1628`)

Wanted: every kind of note (article, screenshot, paper, person, organization, place, note, and the rest) opens as a database. Columns come from the ontology, values stay in the note headers, and the phone shows property cards where the desktop shows a grid. The user fills empty fields, slices and saves views, and later links records and changes many at once. Why: the archive, atlas and ontology hold thousands of notes (11,281 in the real vault, plan:121) and today the only table is a row list that hides columns and cuts lines.

## 3. Goals, non-goals, anti-goals

### Goals for phase 1 (P1: see and fill)
- Each kind with a table is a database automatically; an "All entities" table with shared columns (D2).
- Phone opens property cards (labelled, wrapped, "+ add" on empty fields); Table and Board are other views; desktop opens the grid (D4).
- Peek to edit: row tap opens a sheet with typed fields, saves on close, Undo; desktop edits a cell in place; no Edit switch (D3).
- Typed, atomic writes: one `mutateNote` per row, every changed cell checked inside it, numbers and booleans stay what they are (K1, K4).
- Lock by field: machine-owned fields greyed, user fields editable in every database, pack and mount rows locked whole (D12, C2).
- Filter, sort, group and saved views per kind (view files in `_system/databases/`).
- Add a field from the table; it is defined in the vault ontology (D6).
- One typed table interface for CSV files, inline note tables and kinds (D5); old row list and Edit switch deleted at the end of P1.
- Small fixes: Journal table tap opens the day page; inline table wraps (W55.T8, T3).

### Non-goals for phase 1
- P2: relation fields with a picker, the reverse side on the page, rename keeping `[[links]]` in headers correct, board over notes.
- P3: bulk select, bulk edit, merge, bulk undo.
- P4: gallery, calendar, the same selection in the Atlas, a saved view embedded in a note that prints as a Typst table.
- Always out: formulas, rollups, merged cells, custom filtered databases beyond the saved-view format (plan:15, plan:56).
- A formatted `#table` with colspan/rowspan or `table.footer` stays a "Custom Typst" chip (W55.T5).

### Anti-goals (a failure even if it works)
- Any write that changes bytes outside the edited property.
- A silent type change, such as a number written as a quoted string (today: `lib/table/entity_table_source.dart:149` goes through `replaceNoteProperty` with a string).
- A table that deletes a note (C5).
- The table writing machine-owned fields, or pack and mount rows.
- A secret-looking key (`pswrd*`, `password`, `login*`, `token`, `secret`, `api_key`) shown as a column (C3).
- A second scroll region on a screen (`docs/design-system.md`; the 11-30 spec already forbids it).
- CSV contents entering the search index (carried from the 11-30 spec).
- View files rewritten on every sort, so sync loses one device's views (K8).

## 4. Constraints
- Phone first, 360-400 dp wide (A24, P30); macOS and Windows too.
- The vault syncs through Nextcloud: a file can change under an open table, and `_system/` files have no undo snapshot on sync (plan:41).
- Disk is tight: one Flutter tree, no second Flutter gate at once, `tool/disk_guard.sh` exits 1 below 15 GB (`tool/disk_guard.sh`, `tool/w55_gate.sh`, plan:87).
- Note writes are surgical and must compile with Typst (`test/w48/typst_compile.dart`); parse-only tests are not enough.
- Design-system rules: new components live in `lib/widgets/ds/`, are exported from `ds.dart`, and are documented in `docs/design-system.md`; `test/design_tokens_test.dart` checks both (`docs/design-system.md:1-12`).
- Real-device checks only on `org.tylog.tylog.profiletest` (`AGENTS.md`).

## 5. Approaches considered
These are the three ways shown to the user on 2026-12-01, and the fourth idea that was set aside.

1. Restyle what exists. Keep the text matrix (`TableData.rows` is `List<List<String>>`) and put new cards and a new grid on top. Fastest first result. Rejected: relations, typed fields, groups and bulk edits would become text conventions inside strings, and list properties such as `part_of` stay awkward.
2. One typed table interface, one new UI for everything (chosen by the user, D5). CSV files, inline note tables and kinds are three adapters behind one interface; cards, grid, peek sheet, filter bar and saved views are built once and all three get them. It fits the project rule "one primitive, many consumers"; boards and the Atlas can read the same saved views later.
3. Separate engines. A new typed database screen for kinds only; CSV and note tables keep the old screen with a light restyle. Less risk for CSV. Rejected: two table UIs to maintain, and the table the user called strange stays for files.
4. Set aside: the database as a Typst block inside a note. View settings would rewrite notes on every sort (sync churn). Kept as a later layer (P4): a note embeds a saved view by name and prints it as a real Typst table.

Also rejected earlier, in the 2026-11-30 spec and still valid: a separate store (SQLite) that holds the data and exports back. Two copies, and the store does not sync; notes stay the only source of truth.

K1 refinement of approach 1: cells keep exact text; the type lives on the column; a codec converts at the storage edge (number, boolean, list, `[[link]]`). Verified: `TableData.rows` is `List<List<String>>`; CSV writes splice raw row spans (plan:34).

## 6. Decisions

### User decisions D1-D12 (as chosen, plan:13-22)
- D1 Jobs, all four: fill empty fields, slice and save views, link records, bulk changes.
- D2 Every kind is a database automatically; an "All entities" table with shared columns; custom filtered databases later on the same format.
- D3 Peek to edit: phone row tap opens a sheet with typed fields, saves on close, Undo; desktop click-a-cell edits in place. No Edit switch.
- D4 Phone opens property cards; Table and Board are other views; desktop opens the grid.
- D5 One typed table interface for CSV files, inline note tables and kinds; UI built once.
- D6 A new field is defined in the vault's ontology document.
- D8 Entry from the Library > Notes kind chip (replaces the "Table" button) and the entity page "Contains"; Library layout unchanged until the app reorganisation.
- D11 Mockups in FigCraft as for FlowGroove, scope "database mockups": about 8 frames, light and dark, key phone screen in two styles; code follows approved frames.
- D12 Lock by field: machine-written fields greyed, user fields editable in every database including articles, screenshots and papers; pack and mount rows fully locked; the ontology marks which fields are machine-owned.

### Claude's calls C1-C7 (plan:24-30)
- C1 Phases P1 see and fill; P2 relations, reverse side, board; P3 bulk; P4 gallery, calendar, Atlas hand-off, embedded view printed as a Typst table.
- C2 A row is fully locked when its path is under `ext/`, is listed in an installed pack record (`_system/modules/<id>.json` `files` map; path helper `packages/tylog_core/lib/src/module_pack.dart:131`), or carries `source: openlabtwin`. Locked means greyed cells and a lock mark, not a failed save.
- C3 Secret-looking keys never become automatic columns.
- C4 `daily` is not a database; `note` is ("Notes").
- C5 The table never deletes a note.
- C6 Executors are the wave's mix (plan:76-78); not a product decision.
- C7 Branch `w55-databases`; no release until P1 ends and the user asks.

### Corrections K1-K8 (plan:33-41)
- K1 Cells keep exact text; type on the column; codec at the storage edge.
- K2 A chip tap keeps filtering the Notes list (`lib/widgets/work_surface.dart:807`); the icon button `notes-kind-table` (`:829`) becomes a labelled "Open database" action.
- K3 The grid cannot wrap rows to content (`two_dimensional_scrollables` 0.5.6, `pubspec.lock:1172-1180`); grid rows get a 1, 2 or 3 line choice; cards wrap fully.
- K4 Typed writes are broken today: every value is written as a string and cell by cell (`lib/table/entity_table_source.dart:135-153`); the conflict check uses the fallback parser, which decodes lists only for `part_of` (`packages/tylog_core/lib/src/scanner/header_repair.dart:465`). P1 fixes this first.
- K5 The app holds no slot-aware ontology: `Ontology._slots` is private (`packages/tylog_core/lib/src/ontology.dart:93`); core classes cover person, organization, place, event, paper, project, website, equipment only (`ontology.dart:29-64`); `article`, `screenshot` and `note` have none.
- K6 `lib/atlas_views.dart` does not exist; `EntityBoard` (`lib/widgets/entity_board.dart:16`) groups tasks by status; `ColumnType.relation` means a CSV "Name (url)" value (`packages/tylog_core/lib/src/table/column_types.dart:10,30`), so note links get a new `entity` type.
- K7 `TableGrid` measures every cell on every build (`lib/table/table_grid.dart:39-48`); widths come from the header plus 50 sample rows, cached.
- K8 View files are written only on an explicit view change; the active view and search text stay device-local.

### Deviations found (facts that contradict or extend the plan)
- The plan lists no D7, D9 or D10 (numbering runs D6, D8, D11); the spec keeps the user's labels and invents none.
- `ColumnType` lives in `packages/tylog_core/lib/src/table/column_types.dart:10`, not `table_data.dart`; `ColumnType.entity` is added there.
- `tableReadOnlyPath` is in the core, `packages/tylog_core/lib/src/table/table_data.dart:73-76`; it also covers `projects/`, where papers and 76 notes live.
- Articles carry a user-set `relevance` property (high, medium, low; `lib/widgets/property_select_chip.dart:23`, written by `lib/app_mobile.dart:1795`, chip at `lib/widgets/work_surface.dart:1472`). The plan's findings list only `rating`.
- `source` has two meanings: pipeline domain name on articles (`~/Nextcloud/scripts/article-pipeline/src/article_pipeline/stage3_render_typst.py:246`) and an origin marker (`openlabtwin`, `lab`, `contacts`) read by `packages/tylog_core/lib/src/origin.dart:10-13`; contact import writes `source: contacts` (`packages/tylog_core/lib/src/import_contacts.dart:88`). Row lock C2 reads the second meaning.
- `source_url` is written only by the legacy Markdown renderer (`stage3_render_markdown.py:44`); the Typst renderer does not write it (`stage3_render_typst.py:243-258`).
- The donor allowlist names `citation-key` (`packages/tylog_core/lib/src/index_donor.dart:44`), while the app writes `citekey` (`lib/thesis/paper_pages.dart:79`). A paper's `citekey` is therefore absent from the donor allowlist; check whether this matters before the index bump.
- `venue`, `event_date`, `city`, `artists` and similar are screenshot-pipeline fields (`~/Nextcloud/InstantUpload/Screenshots/studio_client.py:151-152`), not person, organization or place fields.
- `peaks` in `packages/tylog_core/lib/src/scanner.dart:1011` is a file extension in a list, not a property; the audio writer is `lib/app_mobile/audio_flow.dart:200-201`.
- The article-pipeline repo is `~/Nextcloud/scripts/article-pipeline`, not under `~/Documents/GitHub`. The screenshot writer is `~/Nextcloud/InstantUpload/Screenshots/vault_writer.py`. Neither repo is pinned to the app's format (no shared contract file found).
- `design/` does not exist yet in this tree (new in W55.4).

## 7. Design

Concept: the database is a sixth reading of the thesis model (`docs/thesis/conceptual-model.md:76-84` lists five): rows are notes (archive), columns are ontology fields, saved views are anthology; the same filter later opens in the Atlas (plan:45).

### Data (pure Dart, `packages/tylog_core/lib/src/`)
- `table/table_data.dart` (additive) and `table/column_types.dart`: `ColumnType.entity`; `TableColumn{label, multiple, range}`; `TableData{rowPaths, lockedRows}` (row to reason). `TableChanges` and `TableSource` unchanged.
- `table/cell_codec.dart` (new): `cellText(stored, column)` and `storedValue(text, column, previous:)`. Writes the slot's declared type; with no slot keeps the previous form; empty removes the property. Multi-select is a Typst array of strings; several relations are an array of `"[[Name]]"`; single values are plain scalars. Reads accept both forms.
- `scanner/header_repair.dart:465`: fallback parser decodes string arrays for every key. `kVaultIndexVersion` 26 to 27 (`models.dart:570`); query version untouched. After the bump: `make install-indexer` and restart the indexer LaunchAgent. Check `migrateEntityTypeToKind` (`header_repair.dart:281-297`) for the same list-to-string flaw (W55.T12, reported by the plan agent, not verified).
- `ontology.dart`: public `slotFor(kind, key)`; slot `type` gains `boolean | url | email`; slot gains `label` and `managed: true`; `max: 1` is single select, no `max` is multi. Core classes for `article`, `screenshot`, `note`, `paper` with real fields; the managed list is fixed in section 8. `check()` and `exportDomain` learn the new types. Unknown types and keys are already ignored, so it stays backward compatible.
- Lock rules: `tableReadOnlyPath` stays for CSV files and inline tables under `articles/`, `projects/`, `screenshots/`; entity rows use C2 (row lock) and `managed` (field lock).
- `ontology_edit.dart` (new): "add field" writes `_system/settings/ontology/user.json`, merged last. It writes the class's full `fields` list (merges replace lists) and the slot with `domain: [kind]`, refuses a key that exists with another type, treats pack-defined slots as read-only except adding options, and requires lower snake case keys.
- `table/kind_columns.dart` (new): `columnsForKind(ontology, kind, notes)`: Title, class fields, Part of, Tags, Updated; extra scalar properties hidden by default; secret-looking keys excluded.
- `table/table_query.dart`: `RowFilter` (nested and/or), `SortKey` list, `queryRows`, `groupRows` (a multi-value cell falls into several groups); `visibleRows` stays as a wrapper. Typed values parsed once per load and memoised.
- `table/database_view.dart` (new): view JSON `{id, name, layout: cards|table|board, filter, sort[], group, fields[], widths{}}`. Files: `_system/databases/<kind>.views.json` and `all.views.json` (schema 1). The CSV sidecar `TableSettings` goes to version 2 with the same `views` array; version 1 reads as one default view.

### App (`lib/`)
- `table/entity_table_source.dart`: columns from `columnsForKind`, values through the codec, one `mutateNote` per row with every changed cell checked inside the transform (atomic row), `lockedRows`, `rowPaths`.
- `table/database_controller.dart` (new, no widgets): commit, conflict dialog trigger, undo, query memo; logic moves out of `table/table_screen.dart` (plan:61 gives ranges 88-207 and 597-628).
- `table/database_screen.dart` (new): app bar (kind icon, label, count, search), view switcher, quick-filter chips, body cards, grid or board, "+ New". One scrollable per screen.
- `table/table_grid.dart`: pinned header and first column kept; cached widths; pills; greyed locked rows; row height 1, 2 or 3 lines; desktop in-place edit through an overlay `PropertyField`.
- Entry: `lib/widgets/work_surface.dart:827` and `_openEntityKindTable` (`lib/app_mobile.dart:2174`, called at `:2760` and `:3213`); entity page "Contains" in `lib/widgets/entity_relationships.dart`.
- Small fixes: Journal table tap opens the day page (a `#table(` tap reaches `TyLogReadView`, `lib/widgets/journal_feed.dart:364`, and `onOpenPath(day.path)` is used at `:308`; `_handleAtomSource` has no table branch, `lib/app_mobile/navigation_flow.dart:86`); inline table wraps (`lib/rich_editor/editor_widgets.dart:2336-2339` has a horizontal scroll and `IntrinsicColumnWidth`; use weighted `FlexColumnWidth`).
- P1 end: CSV and inline note tables switch to the new screen; old row list and Edit switch deleted.

### Design-system components (`lib/widgets/ds/`, exported from `ds.dart`, documented in `docs/design-system.md`)
- `PropertyPill`; `PropertyField` (typed editor, "+ add" when empty; extracted from `lib/table/row_page.dart:130-267`, plan:62); `RecordCard`; `RecordProperties` (peek sheet through `showAppSheet`, desktop side panel, later the property rows of `lib/widgets/entity_header.dart`); `DisplaySheet` (layout, fields, filter, sort, group, save as view).
- W55.P3 in the activity plan: the `design` worktree branch holds 24 uncommitted design-system fixes; the user decides before W55.33.

### Lock rules
1. Row lock (C2): `ext/` path, listed in an installed pack record, or `source: openlabtwin`. Greyed cells and a lock mark; edits are not offered.
2. Field lock (D12): a slot with `managed: true` is greyed in every row of that kind; the table never writes it.
3. Everything else is editable, including articles, screenshots and papers.
4. CSV files and inline tables under `articles/`, `projects/`, `screenshots/` keep the folder rule (`table_data.dart:73-76`).
5. A refused write shows the cell greyed, not an error.

### Saved views
- Files: `_system/databases/<kind>.views.json`, `all.views.json`, schema 1. A file is written only when the user changes a view explicitly (create, rename, edit, delete), never on each sort (K8).
- The active view and the search text are device-local (not synced).
- A concurrent edit of one view file from two devices ends in a "diverged" conflict and one side is lost (K8); the spec accepts this because views are written rarely.

### Mockups (FigCraft, `design/figcraft/`, new)
- Port `build.py`, `SPEC.md`, `fc_commands.json`, `contrast.py`, `icons.txt`, `examples/` from `~/Documents/GitHub/flutter_repsync_app/design/figcraft/`; collection `TyLog`, document "TyLog Screens", phone 360x800, desktop 1280x800, pages Databases / Sheets & Dialogs / Components / Foundations (plan:68-69).
- Tokens: `tool/export_design_tokens_test.dart` writes `design/tokens/tokens.json` from Dart (Dart stays the source).
- FigCraft 0.18.1 with `FIGCRAFT_PORT=47322`; never run `setup` or `all` while the FlowGroove document is active (plan:71).
- Frames, fake data only, light and dark: people cards (TyLog-native and Notion-like), peek sheet, Display sheet, desktop grid with side peek, board by organization, add-field dialog, bulk bar, papers cards, locked rows, inline table in a note (plan:72). The user approves frames and picks the style before UI tasks W55.33+.

## 8. Managed fields table

Rule: a property the app's own UI lets the user change is not managed (plan:22 and the research brief). "managed" is the proposed `managed: true` flag. "pipeline" is the article-pipeline repo at `~/Nextcloud/scripts/article-pipeline/src/article_pipeline/`; "shot pipeline" is `~/Nextcloud/InstantUpload/Screenshots/`.

| kind | key | who writes it | managed | evidence |
|---|---|---|---|---|
| article | status | pipeline sets `unread`; user changes it in the Library chip; app sets `read` on finishing | no | `stage3_render_typst.py:243`; `lib/app_mobile.dart:1792`; `lib/widgets/work_surface.dart:903,1462`; `lib/widgets/property_select_chip.dart:7`; `lib/app_mobile/reading_flow.dart:66` |
| article | rating | user | no | `lib/app_mobile/reading_flow.dart:181` |
| article | relevance | user | no | `lib/app_mobile.dart:1795`; `lib/widgets/work_surface.dart:1472` |
| article | finished | app, automatically when reading completes; no edit UI found | unknown | `lib/app_mobile/reading_flow.dart:66` |
| article | url | pipeline | yes | `stage3_render_typst.py:245` |
| article | source | pipeline (domain or `youtube`) | yes | `stage3_render_typst.py:246` |
| article | source_url | legacy Markdown renderer only | yes | `stage3_render_markdown.py:44` |
| article | author | pipeline | yes | `stage3_render_typst.py:247` |
| article | processed | pipeline (date) | yes | `stage3_render_typst.py:244` |
| article | import_format | pipeline `url`; Markdown import | yes | `stage3_render_typst.py:248`; `lib/markdown_article_import.dart:134` |
| article | import_source_name, import_sha256 | Markdown import | yes | `lib/markdown_article_import.dart:135-136`; reserved meaning `docs/audits/2026-10-08-rules-compliance.md:55` |
| article, note | import_source_path | vault import | yes | `lib/app_mobile/vault_import_flow.dart:442-444` |
| article | llm_provider, llm_model | pipeline | yes | `stage3_render_typst.py:251,253`; read at `lib/app_mobile.dart:283` |
| article | extraction | pipeline (`metadata-only`) | yes | `stage3_render_typst.py:258` |
| article | share_url | no writer found; only in the donor allowlist | unknown | `packages/tylog_core/lib/src/index_donor.dart:54` |
| screenshot | status | shot pipeline sets `inbox`; user changes it | no | `vault_writer.py:195`; `lib/widgets/property_select_chip.dart:131`; `lib/widgets/work_surface.dart:1462` |
| screenshot | relevance | user | no | `lib/widgets/work_surface.dart:1472` |
| screenshot | source_app, keywords, captured_at, original | shot pipeline at capture | yes | `vault_writer.py:195-197` |
| screenshot | duplicates | shot pipeline (appended later) | yes | `vault_writer.py:197,227-235` |
| screenshot | category, secondary, tag_candidates, entity_links | shot pipeline; rewritten on reprocess | yes (see question 2) | `vault_writer.py:142,163` |
| screenshot | artists, venue, event_date, city, place_name, cuisine, dish, brand, product, price, place, country | shot pipeline | yes | `studio_client.py:151-152`; `vault_writer.py:142` |
| paper | citekey, doi, year, authors | app, once, from the bibliography entry | yes for citekey and doi; year and authors unknown (question 1) | `lib/thesis/paper_pages.dart:79-82` |
| paper | pdf-primary | app, after the user picks the page for a PDF | no | `lib/app_mobile/settings_flow.dart:486`; read at `lib/pdf/paper_link.dart:19` |
| audio | duration_ms, peaks | app recorder | yes | `lib/app_mobile/audio_flow.dart:200-201` |
| note | part_of | user (entity dialog, page header) | no (relation, P2) | `lib/app_mobile/magic_flow.dart:343` |
| note | type, status | no writer found in the app; `type` on kind `note` is a legacy shape the header repair rewrites; PT-course fields come from a pack | unknown | `packages/tylog_core/lib/src/scanner/header_repair.dart:281-297`; plan:128 |
| person | email, link | user (new-entity dialog); contact import seeds `email` | no | `lib/entity_kinds.dart:67,69`; `packages/tylog_core/lib/src/import_contacts.dart:86` |
| person | org | contact import; no edit UI found | unknown | `packages/tylog_core/lib/src/import_contacts.dart:87` |
| person | source (`contacts`) | contact import | yes | `packages/tylog_core/lib/src/import_contacts.dart:88` |
| organization | email, address, link | user | no | `packages/tylog_core/lib/src/ontology.dart:35-38`; `lib/entity_kinds.dart:67-69` |
| place | address, link | user | no | `packages/tylog_core/lib/src/ontology.dart:40-43`; `lib/entity_kinds.dart:68-69` |
| storage, room, lab | part_of, code, tier, source, evidence | OpenLabTwin pack; whole row locked by C2 | yes (row lock) | real-vault note `projects/iade-techlab/olt-place-268.typ` header; `lib/olt/olt_cache.dart:225` |

Not evidenced for the eight asked kinds: person, organization and place have almost no properties in the vault (plan:130), so beyond the rows above nothing else is classified.

## 9. Phases and phase-1 task order

- P1 see and fill: everything in the section 3 goals.
- P2 relations and board: entity fields with a picker, reverse side on the page, rename keeps `[[links]]` in headers correct, board over notes (new code).
- P3 bulk: select, edit, merge, undo.
- P4 gallery, calendar, Atlas hand-off, embedded view printed as a Typst table.

Phase-1 order, each item a test task then an implement task (`docs/plans/activity-plan.md`, Wave 55):
1. W55.11/12 Journal table tap.
2. W55.13/14 inline table wrap.
3. W55.15/16 cell codec.
4. W55.17/18 fallback list decoding and index 27 (then `make install-indexer`).
5. W55.19/20 ontology API, new slot types, `user.json` last.
6. W55.21/22 `columnsForKind` and secret-key check.
7. W55.23/24 query engine.
8. W55.25/26 view JSON and sidecar v1 to v2.
9. W55.27/28 typed `EntityTableSource` (atomic rows, locked rows, row paths).
10. W55.29/30 view store.
11. W55.31/32 `DatabaseController`.
12. W55.33/34 `PropertyField`, `PropertyPill` (after the user approves frames, W55.6).
13. W55.35/36 peek sheet with Undo and Open page.
14. W55.37/38 cards and screen shell.
15. W55.39/40 grid upgrade with a 5,000-row build-time test.
16. W55.41/42 filter, sort, group and saved views.
17. W55.43/44 entry points.
18. W55.45/46 add field (core and UI).
19. W55.47/48 CSV and note tables on the new screen; old list and Edit switch removed.
Then W55.R1 review and gates. Before this order: W55.3 token export, W55.4 FigCraft port, W55.5 frames, W55.6 user approval.

## 10. Verification (plan:107-117)
- Mockups: `build.py check` and `dryrun` pass offline; a PNG per frame in both themes; contrast check; user approval recorded in the activity plan.
- Per task: its test fails before the change and passes after; writers are checked by compiling with Typst (`test/w48/typst_compile.dart`).
- Phase gates: `flutter analyze` clean; `flutter test -j 4` (baseline 2,571); core tests (baseline 838); `AUDIT_VAULT` identity 0 and edit-safety 111; `test/design_tokens_test.dart`, `test/ds_components_test.dart`, `test/contrast_test.dart`.
- Header safety: typed edits on a vault copy diffed against the original; `metadata_audit` ontology-problem count must not rise.
- Field lock: a test writes `status` on an article copy and proves every byte outside that property is unchanged; a write to `url` and to a pack row is refused with the cell shown greyed.
- Speed: 5,000-row widget test; trace of the Articles database on the P30 `.profiletest` profile build (never `org.tylog.tylog`; `firstInstallTime` unchanged before and after).
- Journal: `test/journal_feed_test.dart` gains a table-tap case. Inline wrap: `test/w53/inline_display_table_test.dart`.
- Expected to change in P1: `test/w50/entity_table_source_test.dart`, `test/w50/entity_table_entry_test.dart`; at task 19: `test/w49/table_edit`, `table_rows`, `table_e2e`, `table_ui_labels`, `row_page`, `table_screen`, `table_grid`. Must pass untouched: `packages/tylog_core/test/table/*`, `test/w52/*`.
- After the index bump: `make install-indexer`; check `_index/index.json` version on the Mac.

## 11. Left to the builder
Exact card layout and typography inside the approved frames; icons; which fields show on a card by default (Title plus the first class fields); column order in a new kind's table; debounce for search; wording of lock marks and of the "Open database" label; how many sample rows beyond 50 are worth measuring for width; the storage format of a secret-key check (a list in code is enough).

## 11b. Calls made after the builder check (Claude's, the user can override)
A fresh reader was asked what a builder would still have to guess (2026-12-01). Seven questions came back; none needs the user before work continues.
1. **What waits for the frames.** The data layer is built before the user approves frames: tasks W55.11-32 (small fixes, model, codec, parser, ontology, columns, query, views, typed source, view store, controller). No provisional UI is built. UI tasks W55.33-48 start only after W55.6. If approval is late, work continues on P2 preparation, not on UI.
2. **"All entities"** holds every note whose kind is an entity kind: not `daily`, `note`, `article`, `screenshot`, `audio`, `typst-file`, `chapter`, `idea`, `research`. About 300 rows in the real vault today. Shared columns: Title, Kind, Part of, Tags, Updated. Articles, screenshots and notes are their own databases.
3. **Relation cells in P1** are read-only pills (`part_of` and any `entity` slot). The picker and the reverse side are P2. A text property that merely holds a name (person `org` from contact import) stays an editable text field. Nobody types `[[Name]]` by hand in a cell.
4. **Types of the new core slots.** A core slot declares the type its value has on disk today, so no edit changes a value's type silently. Dates kept as ISO strings are `date`. Numbers kept as quoted strings stay `string` until a migration task says otherwise.

   | kind | key | type | options | managed |
   |---|---|---|---|---|
   | article | status | string, `max: 1` | unread, skimmed, read, extracted, cited (`lib/widgets/property_select_chip.dart:7`); other stored values are kept and shown as they are | no |
   | article | relevance | string, `max: 1` | high, medium, low (`property_select_chip.dart:23`) | no |
   | article | rating | string | none (written as text, `lib/app_mobile/reading_flow.dart:181`) | no |
   | article | finished | date | | no |
   | article | processed | date | | yes |
   | article | url, source_url | url | | yes |
   | article | source, author, llm_provider, llm_model, extraction | string | | yes |
   | screenshot | status | string, `max: 1` | inbox, kept, acted, archived (`property_select_chip.dart:131`) | no |
   | screenshot | relevance | string, `max: 1` | high, medium, low | no |
   | screenshot | captured_at, source_app, original | string | | yes |
   | screenshot | keywords, duplicates, secondary, tag_candidates, artists | string, no `max` (list) | | yes |
   | screenshot | category, city, venue, event_date and the other pipeline fields in section 8 | string | | yes |
   | paper | citekey, doi | string | | yes |
   | paper | year, authors | string | | no (open question 1) |
   | audio | duration_ms | number | | yes |
   | every kind | import_format, import_source_name, import_source_path, import_sha256 | string | | yes |
   | every kind | source | string | | yes |
5. **Fields marked unknown in section 8** are not declared as slots: they stay ordinary properties, hidden by default, editable when shown (`share_url`, person `org`, note `type` and `status`).
6. **Row locks** are computed once per database load from the installed pack records and refreshed on reload. A file that sync changes under an open table is caught by the per-row conflict check on save, as today.
8. **Per-kind slots and option lists** (found while briefing the ontology tasks). A slot name has one definition for all kinds, but article and screenshot need different `status` options. A slot may therefore be overridden for one kind with a dotted name (`article.status`), which `slotFor(kind, key)` checks first. Choices offered in the UI go in a new `options` list, which is not enforced; `values` stays the enforced list checked by `check()`. Legacy stored values (`processed`, `reading`, `summarized`) therefore stay valid.
7. **One index bump.** `kVaultIndexVersion` goes to 27 once, in W55.18b. The `citekey` / `citation-key` mismatch is in `donorSafeProperties` (`packages/tylog_core/lib/src/index_donor.dart:36-58`), the list of properties that may be published to peers; it does not touch the index version and is logged as its own issue.

## 12. Open questions for the user
1. Papers: `year` and `authors` are written once from the bibliography, with no edit UI found (`lib/thesis/paper_pages.dart:79-82`). Lock them like `citekey` and `doi`, or keep them editable? Default if no answer: editable.
2. Screenshots: `category`, `secondary`, `tag_candidates` are rewritten when the pipeline reprocesses a note (`vault_writer.py:163`). Lock them, or let the user edit them and accept that a reprocess can overwrite the edit? Default if no answer: locked.
3. Articles: `finished` is written by the app when reading completes (`lib/app_mobile/reading_flow.dart:66`) and has no edit UI. Editable (fix a wrong date) or locked? Default if no answer: editable.
