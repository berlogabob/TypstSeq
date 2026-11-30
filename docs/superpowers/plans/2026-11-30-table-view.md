# Table View (N1) Implementation Plan

> **For agentic workers:** this plan runs through `tool/wave_loop.sh 49` (workers ornith -> luna -> terra, Claude at checkpoints). Each task's exact brief is `docs/plans/w49/briefs/<id>.md`; its files and gate are in `docs/plans/w49/tasks.tsv`; progress is the `## Wave 49` checklist in `docs/plans/activity-plan.md`.

**Goal:** CSV attachments and plain note `#table(...)` blocks open in one full-screen table (list/grid, search, filter, sort, copy, safe editing on a row page, add/delete rows and columns, New table).

**Architecture:** Pure-Dart table core in `packages/tylog_core/lib/src/table/` (CSV codec that keeps untouched rows byte-identical, column types, settings sidecar, query), exported as `package:tylog_core/table.dart`. Two `TableSource`s in `lib/table/` (CSV file via `VaultStorage`, note table via the editor controller), one screen set in `lib/table/`, hooked into attachment open, protected-atom tap and the insert-menu Table dialog.

**Tech Stack:** Dart/Flutter, `two_dimensional_scrollables` 0.5.6 (grid), Typst compile check (`test/w48/typst_compile.dart`).

**Spec:** `docs/superpowers/specs/2026-11-30-table-view-design.md`

## Global Constraints
- Untouched CSV rows are written back byte-identical; only edited/added/deleted rows change (structure changes rewrite the file on purpose).
- CSV contents never enter the search index or any synced index file.
- Read-only: `articles/`, `projects/`, `screenshots/`, non-UTF-8 files, note tables with formatting.
- Before any write: re-read and compare; on outside change return `changedOnDisk` and write nothing.
- One scroll region per screen; phone first (400 dp tests), desktop opens Grid.
- Note writes go through `TyLogEditingController.replaceProtected` and must compile.
- Rui's export is opt-in local only (`RUI_EXPORT_DIR`), never copied; never touch `assets/Brave Passwords.csv`.
- Tests: core in `packages/tylog_core/test/table/`, app in `test/w49/`; test tasks fail first (gate `tool/w49_gate.sh tf|tf-core`).

## Review Focus
1. A CSV saved by Excel on Windows (`;`, CRLF, BOM) must round-trip unchanged: W49.1.
2. The file is changed on another device while the table is open: save asks, never overwrites: W49.10, W49.22.
3. Editing a cell whose value has a quoted line break must not corrupt the next row: W49.1.
4. Saving a note table while the user has other unsaved typing in that note keeps the typing: W49.12 (text before/after the block preserved; changed block → `changedOnDisk`).
5. A 2,600-character cell and 300+ rows stay smooth on a phone (lazy list, ellipsis, full text on the row page): W49.14, W49.18. A non-UTF-8 file opens read-only with a notice: W49.10.

## Files
| File | Responsibility | Tasks |
|---|---|---|
| `packages/tylog_core/lib/table.dart` | barrel export | W49.1-7 |
| `packages/tylog_core/lib/src/table/csv_codec.dart` | `CsvDialect`, `CsvDocument.parse/toText/encode`, `encodeCsvRow` | W49.1-2 |
| `packages/tylog_core/lib/src/table/column_types.dart` | `ColumnType`, `detectColumnType`, dates, multi-select, relation, `compareCells` | W49.3-4 |
| `packages/tylog_core/lib/src/table/table_data.dart` | `TableColumn`, `TableData`, `TableChanges`, `SaveResult`, `TableSource`, `tableReadOnlyPath`, `defaultListColumns` | W49.5-6 |
| `packages/tylog_core/lib/src/table/table_settings.dart` | `TableSettings` + `.table.json` sidecar | W49.5-6 |
| `packages/tylog_core/lib/src/table/table_query.dart` | `visibleRows`, `rowsToTsv` | W49.7-8 |
| `lib/table/csv_table_source.dart` | `CsvTableSource` | W49.10-11 |
| `lib/table/note_table_source.dart` + `typstTableFromRows` in `lib/controlled_editor.dart` | `NoteTableSource` | W49.12-13 |
| `lib/table/table_screen.dart` | `TableScreen` (list, search, filters, sort, toggles, dialogs) | W49.14-23 |
| `lib/table/table_grid.dart` | `TableGrid` (frozen header + first column) | W49.16-17 |
| `lib/table/row_page.dart` | `TableRowPage` (read/copy/edit/undo) | W49.18-23 |
| `lib/table/table_entry.dart` | `csvChipLabel`, `csvRowCount`, `openTableForAttachment`, `openNoteTable` | W49.24-29 |
| `lib/table/create_table.dart` | `createDataTable`, `dataTableAttachmentSource` | W49.30-31 |

Interfaces are pinned verbatim in the briefs of the test-first task that creates each stub (W49.1, 3, 5, 7, 10, 12, 14, 16, 18, 24, 28, 30); later tasks implement those stubs without changing signatures.

## Task order
Group A core (W49.1-9) -> checkpoint W49.CA -> sources (W49.10-13) -> screens (W49.14-23) -> checkpoint W49.CB (macOS run) -> entry points + docs (W49.24-34) -> checkpoint W49.CC -> phase end W49.35-38 (gates, vault test file and device only with the user's OK).
