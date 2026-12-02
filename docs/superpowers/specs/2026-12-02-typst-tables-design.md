# Wave 58: every Typst table in a note is editable (design)

Date 2026-12-02. Plan line F5 (W55.T5). Release 0.32.0 after 0.31.0 (Board) and Wave 57.

## Why

The user wants the database look for every table in a note. Today only the simplest table (`#table(columns: N, [a], [b], ...)`, no markup in any cell) opens editable. In the vault copy, `notes/` holds 192 tables: 166 have a `table.header(...)` and 126 have markup in a cell (`#strong[...]`, `#link(...)[...]`, `*x*` inside text, math), so nearly all of them open read-only or as a "Custom Typst" chip. No table in the vault uses colspan, rowspan, `table.cell` or `table.footer` yet; the user wants them handled anyway.

## Decisions (user, 2026-12-02)

- T1 "Everything editable": a table with `table.header`, `table.footer`, `table.cell(colspan:, rowspan:, x:, y:, ...)`, `table.hline`/`vline`, a `columns:` given as an int or a tuple, and any table argument (`stroke`, `fill`, `align`, `inset`, `gutter`...) opens editable; every byte the user did not change is kept.
- T2 "Edit what is there": cell text, add and delete rows, add and delete columns. Spans and arguments in the file are kept and adjusted when a row or column goes. No merge/unmerge and no formatting menu.
- T3 "Edit as Typst text": a cell whose source holds markup is shown formatted and edited as its Typst source, saved exactly as typed. A plain cell keeps today's plain editing (escaped on save, whole-cell bold kept).
- T4 "Keep the folder rule": tables under `articles/`, `projects/` (PT course, thesis folder) and `screenshots/` stay read-only (`tableReadOnlyPath`).

## Approaches

- A (chosen by Claude): one pure-Dart model in `packages/tylog_core`: a parser that keeps the source range of every argument and cell, a placement function that follows Typst 0.15, and a patcher that changes only the ranges an edit touches. The placement is checked against the real Typst CLI in tests (differential test). Works in the app, the CLI and core tests alike.
- B: extend today's regex readers and the regenerating writer `typstTableFromRows`. Rejected: the writer rewrites the whole `#table(...)`, so it cannot keep arguments, comments or line layout (T1).
- C: ask the bundled Typst engine (Rust, `typst_flutter`) for cell positions through a show rule. Rejected for now: needs a bridge change and a native rebuild on every platform (stale `.so` risk), and the pure-Dart CLI could not use it. Kept as the oracle in tests (the Typst CLI, same rules).

## Typst 0.15 rules the model follows (probed on the CLI 0.15.1; the app bundles 0.15.0)

Probe: a show rule on `table.cell` that emits `metadata((x, y, colspan, rowspan, body))`, read with `typst query`.
- Cells fill row-major into the first free slot; a rowspan blocks the slots below it.
- A colspan that does not fit the rest of the current row is an error ("cell's colspan would cause it to exceed the available column(s)"); so is a colspan wider than the table.
- A cell with `x` and `y` goes exactly there; with only `x`, into the first row where that column is free; with only `y`, into the first free column of that row. Auto cells after it continue from the earlier auto position.
- A short last row, a short header row and a short footer row are filled with empty cells; a rowspan past the end adds rows.
- `table.footer` must end at the last row (error otherwise). A `table.header` after body cells compiles (a sub-header); two headers with `level:` compile.
- `table.hline` and `table.vline` are not cells.

## Design

### Core: `packages/tylog_core/lib/src/table/typst_table.dart` (exported from `table.dart`)

1. Parse `#table(...)` into arguments and children, each with its source range. Trivia (spaces, newlines, `//` and `/* */` comments, trailing commas) belongs to no child and is never rewritten. Children: a content cell `[...]`, `table.cell(args)[body]` (also `table.cell(args, [body])`), `table.header(args, children)`, `table.footer(args, children)`, `table.hline(...)`, `table.vline(...)`. Strings, nested brackets and parentheses inside arguments are skipped correctly.
   Returns null with a reason (shown as the notice; the block stays a chip or read-only view) for: a spread `..x`, a variable or any other expression as a child, `columns:` that is not an int literal or a literal tuple, a body that is not literal content.
2. Place the children by the rules above into a grid: for every cell its origin (row, column), rowspan, colspan, group (header, body, footer), whether it is written in the source or is a filler, and its body range. A placement error returns null with Typst's reason.
3. Each cell: display text (the flattening `typstTableDisplayCells` does today, moved to core), whole-cell bold, and `plain` (no unescaped `#`, `$`, or inline markup other than whole-cell bold).
4. Patches, each returning the new source or a refusal reason:
   - Cell text: replace the body range only. Plain cell: escaped, bold kept. Rich cell: the typed Typst text as it is, refused when brackets, parentheses, braces or quotes do not balance or it ends in a lone backslash.
   - A filler cell: append `[text]` to its group when it lies at the end of that group's flow, else append `table.cell(x: c, y: r)[text]` after the last body child.
   - Add row: pad a short last body row with `[]`, then add one line of `[]` cells after the last body child, indented like the line before it.
   - Delete row: remove the cells that start in it (with their own separator), shrink a rowspan that crosses it.
   - Add column (at the end, as today): `columns: N` becomes N+1, a tuple gets `auto` appended; every row gets `[]` after its last cell (the header names row gets the column name); a literal tuple argument with one entry per column (`align: (left, right)`) gets a copy of its last entry.
   - Delete column: remove cells that start in it with colspan 1, shrink a colspan that crosses it, drop the tuple entry of `columns:` and of per-column tuple arguments.
   - Every patch is checked by parsing and placing the result again: the surviving cells must land where the edit says. If not (for example a rowspan cell that starts in a deleted row), the patch is refused: "This row holds a merged cell: edit the table's source to delete it."
5. Bytes: outside the replaced, inserted or removed ranges and the `columns:` value nothing changes. A table nobody edited is never rewritten.

### Core: `TableData` and `TableQuery`

- `TableData.merges`: merged areas in grid coordinates (row, column, rows, columns).
- `TableData.fixedRows`: rows that never move in a sort and are never hidden by a filter (extra header rows above the names row, footer rows).
- The names row (grid row 0 of the view) is the last row of the first header, or the first row when the table has no header, as today.
- A table with any rowspan in its body is shown in file order: sort and filter are off and the notice says why.

### App

- `NoteTableSource` loads through the model, saves through the patches; its conflict check is unchanged. Notice: the folder rule ("Tables in articles/ are read-only") or the parse reason.
- `openNoteTable` and the rich editor's inline table use the model: any table that parses opens in the table view; the inline view draws it (Claude's call C3 below).
- `TableGrid` draws merges with `TableViewCell` `rowMergeStart/rowMergeSpan` and `columnMergeStart/columnMergeSpan` (two_dimensional_scrollables 0.5.6 supports them); fixed rows stay at the top and bottom.
- Cell editor: a rich cell edits its Typst source in a monospace field with a one-line hint; a refused text keeps the editor open with the reason.
- Cards (phone): one card per body row; a header or footer row card carries a small "Header"/"Footer" label (C4).
- The old readers `typstTableSourceCells`, `typstTableCells`, `typstTableDisplayCells` and the writer `typstTableFromRows` (`lib/controlled_editor.dart`) are removed once nothing calls them; `markdownTableSource` and `_tableSnippet` stay (they create tables).

## Claude's calls (correct at will)

- C1 The placement is our own Dart code, checked in tests against `typst query` on the CLI for every fixture and every table of the vault copy.
- C2 A rich cell's typed text is checked for balance, not compiled, at save time; the real-vault check compiles every patched table.
- C3 Inline in the note (Flutter `Table`, no spans), a merged cell's text sits in its first cell and the cells it covers are blank; the table view shows true merges.
- C4 On a card, a value that spans rows is shown on each row it covers; editing it from any of those cards edits the one cell.
- C5 Add column appends at the end, as today; there is no "insert column here".
- C6 A table whose column count is not a literal (`columns: (1fr,) * 3`) stays read-only with the reason.
- C7 Mixed versions: an app at 0.31 or older opens a table this writer changed exactly as before (read-only when it has a header or markup); the writer never adds a form older apps misread.

## Settled after the builder check

- Where tables sit: in the editable folders of the vault copy, 199 tables start a line and 4 follow a list marker; none is wrapped in `#figure`, `#align` or `#block`. Both forms are blocks the editor already finds; wrapped tables stay chips (non-goal).
- Fixtures: committed tests use made-up tables only. The vault-copy checks (row 14) are opt-in through an environment variable naming the copy under `~/.tylog/backups/`, like the W55 typed-edit check; nothing from the vault is committed. CI installs Typst 0.15.0 (`.github/workflows/ci.yml`), so the differential test against `typst query` runs on CI; it skips only when no `typst` is on the path.
- Save interface (C8): `SaveResult` gains an optional refusal message and `TableChanges` gains the index of an added or deleted column, both additive; the CSV and entity sources ignore them. Column delete stops matching header names.
- Header and footer rows (C9): the names row is renamed through the column titles and is never deleted. Other header rows and footer rows are edited and deleted like body rows; deleting the last row of a footer removes `table.footer(...)` itself. A new row goes after the last body row, before the footer.
- A refused patch is never silent: the screen shows its reason and keeps the edit undone.
- Index: a save goes through `replaceProtected` and the normal note save, so links and tasks in an edited rich cell are indexed as for any note edit.

## Non-goals

Merge/unmerge, formatting menus, insert column at a position, `table.cell` arguments other than spans edited in the app, tables built by code (`..rows.map(...)`), tables in the three read-only folders, `grid(...)`.

## Rows (pairs: test by codex luna, code by terra for core, Sonnet for app)

| id | what | where | code by |
|---|---|---|---|
| 1 | parse: arguments, children, ranges, trivia, refusals | core `typst_table.dart` | terra |
| 2 | place: Typst 0.15 rules, fillers, groups, errors; differential test against `typst query` | same | terra |
| 3 | display text, bold, plain/rich (move the flattening from the app) | same | terra |
| 4 | cell text patch, filler patch, re-place check | same | terra |
| 5 | add and delete row with spans | same | terra |
| 6 | add and delete column with `columns:` and per-column tuples | same | terra |
| 7 | `TableData.merges`, `fixedRows`; `TableQuery` keeps fixed rows, file order with rowspans; `SaveResult` message, `TableChanges` column index | core `table_data.dart`, `table_query.dart` | terra |
| 8 | `NoteTableSource` on the model; tests that encode the old limits flip on purpose | `lib/table/note_table_source.dart` | Sonnet |
| 9 | `openNoteTable` and the inline table on the model | `table_entry.dart`, `rich_editor/` | Sonnet |
| F | frames: merged cells in the grid, footer pinned, a rich cell being edited, a refused edit, a card of a header/footer row; light and dark; user approves | frames lane | Sonnet, Claude |
| 10 | grid merges and fixed rows | `table_grid.dart` | Sonnet |
| 11 | rich-cell editor | `cell_editor.dart` | Sonnet |
| 12 | cards with spans and header/footer labels | `database_screen.dart` | Sonnet |
| 13 | remove the old readers and writer | `controlled_editor.dart` and callers | Sonnet |
| 14 | vault-copy checks: every table outside the read-only folders parses and places like `typst query`; no-op save is byte-identical; per table one plain edit, one rich edit, add/delete row, add/delete column, each compiled with Typst, bytes outside the change unchanged | opt-in test | Claude |
| 15 | render pictures, compare with frames, device pass (A24 and P30 test packages), Mac check, mixed-version check with the 0.31 core, gates, changelog; release only when asked | | Claude |

Tests that change on purpose (named in the briefs of 8, 9, 13): `test/rich_editor_test.dart` (`typstTableCells('#table(stroke: none, [a])')` isNull, the `#link` cell isNull), `test/w49/note_table_source_test.dart` ('article notes and unsupported tables are read-only': only the folder half stays), `test/w55/note_table_markup_kept_test.dart` ('a table with code in a cell stays read-only'), and any test that pins the whole regenerated output of `typstTableFromRows`.

## Risks

1. The placement is reimplemented: the differential test over fixtures and the vault copy is the guard; a mismatch blocks the row.
2. A rich cell can hold Typst that breaks the whole note; the balance check catches structure, the vault check compiles. Show the compile error of the note if the page fails after a save (existing path).
3. Per-column tuple arguments: Typst cycles a short array, so adding a column can shift a pattern; only tuples whose length equals the column count are changed.
4. `TableData` gains two fields that every source ignores today; the database screens must keep working with both empty (existing tests).
5. The old readers have many callers in the rich editor; row 13 runs last, after the round-trip checks pass.
