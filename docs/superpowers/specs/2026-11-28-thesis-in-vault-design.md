# Thesis, papers and notes in one vault — design

After approval this file is copied to `docs/superpowers/specs/2026-11-28-thesis-in-vault-design.md`, committed, and the writing-plans skill turns it into per-phase plans.

## Context

TyLog started as a paper reader and Logseq alternative for writing thoughts and thesis ideas. Today the three parts live apart:
- **Papers:** 72 PDFs in `~/Nextcloud/Notes/thesis Andrey Dyakov/articles/`. The phone app can't see them.
- **Highlights:** kept in each device's local SQLite (`annotations`). They don't sync, can't be linked and don't show in the graph.
- **Thesis:** a separate git repo (GitHub remote), outside the vault.

The user wants one source of truth:
- read papers on the phone (mostly) and the Mac;
- write thoughts linked to a paper or one passage;
- edit chapters in the app, with notes placed where they belong in the table of contents;
- quick ideas and supervisor remarks go in the daily note, linked to a chapter section;
- later, ask and tell the app things in plain words.

Research: `docs/research-pdf-reading-annotation.md`, `docs/research-thesis-in-vault.md`, `docs/research-natural-language-hmi.md`.

## Decided with the user

- **Location:** the whole thesis folder moves into the vault as `projects/thesis/` (including private emails, the guide repo and the archive).
- **Devices:** reading happens on the phone and the Mac, mostly the phone.
- **Paper page order:** the user's own thoughts first, then the marked passages. PDFs stay PDFs, with no conversion to Typst.
- **Phase order:**
  1. move + paper pages + highlights
  2. passage/section links + citations
  3. draft notes + build
  4. plain-language ask and tell
- **Who implements:**
  - codex CLI (`gpt-6-luna`, or `gpt-6-terra` for harder steps) does multi-file edits and tests.
  - Ornith 1.5 35b on Unsloth Studio (`pi-run.sh`, 64k context) writes new small files.
  - Claude coordinates, runs the Flutter gates and reads every diff.

## Goals, non-goals, anti-goals

**Goals:**
- One vault holds the thesis, its papers, highlights and notes.
- Highlights sync and can be linked.
- Chapters can be edited and built from the app.

**Non-goals:**
- PDF→Typst conversion.
- PDF reflow (v1 has a text view instead).
- Zotero integration.
- AI writing thesis prose.
- Cloud models.
- Converting the folder's 12 `.md` notes. They sync but stay invisible; later via the existing Markdown import.

**Anti-goals** (each one is a failure even if everything else works):
- `typst compile thesis/main.typ` stops producing the same PDF.
- The app writes TyLog headers, imports or `tylog.*` calls into thesis files.
- A highlight is lost.
- An AI edit lands without the user accepting it.
- Private files leave the user's own machines and Nextcloud.

## Approaches

- **Chosen: the thesis is a normal vault project.**
  - The app learns one new primitive, the *Typst project*.
  - Highlights become Typst blocks on paper pages.
  - Links gain passage/section targets, and `@key` becomes a link.
  - Everything is plain files, so it syncs, links and reads without the app.
- **Dropped: highlights stay in SQLite and are synced or exported.** The database doesn't sync (the index doesn't either), and the data can't be read without the app.
- **Dropped: read in Zotero and import.** It means a second app, a second sync and cloud storage, while the user wants to read in TyLog.

## Design

### The Typst project primitive (P1, used by every phase)

**Config:** `_system/settings/typst-projects.json`, for example `[{ "root": "projects/thesis", "main": "thesis/main.typ" }]`.

**Rule inside a project root:**
- A `.typ` file **with** a TyLog header is a normal note. Paper pages are like this.
- A `.typ` file **without** a header is a *project file*:
  - The scanner indexes it with an id taken from its relative path, a title from its first `= heading` (or the file stem), and kind `chapter` under `chapters/`, `typst-file` otherwise.
  - It raises no `metadata-fallback`, `metadata-query-failed` or duplicate-id problems.
  - It is never written by the Problems-screen fixes (`_convertToManagedHeader` and `_repairArticles` in `lib/app_mobile/knowledge_flow.dart:214-317`).
  - The editor never inserts `tylog.*` calls into it. Link autocomplete there offers only `@key` citations, plus a one-line hint: "link from the note to the chapter instead".

**Sync exclusion:** in `packages/tylog_core/lib/sync_paths.dart:7-13`, skip any path segment equal to `.git`, `.rag` or `build`. Every caller (`nextcloud_sync.dart`, `webdav_client.dart`, `index_donor.dart`) picks this up, and the client stops walking into those folders. Excluding `.rag` and `build` vault-wide is acceptable because neither name is used elsewhere; the builder confirms this with a vault scan.

**Index version:** bump `kVaultIndexVersion` so cached facts are rebuilt.

### P1 — Move, paper pages, highlights on the page

**1. Ship before moving.** The guards above go out in a build installed on the Mac, the A24 and the P30 before any file moves. Same lesson as the sync deletion fix: deploy the phone fix first.

**2. Move.**
- Back up `thesis Andrey Dyakov/` as a tgz in `~/.tylog/backups/`.
- Then `mv` it to `~/Nextcloud/TyLogVault/projects/thesis/`, with the Nextcloud desktop client running.
- Check on the server that it arrived as a move, not a 272 MB re-upload.
- Write the project config.
- `git status` must show no changes. The relative compile path is unchanged.
- Update `README.md` in the repo with the new path.

**3. Paper pages.**
- One page per `references.bib` entry: `projects/thesis/papers/<citekey>.typ`.
- Header fields:
  - kind `paper`
  - id in the app's `YYYYMMDD-HHMMSS-slug` format
  - title from the bib entry
  - aliases: the citekey
  - `properties: (citekey:, doi:, year:, authors:)`
- Body:
  - the attachment line `#tylog.attachment("/projects/thesis/articles/<file>.pdf", kind: "file")[PDF]`, so the existing `fileRefs` and Linked files panel work;
  - `= My thoughts`;
  - `= Marked passages`.
- PDFs are matched to bib entries by first-author surname + year + title words. Unmatched PDFs and entries go to a review list for the user, never guessed. Entries without a PDF still get a page.
- **Generator** (one-off tool in `tool/`):
  - writes create-only into a staging folder and compile-checks every page;
  - the user reviews, then the pages are copied into the vault;
  - it refuses to overwrite;
  - it can be re-run when the bib grows.

Add `paper` with `fields: [citekey, doi, year, authors]` to `kCoreOntology` (`packages/tylog_core/lib/src/ontology.dart:35-72`).

**4. Highlight block.**
- New helper `highlight` in `typst/tylog/lib.typ`, re-exported from `typst/vault/tylog.typ`, following the `task`/`attachment` pattern (`#metadata((schema: 1, entity: "highlight", ...)) <tylog-highlight>`, then a view).
- Fields: `page` (1-based), `quote`, `prefix`, `suffix` (about 32 characters each), `comment: none`, `id`.
- The view is a quote block with "p. N" and the comment.
- `id` is readable plus random, e.g. `baddeley2000-p4-a3f`.
- This is a helper package change, so it follows the version bump and release checks (`package_release_machinery_test.dart`).

**5. Reader** (`lib/pdf/`).
- **Save highlight** appends a block under `= Marked passages` of the paper page whose attachment is this PDF. It uses `workspace.mutateNote` (`lib/workspace_controller.dart:1654`) with an append in the style of `appendComment` (`audio_note_doc.dart:167`). If no paper page exists, it offers to create one, titled from the filename.
- **Drawer:** reads highlights from the page (the source of truth).
- **Re-anchoring:** page → exact quote → fuzzy prefix/suffix. This extends `reattachAnnotation` (`annotation_reattach.dart:21`). Offsets are only a cache hint.
- **New entry point:** open at `(page, quote)`, with no version id needed. Tapping a highlight line on the paper page uses it.
- **After saving:** a toast offers "Comment" and "New note from passage". The new note is prefilled with a link to the passage (the syntax lands in P2; in P1 the link targets the paper page).
- **Text view:** a toggle shows the current page's extracted text (`source_versions.pagesJson`) at phone width. Highlighting from the text view gives quote, prefix and suffix the same way.
- **Migration:** the existing SQLite annotations whose source PDF matches a paper page are appended once as blocks. The rest stay, listed on the paper page.
  - Each device migrates its own database, because the databases don't sync.
  - Skip any block whose page and quote already exist on the page. That makes migration idempotent and stops duplicates when several devices migrate.
- **Concurrent edits:** two devices appending to the same paper page before a sync go through the existing sync conflict flow, which keeps both versions, so no highlight is lost. The builder adds one test for this case.
- **One PDF, several pages:** if more than one paper page attaches the same PDF, the first save asks which page should get the highlight and remembers the choice on the paper page (property `pdf-primary`).

**6. Paper page view.** For kind `paper`, the linked references panel (`lib/widgets/linked_references.dart`, built at `lib/app_mobile.dart:2874`) shows above the body, titled "Thoughts elsewhere". Together that gives thoughts elsewhere → my thoughts → marked passages.

### P2 — Links to part of a page, citations as links

**Sections:** reuse the existing `heading:` parameter on `ref-note` (`typst/tylog/lib.typ:59-68`; opening is handled in `navigation_flow.dart:366`). The builder checks that it actually scrolls, not only selects. Example in a daily note: `#tylog.ref-note("<chapter id>", heading: "Memory models")[2.3]`.

**Passages:** add a `label:` sibling that points at a highlight `id`. Opening a paper page with a label scrolls to that block; tapping the block opens the PDF there.

**Picker:** the link picker offers headings and highlights of the chosen page.

**Backlinks per part:**
- `mentionExcerpts` (`lib/controlled_editor.dart:175`) also returns the heading or label each link points at.
- A chapter groups linked thoughts by section; a highlight shows its own count.
- No index schema change is needed beyond the outgoing-link fragment: keep `heading`/`label` in `NoteRef.outgoingLinks`, currently dropped by `_targets()` in `scanner.dart`.

**Citations:**
- Tapping `@key` or `#cite(<key>)` in read mode opens the paper page whose `properties.citekey` matches. This is a new branch in `_handleAtomSource` (`navigation_flow.dart:79`). A missing page offers to create it.
- `_citations()` (`scanner.dart:1929`) also indexes `#cite(<key>)`.
- The paper page shows "Cited in": the chapters and sections, built from `NoteRef.citations`.

**Bibliography:** register `projects/thesis/thesis/references.bib` for the citation picker and preview, next to the `_system` bib files (`workspace_controller.dart:877`, `app_mobile.dart:1348-1374`).

### P3 — Draft notes in chapters, build from the app

**Draft notes:**
- `template.typ` gets `#let draft(body) = if sys.inputs.at("final", default: "false") != "true" { block(...)[#body] }`.
- Chapters `#import "../template.typ": draft` and write `#draft[...]` where the note belongs.
- The editor shows `#draft[...]` as a styled, editable callout in project files.
- The name `draft` is my call, to avoid clashing with `tylog.note`.
- Plain Typst only, with no package.

**Compile:** project compile uses the main file's directory as the virtual file-system root. That root lets `template.typ`, `chapters/…` and `references.bib` resolve the same way the CLI does. Generalise `exportReportPdfStorage` (`lib/report.dart:93-159`):
- lazy-load each requested file from `<root>/<path>`;
- add an `inputs` parameter (the Rust `compile` already takes inputs: `rust/src/api/typst.rs:217`);
- skip `withPaper`.

**Chapter preview:** a generated wrapper (template + `#include` chapter + `#bibliography`) compiled with that root, so `@key` resolves.

**Build thesis:**
- An action on the project, with Draft or Final.
- It writes `outputs/thesis/thesis-draft.pdf` or `thesis-final.pdf`. `outputs/` syncs; `build/` doesn't.
- The Mac CLI keeps working. The README gets `--input final=true` for the final build.

### P4 — Ask and tell (outline; detailed design written when P3 ends)

**Ask** (text or voice):
- Retrieval reuses `lib/retrieval` and `hybrid_search.dart` (rank fusion already exists).
- Chunks change to section-sized pieces, prefixed with "page > heading", and each highlight becomes its own chunk.
- At most 5 chunks go to the Studio model.
- Every sentence carries a tappable source. "Nothing found" when retrieval is empty.

**Tell** ("add this idea to 2.3"): becomes a proposed change in a suggestion queue, the same accept/reject model as enrich (`enrich.dart`, `enrich_review.dart`). Accepting is one undoable write. Nothing is written before that.

**Voice:** the existing audio-note pipeline (ru/en/pt) transcribes, files an inbox note, and suggests where to route it.

**Evaluation:** a gold set of about 20 questions with known source passages, scored for citation precision and faithfulness, before the user relies on it.

The assistant retrieves and proposes; it never writes thesis prose.

## Constraints

- **Writer tests compile their Typst output**, not just parse it. Every new test must fail before its fix.
- **The real vault is touched only by:** the move (after backup and user go-ahead), the generator's reviewed copy, and the app itself.
- **Devices:** on the P30 only `org.tylog.tylog.profiletest`. No `flutter drive`, no `svc power stayon`. Install by USB. No APKs through Nextcloud.
- **Releases:** no deploy until a phase ends. No release while a found issue is open.
- **Models:** local only. The enrich worker never reads `projects/` today (`tool/enrich_worker.py:537-547`); keep it that way unless the user asks.
- **Nextcloud:** no Nextcloud client restarts without asking.

## Calls I made (user to check)

- **Draft notes:** named `#draft[...]`, not `note`.
- **Build output:** the app writes the built PDF to `outputs/thesis/`, because `build/` doesn't sync.
- **Paper page layout:** linked references sit above the body, titled "Thoughts elsewhere".
- **Sync exclusion:** `.git`, `.rag` and `build` are skipped vault-wide.
- **Paper pages:** live in `projects/thesis/papers/`. The PDFs stay in `articles/`.
- **Migration:** existing device highlights are migrated per device, with duplicates skipped.

## Left to the builder

- Exact JSON shape of the project config.
- Generator language (Dart sharing the core page writer is preferred).
- Highlight id random part.
- Text-view layout.
- Matching thresholds.
- How heading scroll is implemented.
- Wrapper file location (memory only, not written to the vault).

## Verification

**P1:**
1. `typst compile thesis/main.typ` before and after the move, comparing `pdftotext` output: it must be identical.
2. Flutter gates:
   - `flutter test` for scanner project mode, sync exclusion and Problems guards;
   - `dart test packages/tylog_core`;
   - `flutter analyze`;
   - `dart format`.
3. A highlight test compiles a page with a new block.
4. On the A24: the phone receives `projects/thesis/` without `.git`, `.rag` or `build`.
5. Open a paper, save a highlight in both PDF and text view, and see it on the page on the Mac after sync.

**P2:**
1. A daily link to a chapter heading opens and scrolls there.
2. A passage link opens the paper at the block, and then the PDF.
3. `@key` in a chapter opens the paper page.
4. "Cited in" lists that chapter.

**P3:**
1. The draft build shows `#draft` notes; the final build doesn't.
2. The app-built final PDF's text matches the CLI-built one.
3. A chapter preview renders citations.

**P4:** the gold-set scores are reported before rollout.
