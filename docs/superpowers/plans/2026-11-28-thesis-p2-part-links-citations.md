# Thesis P2: links to part of a page, citations as links

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A note can link to one section of a chapter or one marked passage of a paper; the target shows which thoughts point at which part; `@key` and `#cite(<key>)` open the paper page, and a paper page lists where it is cited.

**Architecture:** Links stay `#tylog.ref-note(target, ...)` with an optional `heading:` (exists) or new `label:` (a passage id). Per-part backlinks are computed from the linking notes' sources, which the linked-references panel already reads, so the index schema does not change. Citations resolve through `properties.citekey` on paper pages.

**Tech Stack:** Flutter app (`lib/`), `tylog_core` scanner, Typst helper (`typst/tylog/lib.typ`).

**Spec:** `docs/superpowers/specs/2026-11-28-thesis-in-vault-design.md` (section P2).

## Global Constraints

- Writer tests compile their Typst output; every new test fails before its fix.
- Thesis project files (`projects/thesis/thesis/**`) are never written by the app.
- Helper changes follow the package version bump and `test/package_release_machinery_test.dart`.
- No deploy until the phase ends; Mac + A24 device check at the end.

## Review Focus

1. A heading that appears twice in a chapter: the link opens the first; the picker shows both with their parent so the user can tell them apart.
2. A passage id that no longer exists on the page (passage deleted): opening the link opens the page and says the passage is gone.
3. A link to a heading whose text was edited: page opens at the top with "Heading … not found" (exists today), never a crash.
4. `@key` with no paper page: offer to create it, never a silent no-op.
5. A note citing a key twice: "Cited in" lists it once.

---

### Task 1: `label:` on ref-note and opening at a part

**Files:** `typst/tylog/lib.typ`, `typst/vault/tylog.typ` (re-export unchanged), `lib/app_mobile/navigation_flow.dart`, `lib/controlled_editor.dart` (`refNoteLabel`), tests `test/navigation_part_link_test.dart` (new), `packages/tylog_core/test/...` compile test.

- [x] `ref-note(target, heading: none, label: none, body)`; metadata carries `label` when set. Compile test: a page with `#tylog.ref-note("p", label: "p-p4-abc")[x]` compiles.
- [x] `refNoteLabel(String source) -> String?` beside `refNoteHeading`.
- [x] Opening a note with `label:` puts the caret on that `#tylog.passage(id: "<label>"` line; with `heading:` on the heading line; both scroll the editor so the line is visible. Missing label → snack "Passage not found".
- [x] Widget test: open a long page by a heading link and by a label link; the target line is on screen.

### Task 2: Link picker offers sections and passages

**Files:** `lib/app_mobile/magic_flow.dart`, `lib/controlled_editor.dart` (`MagicRequest.heading/label`, `applyMagicEdit`), new `lib/widgets/link_part_sheet.dart`, `packages/tylog_core` (`pageParts(String source)` → headings with level + passages).

- [x] `pageParts` returns headings (`=`…`======`, text, level) and passages (id, page, quote) in page order. Unit test on a chapter-like source and a paper page.
- [x] Note link: after choosing a page that has parts, a sheet offers "Whole page", each heading (indented by level), each passage (`p. N: “quote”`). Pages without parts insert at once, as today.
- [x] Inserted source: `#tylog.ref-note("id", heading: "H")[Title › H]` / `#tylog.ref-note("id", label: "pid")[Title, p. N]`; compile test.

### Task 3: Backlinks per part

**Files:** `lib/controlled_editor.dart` (`mentionExcerpts` → also the part), `lib/widgets/linked_references.dart`.

- [x] `linkParts(String source, Set<String> targets)` → for each ref-note to a target: `(heading?, label?)`. Unit test.
- [x] Linked references on a page group linking notes under "Whole page", each heading, each passage, with counts. Widget test on a chapter with two section links and one whole-page link.

### Task 4: Citations open paper pages; "Cited in"

**Files:** `packages/tylog_core/lib/src/scanner.dart` (`_citations` also `#cite(<key>)`), `lib/app_mobile/navigation_flow.dart` (`_handleAtomSource`), paper page view (`lib/app_mobile.dart` near "Thoughts elsewhere").

- [x] `_citations` returns keys from `#cite(<key>)` and `#cite(<a>, <b>)`; scanner test. Bump `kVaultIndexVersion`.
- [x] Tapping `@key` or `#cite(<key>)` in read mode opens the note whose `properties.citekey == key`; none → "No paper page for key — create?" creates one with the bib title when known.
- [x] Paper pages show "Cited in" (notes whose `citations` contain the citekey, deduped, with chapter titles). Widget test.

### Task 5: Project bibliography in picker and preview

**Files:** `lib/workspace_controller.dart`, `lib/app_mobile.dart` (`_typstFiles`, `_previewSource`), `lib/app_mobile/share_flow.dart` (`_chooseCitation`).

- [x] For each Typst project, `<dir of main>/references.bib` (if present) is loaded as `projectBibSource`, offered in the citation picker and registered for preview. Test: citation picker lists a thesis bib key.

### Task 6: Phase end

- [x] `flutter analyze`, full `flutter test`, `dart test packages/tylog_core` (native reader test last run for 0e9d31b8, not rerun).
- [ ] (citations and section link verified on the A24; passage link untested on device: no marked passages yet) Release builds on Mac + A24: daily link to a chapter section opens and scrolls there; passage link opens the paper at the passage; `@key` in a chapter opens the paper page; "Cited in" lists the chapter.
- [x] CHANGELOG (Unreleased), activity plan, tick this plan.
