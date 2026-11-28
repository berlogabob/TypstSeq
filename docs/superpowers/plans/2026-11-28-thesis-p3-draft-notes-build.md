# Thesis P3: draft notes in chapters, build from the app — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Write `#draft[...]` notes inside thesis chapters, preview a chapter with its template and citations, and build the thesis PDF (draft or final) from the app.

**Architecture:** A Typst project compiles with the main file's directory as the compiler root; files load on request from `<root>/<path>` (the report-export loop, generalised). Chapter preview is `main.typ` with only the open chapter's `#include` kept, compiled against preloaded project files. `draft` is plain Typst in the project's `template.typ`, hidden when `sys.inputs.final == "true"`.

**Tech Stack:** Flutter (material_ui), typst_flutter (Rust Typst via FRB), tylog_core.

**Spec:** `docs/superpowers/specs/2026-11-28-thesis-in-vault-design.md` (P3 section).

## Global Constraints

- `typst compile thesis/main.typ` (CLI, from `projects/thesis`) must keep producing the same PDF text after the template change (`pdftotext` diff empty).
- The app never writes TyLog headers, `/_system/tylog.typ` imports or `tylog.*` calls into project files.
- Build output goes to `outputs/<project>/<project>-draft.pdf` / `-final.pdf`; `build/` does not sync.
- Real-vault writes: backup to `~/.tylog/backups/` first; the thesis repo's own git is not committed by us.
- Writer tests compile their Typst output; every new test fails before its fix.
- No deploy until the phase ends; A24 runs the real app (check `firstInstallTime` unchanged); P30 only `.profiletest`.

## Review Focus

- A chapter not listed in `main.typ` (new file) previews anyway: its `#include` is appended before `#bibliography`.
- A project file that is not a chapter (e.g. `template.typ`, `main.typ` itself) previews as the whole project.
- A requested path escaping the project root (`../../_system/x`) is refused, not read.
- A chapter with unsaved edits previews/builds with the editor text, not the file on disk (preview) and with the saved file (build saves first).
- Unbalanced `[`/`]` typed in the Draft sheet does not corrupt the chapter.

---

### Task 1: `draft` in the thesis template

**Files:**
- Modify (real vault, after backup): `~/Nextcloud/TyLogVault/projects/thesis/thesis/template.typ`
- Create: `test/fixtures/typst_project/` (`main.typ`, `template.typ`, `chapters/01-intro.typ`, `references.bib`) used by Tasks 2-3

- [x] Fixture template defines `#let draft(body) = if sys.inputs.at("final", default: "false") != "true" { block(fill: luma(245), stroke: (left: 2pt + orange), inset: 6pt, width: 100%, text(size: 0.9em)[*Draft:* #body]) }`; fixture chapter has `#draft[#lorem(900)]` and `@hitch2005`.
- [x] CLI check: fixture compiles with and without `--input final=true`; final has fewer pages.
- [x] Back up the real `template.typ`, append the same `draft`, compile `thesis/main.typ` before/after, `pdftotext` diff empty.

### Task 2: Project compile + Build PDF

**Files:**
- Create: `lib/thesis/project_build.dart`
- Modify: `lib/report.dart` (shared lazy-file loop), `lib/app_mobile/*` (page menu action)
- Test: `integration_test/typst_project_native_test.dart`, `test/project_build_test.dart`

**Interfaces:**
- Produces: `String projectDir(TypstProject p)` (dir of `root/main`); `String? projectFilePath(String dir, String requested)` (null when it escapes `dir`); `Future<({String path, Uint8List bytes, int pages})> buildTypstProject(VaultStorage storage, TypstProject project, {required bool finalBuild})` writing `outputs/<name>/<name>-{draft,final}.pdf`.

- [x] Unit test `projectFilePath`: `template.typ`, `/chapters/a.typ` map under dir; `../x`, `/../../_system/a` return null.
- [x] Native test: fixture project in a temp vault builds draft and final; final has fewer pages; both files exist at the output paths.
- [x] Implement by extracting the requested-files loop from `exportReportPdfStorage` into a function that takes `resolve(String requested) -> String? vaultPath`.
- [x] Page menu on a project file: **Build PDF** → Draft / Final → saves the note, builds, opens the PDF; a Typst error shows the message with **Explain error**.

### Task 3: Chapter preview with the project template

**Files:**
- Create: `lib/thesis/project_preview.dart`
- Modify: `lib/app_mobile.dart` (`_previewSource`, `_typstFiles`, project file preload on open)
- Test: `test/project_preview_test.dart`

**Interfaces:**
- Produces: `String projectPreviewSource(String mainSource, String chapterRel)` — `main.typ` with every `#include "…"` line except `chapterRel` removed; appends `#include "chapterRel"` before the first `#bibliography` (or at the end) when `main.typ` does not include it; `main.typ`/non-chapter files return `mainSource` unchanged. `Future<Map<String, Uint8List>> loadProjectFiles(VaultStorage, TypstProject)` — every file under the project dir except `build/`, `.git/`, files over 4 MB; keys `rel` and `/rel`.

- [x] Unit tests for `projectPreviewSource`: keeps template import, `#show`, the chapter include and bibliography; drops other includes; appends a missing include; unchanged for `main.typ`.
- [x] Preview of a project file: source = `projectPreviewSource`, files = project files with the editor text overriding the chapter, inputs `final: false`. Widget test with injected files asserts the compiled source.

### Task 4: Draft notes in the editor

**Files:**
- Modify: `lib/rich_editor/editor_widgets.dart` (chip icon/label), `lib/app_mobile/navigation_flow.dart` (tap), `lib/controlled_editor.dart` + `lib/app_mobile/magic_flow.dart` (Add to note → Draft note in project files)
- Test: `test/draft_note_test.dart`

- [ ] `#draft[...]` chip shows `Icons.edit_note` and the body text.
- [ ] Tap opens a **Draft note** sheet with the body; Save writes `#draft[<body>]`; a body whose brackets do not balance is refused with a message.
- [ ] Add to note → **Draft note** (project files only) inserts `#draft[]` and, when the chapter lacks it, `#import "<relative template>": draft` after any existing imports; refused with a hint when the template has no `#let draft(`.

### Task 5: Phase end

- [ ] `flutter analyze`, full `flutter test`, `dart test` in `packages/tylog_core`, native project test.
- [ ] App-built final thesis PDF text equals CLI-built (`pdftotext`), draft build shows a draft note, chapter preview renders citations (Mac + A24 release builds).
- [ ] CHANGELOG (Unreleased), activity plan, tick this plan, `graphify update .`.
