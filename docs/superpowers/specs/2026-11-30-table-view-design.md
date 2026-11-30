# Table view (N1): CSV files and note tables

Date: 2026-11-30. Status: approved in conversation (user: "go!").
Research: `docs/research-table-views-ux.md`. Test data: `test/fixtures/students_fake.csv` (300 fake students, generator `tool/gen_fake_students.py`).

## Intent
From the 11-30 daily page: work with tabular data "like Notion": find a row, copy values, sort and filter, and edit safely without accidental changes. CSV first; the same view later shows entity collections (students, storage items) and GitHub issues. Built on what TyLog has, not a rewrite.

## Goals (this wave)
- One full-screen **table screen** fed by two sources: a CSV file, and a plain `#table(...)` inside a note.
- Phone: **list layout** (each row shows 2-3 chosen columns) with a persistent search bar, filter chips and sort; **Grid** toggle with frozen header row and first column. Desktop opens in Grid.
- **Read-only by default.** An Edit switch arms editing, add row and delete row.
- Editing on a **row page**: every field as a typed control (dropdown, tag chips, date picker, checkbox, text), Previous/Next, Delete row. Desktop Grid also edits a cell in place.
- **Copy**: in read mode, tapping a field on the row page copies it; long-press a row in the list copies the whole row as tab-separated text (Claude's call; research found no documented mobile pattern).
- **Column types auto-detected**, overridable per column. Overrides, the list's chosen columns, sort and filters persist per table.
- **Save on leaving the row** (Back, Previous/Next): edits stay highlighted until written; undo for the session; re-read the file before writing and ask on outside change.
- **New table**: the existing insert-menu "Table" (`lib/app_mobile/magic_flow.dart:502`, size dialog) gains a choice: "In this note" (today's `#table(...)` snippet) or "Data table" (creates `assets/<name>.csv` + settings file, inserts the chip).
- CSV chip label shows the row count: `students_fake.csv · 300 rows`.

## Non-goals (this wave)
Entity collections as a source (next wave), GitHub issues (after), formulas, merged cells, inline table preview inside notes, a Library "Tables" list, rendering CSV in compiled pages via Typst `csv()`, vault-wide search inside CSV contents. (Copying Rui's two Notion CSVs into the vault as test files at phase end is allowed: user, 2026-11-30.)

## Anti-goals (a failure even if it works)
- Any write that changes bytes of rows the user did not edit (the csvzall "silent rewrite" problem).
- CSV contents copied into the vault search index or any synced index file (a CSV may hold secrets).
- Writing into tables under `articles/`, `projects/` (course packs, thesis) or `screenshots/`: always read-only.
- A second scroll region inside the screen (TyLog rule: one scroll per screen; the Grid is the one 2-D region).
- Touching `assets/Brave Passwords.csv` in tests, fixtures or migrations.

## Constraints
- Phone first (A24, P30 360-400 dp wide); also macOS/Windows.
- Vault syncs through Nextcloud: a file may change under an open table.
- Note writes are surgical (only that `#table(...)` block) and must compile (tests compile with Typst, `test/w48/typst_compile.dart`).
- Mac must not overload: one worker at a time, niced gates.
- Rui's Notion export (`~/Documents/GitHub/Unidcom-IADE/RAW_DATA/exportsfromnotoin`) holds real people's data: used by an opt-in local test (`RUI_EXPORT_DIR`), never copied into the repo; the user allowed copies in the vault for testing (W49.36).

## Approaches considered
1. **Own CSV codec in `tylog_core` that keeps each row's raw byte span** (chosen). Detect delimiter (`,` `;` tab), quote char, line ending, BOM. Untouched rows are written back byte-identical; edited/added rows use the file's dialect. One UI dependency: `two_dimensional_scrollables` (Flutter team) for the frozen-edge lazy grid.
2. Ready-made CSV package that re-serialises the whole file: rejected, every save rewrites all rows (sync noise, quoting/format drift).
3. Import into the app's SQLite DB and export back: rejected, two copies, DB does not sync, phone/Mac conflicts.

## Design
### Model (`packages/tylog_core/lib/src/table/`, pure Dart)
- `csv_codec.dart`: `CsvDocument.parse(String text)` keeps `dialect` (delimiter, eol, bom, quote style) and rows with their raw text span; `toText({edits, added, deleted})` rebuilds the file splicing only changed spans. Values are always strings.
- `column_types.dart`: `ColumnType {text, number, date, checkbox, select, multiSelect, email, url, relation}`; `detectColumnType(List<String> values)`. Rules (in order): all non-empty in {Yes, No, true, false} → checkbox; all URLs → url; all emails → email; Notion relation `Name (https://www.notion.so/…)` → relation (show name, keep link); dates (`19 January 2026`, ISO `2026-01-19`, `19/01/2026`) → date; decimals → number; integer columns with unique values (IDs like student numbers) stay **text** (no leading-zero or format loss); comma-separated tokens from a small repeated vocabulary → multiSelect; ≤ 12 distinct repeated values → select; else text. An edited date is written in the column's existing format.
- `table_settings.dart`: sidecar `<file>.table.json` next to the CSV: `{version: 1, types: {col: type}, options: {col: [..]}, listColumns: [..], sort: {col, asc}, filters: {col: [..]}}`. Missing/invalid file → defaults. Syncs like any vault file.
- `table_data.dart`: `TableData {columns, rows, readOnly}` + `TableSource` interface `{Future<TableData> load(); Future<SaveResult> save(TableChanges)}`; `SaveResult` = saved | changedOnDisk | failed.

### Sources (`lib/table/`)
- `csv_table_source.dart`: vault storage read/write; before writing, re-read and compare with the text it loaded; on difference return `changedOnDisk` (UI asks: Reload / Keep both (writes `<name> (conflict).csv`) / Cancel).
- `note_table_source.dart`: rows from `typstTableCells(block.originalSource)` (`lib/controlled_editor.dart:782`); save regenerates the `#table(columns: N, ...)` text and replaces only that block in the note (header row bold preserved). Null from `typstTableCells` (merged cells, code in cells, extra args) → read-only with "Edit source". Paths under `articles/`, `projects/`, `screenshots/` → read-only.

### Screens (`lib/table/`)
- `table_screen.dart`: title `<name> · N rows`; actions Grid/List toggle, Edit switch, column menu (type, show in list, sort); search field; filter chips for select/multiSelect/checkbox columns; lazy `ListView` (list) or `TableView` (grid, `pinnedRowCount: 1`, `pinnedColumnCount: 1`). Empty result shows "No rows match".
- `row_page.dart`: all fields; read mode = text + tap to copy (SnackBar "Copied"); edit mode = typed controls; ‹ › for Previous/Next within the current filtered order; Delete row (confirm); unsaved fields highlighted; writes on Back/‹/›.
- Entry points: `.csv` in `_openAttachment` (`lib/app_mobile/settings_flow.dart:376`) opens the table screen; tapping a note table grid (`lib/rich_editor/editing_controller.dart:1931`, `_TypstTableView`) opens it with the note source; New table choice in `_askTableSize` (`lib/app_mobile/magic_flow.dart:502`).

## Verification
- Core unit tests on the fixture: parse 300 rows / 15 columns, multi-line and quoted cells; no-edit round trip byte-identical; one edited cell changes only that row's bytes; `;`/tab/CRLF/BOM files round-trip; type detection gives Course=select, Tags=multiSelect, Scholarship holder=checkbox, Average grade=number, dates=date, Email=email, Advisor=relation, Student number=text, Notes=text.
- Widget tests: search ("Lopes Fernandes" finds the same-name pair), sort by number and date, filters, grid frozen edges, row page copy, edit + save writes one row, outside change → dialog, add/delete row, note table edit writes a compiling `#table`, read-only paths.
- Opt-in local check `RUI_EXPORT=1`: Rui's two exports round-trip byte-identical and get sensible types.
- Phase end: full gates; fixture copied into the vault (backup first, user OK) and tried on macOS and the A24.

## Calls made after the builder review (Claude's, user can override)
1. **Note-table save goes through the editor controller**, not the file: the table screen is opened from the editor, gets the block id, and saves by replacing that protected block in the live document (normal autosave path). If the block's source changed since the screen opened, save returns `changedOnDisk` and the same dialog appears.
2. **Settings persistence**: only CSV files outside read-only folders get a `.table.json` sidecar. Note tables and read-only CSVs keep type overrides, sort and filters for the session only (no second settings store this wave).
3. **Row count on the chip** is computed when the chip is shown, cached in memory by path + modified time, never written anywhere. The vault indexer reads only `.typ` text (CSVs are just Typst compile inputs, `scanner.dart:1018`); a guard test keeps CSV contents out of the search index.
4. **Conflict dialog**: Reload (drop my unsaved edits) / Save as copy (the loaded text with my edits applied is written to `<name> (conflict).csv`; the original is untouched and the screen switches to the copy) / Cancel.
5. **Editable types**: relation cells are read-only this wave (name shown, link kept). Select and multi-select accept new values (options = values seen + sidecar `options`). A date is written in the column's most common existing format.
6. **File assumptions**: first row is always the header; UTF-8 with or without BOM; a file that is not valid UTF-8 opens read-only with a notice; files are loaded whole (fine up to ~50k rows; list and grid are lazy).
7. **Data table creation**: dialog asks name + column count; headers start as `Column 1..N`; in Edit mode the column menu adds Rename column, Add column and Delete column (confirm). A name collision in `assets/` gets ` 2`, ` 3`.
8. **Row copy format**: tab-separated, cells containing tab, newline or quote are wrapped in double quotes with quotes doubled (what Google Sheets pastes cleanly).

## Left to the builder
Exact visual layout, icons, chip styling, which 2-3 columns are listed by default (first text column + up to two select/status columns), debounce for search.
