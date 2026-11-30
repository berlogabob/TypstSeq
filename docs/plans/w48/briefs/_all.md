=== W48.0b
Write ONE new file `tool/w48_metrics.sh` (bash, `set -u`, macOS bash 3.2). It prints 4 lines `name value (target X)`, plain grep/find, no LLM:
- `bad_names`: number of paths under `${VAULT:-$HOME/Nextcloud/TyLogVault}` (skip `.git`, `_system/index`) with a name segment containing any of `< > : " | ? *`, ending in a dot or space, or named CON/PRN/AUX/NUL/COM1-9/LPT1-9 (any case, with or without extension). Target 0. Use `find ... -print0` + a python3 -I one-liner if easier.
- `escaped_bullets`: count of lines matching the regex `^[[:space:]]*\\- ` in `$VAULT/daily` and `$VAULT/notes` (`grep -rE ... | wc -l`). Target 0.
- `safe_name_callers`: number of these files containing `safeNoteFileName`: lib/vault.dart lib/workspace_controller.dart lib/workspace_note_rename.dart lib/audio/audio_note_actions.dart lib/app_mobile.dart lib/app_mobile/navigation_flow.dart packages/tylog_core/lib/src/report.dart lib/app_mobile/share_flow.dart lib/markdown_article_import.dart; print as `N/9`. Target 9/9.
- `manual_topics`: how many of these strings occur in USER_MANUAL.md (grep -qiF each): `Indent`, `Outdent`, `Enter on an empty`, `- ` + `bullet`, `# opens`, `skipped on this computer`. Print `N/6`. Target 6/6.
`cd "$(dirname "$0")/.."` first. Self-check: `bash -n` passes and the script runs.

=== W48.1
Write a NEW Dart test file `packages/tylog_core/test/safe_file_name_test.dart` (package:test). It imports `package:tylog_core/safe_file_name.dart` (this library does not exist yet; the test must fail now).
Test `String safeNoteFileName(String title)`:
`'Fake 3D: Объяснение'`->`'Fake 3D - Объяснение'`; `'a/b'`->`'a-b'`; `r'a\b'`->`'a-b'`; `'a*b'`->`'a-b'`; `'what?'`->`'what'`; `'x.'`->`'x'`; `'x '`->`'x'`; `'CON'`->`'CON_'`; `'nul.txt'`->`'nul.txt_'`; `''`->`'untitled'`; `'   '`->`'untitled'`; `'a<b>c|d"e'`->`'a-b-c-d-e'`; `'Привет мир'` unchanged.
Rule to state in a comment: `: ` (colon + space) becomes ` - `; any other `\ / : * ? " < > |` or control char becomes `-`; then trailing dots, spaces and dashes are trimmed; Windows reserved names (CON PRN AUX NUL COM1-9 LPT1-9, any case, also with an extension) get `_` appended; empty result -> `untitled`.
Test `bool windowsInvalidPath(String vaultPath)` (checks every `/` segment): `'notes/a: b.typ'` true, `'notes/ok.typ'` false, `'aux.txt'` true, `'notes/x./y.typ'` true, `'notes/Привет.typ'` false.
Only this file. You cannot run tests; read carefully for syntax and type errors.

=== W48.2
Create `packages/tylog_core/lib/safe_file_name.dart` (a small new library, pure Dart, no imports needed) with `String safeNoteFileName(String title)` and `bool windowsInvalidPath(String vaultPath)`. The exact expected behaviour is in `packages/tylog_core/test/safe_file_name_test.dart`: read it first and make every case pass. Keep it under 40 lines. Do not edit the test.

=== W48.3
Replace the ad-hoc title-to-file-name code with `safeNoteFileName` from `package:tylog_core/safe_file_name.dart` (already exists, read it) in exactly these places: lib/vault.dart around line 161 (`Vault.page`), lib/workspace_controller.dart around lines 1563 and 1636, lib/workspace_note_rename.dart around line 37. Today they replace only `/` and `\`. Keep everything else (folder choice, `.typ` suffix, collision handling) unchanged. Add the import where missing. You cannot run flutter; read carefully for null-safety and type errors.

=== W48.4
Replace the ad-hoc title-to-file-name code with `safeNoteFileName` from `package:tylog_core/safe_file_name.dart` (read it) in: lib/audio/audio_note_actions.dart ~88, lib/app_mobile.dart ~2961, lib/app_mobile/navigation_flow.dart ~247, packages/tylog_core/lib/src/report.dart ~74 (inside tylog_core use a relative import `../safe_file_name.dart`), lib/app_mobile/share_flow.dart ~137 (keep its line-break stripping before the call), lib/markdown_article_import.dart ~333 (it already strips `\/:*?"<>|`; replace that regex with the shared call). Keep folder, suffix and collision logic unchanged. You cannot run flutter; read carefully for null-safety and type errors.

=== W48.5
Append ONE test to `test/nextcloud_sync_test.dart` (do not change existing tests). Follow the pattern of `test('a 502 download fails the run and succeeds on the next run'` (line ~3276) and its fake server `_mutableWebDavServer` (~6978).
Name: `'on Windows a remote name Windows cannot store is skipped, never deleted remotely'`.
Setup: remote has `notes/a: b.typ` and `notes/ok.typ`; empty local vault. Run `NextcloudSync(config, ..., isWindows: true).sync(...)` twice (named parameter `isWindows` does not exist yet; the test must fail now).
Expect after run 1: no throw; `notes/ok.typ` exists locally; `notes/a: b.typ` does not; `result.skippedPaths` equals `['notes/a: b.typ']` (new `List<String>` field on `SyncResult`). After run 2: no DELETE request was sent for `notes/a: b.typ` and the remote still has it; `skippedPaths` still lists it.
Only this file. You cannot run tests; read carefully.

=== W48.6
In `lib/nextcloud_sync.dart`: add a named constructor parameter `bool? isWindows` to `NextcloudSync` (field defaults to `Platform.isWindows`), and a `final List<String> skippedPaths` (default `const []`) to `SyncResult` (~line 2128; update its constructor and any copy/merge code). In the remote listing filter (~line 1527, next to `isSyncInternalPath || !isSyncableVaultPath`), when `isWindows` is true and `windowsInvalidPath(path)` (from `package:tylog_core/safe_file_name.dart`) is true: do not add the file to the work list, collect the path, and put the collected list on the returned `SyncResult.skippedPaths`. A skipped path must never get a sync cursor and must never reach the delete branches. The failing test is the last test in `test/nextcloud_sync_test.dart` (read it). Only this file. You cannot run flutter; read carefully.

=== W48.7
`lib/widgets/sync_dashboard.dart`: when the last `SyncResult.skippedPaths` is not empty, show one card: title `N files skipped on this computer`, body `Windows cannot use these names:` followed by the paths, one per line. Find how the dashboard gets the last result (follow the existing "Last action failed" card ~line 298 for structure and design tokens; no literal paddings or colors, use the existing k* tokens). If the result is not reachable from the widget, thread it through the controller the smallest way.
Also write `test/w48/sync_skipped_test.dart`: pumps the dashboard with a result holding `['notes/a: b.typ']` and finds the title text and the path; with an empty list the card is absent. Follow `test/sync_dashboard_test.dart` for setup. You cannot run flutter; read carefully.

=== W48.9
Write `test/w48/image_mixed_line_test.dart` (flutter_test). Follow `test/image_block_test.dart` for how an editor with an image atom is pumped (image bytes from a small in-memory PNG).
Source: a list line `- 10:49 #tylog.attachment("/assets/s.png", kind: "image")[#align(center, image("/assets/s.png", width: 60%))]error on windows`.
Expect: the image widget's rect is as wide as the editor's text area (within 2 px), and the top of the text `error on windows` (use the RenderParagraph / text box of that run, or a find.textContaining rect) is at or below the image's bottom. The test must fail on the current code (today the image is ≤70% wide and "error" sits beside it). Only this file. You cannot run tests; read carefully.

=== W48.10
Fix the layout of an image atom that shares its line with text. Today `lib/rich_editor/editing_controller.dart` (~line 2040) passes `layout` to `_InlineImage` only when the image is alone in a paragraph; otherwise `_InlineImage` (`lib/rich_editor/editor_widgets.dart` ~2151-2171) draws it at most 70% wide inside the text line, so following text sits beside it.
Change: when the image is in a mixed line, wrap the picture in a box as wide as the line (`contentWidth`, or `SizedBox(width: double.infinity)` with the picture aligned left) so text before and after it wraps onto its own lines. Do not change the Typst source or the alone-in-paragraph case. Failing test: `test/w48/image_mixed_line_test.dart`. You cannot run flutter; read carefully.

=== W48.11
Write two files.
1) `test/w48/typst_compile.dart`: `Future<void> expectTypstCompiles(WidgetTester tester, String source)` that, inside `tester.runAsync`, makes a temp dir, copies `typst/tylog/lib.typ` to `<dir>/_system/tylog.typ`, writes `<dir>/a.typ` as `#import "/_system/tylog.typ" as tylog\n` + source, runs `typst compile --root <dir> <dir>/a.typ <dir>/a.pdf` and expects exit 0 (copy the pattern in `test/share_from_sheet_test.dart` lines ~84-99, including `deleteTempDir` from `test/support/temp_dir.dart`).
2) `test/w48/list_enter_test.dart`, following `test/rich_editor_test.dart` test `'list toggles one line, continues, and empty Enter exits'` (~line 1152) for driving the editor. Cases, each also calling `expectTypstCompiles` on the saved source:
- `- a\n  - b`, caret at end of `b`, Enter, type `c` -> source `- a\n  - b\n  - c`.
- `+ a\n  + b`, same -> `+ a\n  + b\n  + c` (numbered keeps level; match the editor's numbered syntax if it writes `1.`).
- `- a\n  - b`, caret end of `b`, Enter, Enter (empty nested item) -> the empty item moves out one level: typing `c` gives `- a\n  - b\n- c`.
- `- a`, Enter, Enter -> list left: typing `c` gives `- a\nc` (paragraph).
The nested cases must fail on the current code. Only these two files. You cannot run tests; read carefully.

=== W48.12
Fix Enter inside list items in `lib/rich_editor/document_model.dart` (`insertNewline`, ~lines 1200-1253). Today the new item is inserted at column 0 (~1221) so nesting is lost, and the "empty item" check only matches a glyph at column 0 (~1213-1217; numbered `^(\d+)\.\s` ~1238). Wanted (Logseq-style): the new item copies the current line's leading indent; Enter on an empty item that is indented removes one level (2 spaces) instead of adding an item; Enter on an empty top-level item turns it into a paragraph (existing behaviour). Same for numbered items, including renumbering. Failing test: `test/w48/list_enter_test.dart`. You cannot run flutter; read carefully.

=== W48.13
Write `test/w48/list_shortcut_test.dart` (follow `test/rich_editor_test.dart` ~1152 for driving the editor; use `expectTypstCompiles` from `test/w48/typst_compile.dart`). Cases on an empty paragraph line:
- type `- ` then `a` -> source `- a` (a real list item, not `\- a`).
- type `* ` then `a` -> `- a`.
- type `1. ` then `a` -> a numbered item (match the editor's numbered syntax, `+ a` or `1. a`).
- in `hello`, type ` - x` at the end -> stays text (`hello - x`).
Must fail on the current code. Only this file. You cannot run tests; read carefully.

=== W48.14
In `lib/rich_editor/editing_controller.dart`, next to `_convertTypedTask` (~line 1108, which turns a typed `TODO ` / `[] ` into a task), add the same kind of shortcut: when the user types the space after `-`, `*` or `1.` at the very start of a paragraph line, turn that line into a bullet (or numbered) list item and remove the typed marker. Not mid-line, not while composing, not inside protected/code blocks. Reuse the existing list-toggle code path (the toolbar's Bullet/Numbered action). Failing test: `test/w48/list_shortcut_test.dart`. You cannot run flutter; read carefully.

=== W48.15
In the mobile editor dock (`lib/rich_editor/editor_widgets.dart` ~lines 1713-1866), move the Indent and Outdent buttons (~1836-1845) to directly after Undo/Redo so they are visible on a phone without scrolling. Change nothing else in the dock. Update `test/rich_editor_indent_test.dart` (~line 117) so the mobile-toolbar test taps Indent without scrolling the dock first. You cannot run flutter; read carefully.

=== W48.16
Write `test/w48/indent_clamp_test.dart` (follow `test/rich_editor_indent_test.dart` and `test/rich_editor_test.dart` ~253 "typed spaces persist as nested"; use `expectTypstCompiles`). Cases:
- `- a\n- b`, caret right after the glyph of `b`, type 10 spaces one at a time -> source `- a\n  - b` (exactly one level deeper than `a`).
- `- a\n- b`, caret in `b`, press Tab twice -> `- a\n  - b`.
- `- a\n  - b\n- c`, caret in `c`, Tab three times -> `- a\n  - b\n    - c` (max indent = the line above's indent + 2).
Must fail on the current code. Only this file. You cannot run tests; read carefully.

=== W48.17
Clamp list indentation to at most one level deeper than the line above (line above's leading spaces + 2). Apply in `lib/rich_editor/document_model.dart` where typed spaces after a glyph are moved before it (~1423-1448) and in `indentLine` (`lib/rich_editor/editing_controller.dart` ~739-788). Extra spaces or Tabs beyond the limit do nothing. Failing test: `test/w48/indent_clamp_test.dart`. You cannot run flutter; read carefully.

=== W48.18
Write `test/w48/indent_text_test.dart` (follow `test/rich_editor_indent_test.dart`; use `expectTypstCompiles`). Cases:
- `- item\nmore text`, caret in `more text`, Indent -> source `- item\n  more text` (continuation of the bullet, no new glyph) and it compiles; the rendered editor shows `more text` indented.
- `para\nmore text`, caret in `more text`, Indent -> `para\n  - more text` (nested bullet under plain text).
- Outdent on `  more text` under `- item` -> back to `- item\nmore text`.
Must fail on the current code. Only this file. You cannot run tests; read carefully.

=== W48.19
In `indentLine` / `outdentLine` (`lib/rich_editor/editing_controller.dart` ~739-788), change the paragraph branch: today a paragraph line just gets two leading spaces (Typst ignores them). New: if the line above is a list item, the line becomes that item's continuation (`  text`, rendered indented, no glyph); if the line above is plain text, the line becomes a nested bullet `  - text`. Outdent reverses both. Keep the bullet/numbered branches. Failing test: `test/w48/indent_text_test.dart`. You cannot run flutter; read carefully.

=== W48.20
Write `test/w48/tag_in_list_test.dart` (follow `test/image_block_test.dart` ~162 and the magic/tag insert path `applyMagic` in `lib/rich_editor/editing_controller.dart` ~1020; use `expectTypstCompiles`). Case: source `- milk\n- bread`, caret at the very start of `bread` (before the glyph in visible text, offset of the line start), insert a tag `#tylog.tag("shop")` via the same API the "+ → Tag" action uses. Expect: no `onError` call, saved source `- milk\n- #tylog.tag("shop")[shop] bread` or with the chip right after `- ` (assert the line starts with `- #tylog.tag(`), and it compiles. Must fail on the current code. Only this file. You cannot run tests; read carefully.

=== W48.21
When a protected atom (tag, link, attachment) is inserted at or before the glyph of a list line, move the insertion point to just after the glyph and its space. Fix in `insertSource` (`lib/rich_editor/document_model.dart` ~843-865) or its caller `applyMagic` (`editing_controller.dart` ~1020-1069), whichever is smaller. Failing test: `test/w48/tag_in_list_test.dart`. You cannot run flutter; read carefully.

=== W48.22
Write `test/w48/keyboard_paste_list_test.dart` (follow `test/rich_editor_test.dart` ~809 "a paragraph line starting with a list marker round-trips (paste)" and the `paste()` tests). Case: empty editor, simulate the keyboard inserting `- a\n- b` in one value change (set `controller.value` to the new text with the caret at the end, as a keyboard clipboard paste does — NOT `controller.paste()`). Expect source `- a\n- b` as two real list items (not `\- a`). Use `expectTypstCompiles`. Must fail on the current code. Only this file. You cannot run tests; read carefully.

=== W48.23
In `lib/rich_editor/editing_controller.dart`, when a single value change inserts multi-line text whose lines start with list markers (`- `, `* `, `+ `, `N. `), handle it through the same conversion `paste()` uses (~line 1535-1550) instead of plain-text insertion. Single-line or marker-free inserts keep today's path. Failing test: `test/w48/keyboard_paste_list_test.dart`. You cannot run flutter; read carefully.

=== W48.24
Write `test/w48/hash_trigger_test.dart` (plain `flutter_test` unit test, follow `test/editor_autocomplete_test.dart`). It expects a new `AutocompleteTriggerKind.tag` from the same detection function the `@` mention trigger uses (read `lib/editor_autocomplete.dart`). Cases: text `buy #sh` caret at end -> trigger kind tag, query `sh`, start at the `#`; `#ab` at text start -> tag `ab`; `a#b` -> no trigger; `\#ab` -> none; `https://x.com/#ab` -> none; `# ` (space after) -> none. Must fail now. Only this file. You cannot run tests; read carefully.

=== W48.25
In `lib/editor_autocomplete.dart` add `tag` to `AutocompleteTriggerKind` and detect `#word` (start of text or after whitespace/`(`/`[`, not after `\`, not inside a URL, no space in the query) in the same detection function as `@`. Fix any exhaustive `switch` over the enum elsewhere (grep `AutocompleteTriggerKind`) with the smallest sensible branch (show the mention/concept list). Failing test: `test/w48/hash_trigger_test.dart`. You cannot run flutter; read carefully.

=== W48.26
Wire the `#` tag trigger to the popup: for `AutocompleteTriggerKind.tag` show concept/tag candidates only (reuse `MentionKind.concept` candidates, which insert `#tylog.tag(...)`), and on selection replace `#query` with the tag atom. Escape or typing a space closes the popup and keeps the text. Find the popup code via `test/autocomplete_popup_test.dart` and `editor_widgets.dart` ~611-615. Write `test/w48/hash_popup_test.dart`: type `#sh` with a concept `shop` available -> popup shows `shop`; select it -> source contains `#tylog.tag("shop")`; type `#zz ` -> no popup, text stays. You cannot run flutter; read carefully.

=== W48.27
Add tests to `packages/tylog_core/test/page_format_test.dart` (follow the existing `plus-bullet` tests) for a new finding code `escaped-bullet`: a line `\- x` gets fix `- x`; `  \- y` gets `  - y`; a line `a \- b` (not at line start) has no finding. Must fail now. Only this file. You cannot run tests; read carefully.

=== W48.28
In `packages/tylog_core/lib/src/page_format.dart` add the finding code `escaped-bullet` (description `Escaped dash shows as text, not a bullet`, next to `plus-bullet` ~line 81 and its detector ~128): a line matching `^(\s*)\\- ` gets the fix `$1- ` + rest. Failing tests: the `escaped-bullet` tests in `packages/tylog_core/test/page_format_test.dart`. Read carefully for type errors.

=== W48.29
Edit `USER_MANUAL.md`: in the editor section add a short "Lists" part (plain language, 6-10 lines): Enter continues a list at the same level; Enter on an empty item moves it out one level, and on a top-level empty item leaves the list; type `- ` (or `* `, `1. `) at the start of a line to start a list; Indent and Outdent buttons sit right after Undo/Redo, Tab and Shift+Tab on a keyboard; indenting a text line under a bullet nests it in that bullet, under plain text it becomes a sub-bullet; typing `#` opens tag suggestions. In the sync section add one sentence: on Windows, files whose names Windows cannot use are skipped on this computer and listed on the Sync screen; they stay on the server. Edit only these parts.

=== W48.30
Add to `CHANGELOG.md` under an `## Unreleased` heading at the top (create it if missing, keep the file's existing style): Windows sync skips names Windows can't store instead of stopping; new notes never get `: * ? " < > |` in file names; a picture inside a text line gets its own line; lists: Enter keeps the level, empty item steps out, `- ` starts a list, Indent/Outdent visible, indent capped at one level, text nests under bullets, tag at a bullet start works, keyboard paste makes lists; `#` opens tag suggestions. One line each. Edit only CHANGELOG.md.
