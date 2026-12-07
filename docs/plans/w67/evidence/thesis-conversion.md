# Thesis folder -> TyLog format (W67.T-1, read-only research)

Headline: only 26 of 131 `.typ` files lack a header (16 notes, 2 thesis entry/template, 8 chapters); the 105 paper files already have one. The chapters must NOT get `tylog.note` as it is today: it applies `theme.document` (`set page(margin: 2cm)`, `set heading(numbering)`, font), which would override the thesis template. A header-only variant is the prerequisite.

Method: file listing, `git status`, `grep` inside `projects/thesis/`, and one `typst compile` of a COPY of `thesis/` in the session scratchpad (40 pages). Nothing under `projects/thesis/` was written.

## 1. Inventory
- Files: 131 typ, 109 pdf, 60 md, 49 png, 28 sample, 23 eml, 15 tex, 6 json, 6 docx, 4 xml, 4 jpg, 3 bib, 2 zip, 2 url.
- Folders (files): `materials` 217, `papers` 105 (all `.typ` bib entries), `articles` 78 (PDFs + README.md), `notes` 27 (16 `.typ`, rest `.md`), `archive` 14, `thesis` 12, `build` 1 (`thesis.pdf`, git-ignored), `tools` 1 (`thesis_rag.py`). Also `.git`, `.gitignore`, `.gitmodules` (submodule `materials/sources/IADE-dissertation-guide`), `.rag/` (ignored), `PLAN.md`, `README.md`.
- Git: own repo inside the vault, 6 commits, last "README: folder now lives in the TyLog vault". 8 tracked files modified (`PLAN.md`, `articles/README.md`, `notes/IADE-dissertation-guide-compliance.md`, `thesis/main.typ`, `template.typ`, `references.bib`, chapters 00 and 02); 16 untracked (15 notes `.typ`, `papers/`). The thesis is being edited live; a conversion competes with those edits.
- Build entry: `thesis/main.typ` (`#import "template.typ": thesis`, `#show: thesis.with(...)`, eight `#include "chapters/NN-*.typ"`, `#bibliography("references.bib", style: "apa")`). Compiles from its own folder as root: 40 pages.
- Imports: chapters have no imports; `template.typ` sets page (A4, 25 mm, page numbers), heading numbering "1.1", and a title page.
- Hermes-specific: 16 `notes/*.typ` written by Hermes (dated `2026-11-2x`, plain Typst with `#set document/page/text`, no header); `notes/thesis-recording-rule.typ` records the rule "always save files for thesis work"; `tools/thesis_rag.py` + `.rag/` are a retrieval index. `PLAN.md` and `README.md` are the governing docs.

## 2. Scan status
- Scan as notes already: the 105 `papers/*.typ` (kind "paper", ids like `20261128-183458-alizadeh2023flash`, `aliases` = citekey, citekey/doi/year in properties).
- `missing-note-header` (26, matches the review-queue count): 16 `notes/*.typ`, `thesis/main.typ`, `thesis/template.typ`, 8 `thesis/chapters/*.typ`. Cause: no `#show: tylog.note.with(...)` and no `/_system/tylog.typ` import.
- Not scanned at all: 60 `.md` files (notes, plan, README, guides). The app indexes `.typ` only, so PLAN.md and `notes/*.md` are invisible; whether to convert them is an open question.

## 3. Conversion spec
- `notes/*.typ` (16): prepend the standard two lines (`#import "/_system/tylog.typ" as tylog` and `#show: tylog.note.with(id, title, kind: "note", date, tags: (), aliases: (), project: "thesis", properties: ())`). Title = the first `= ` heading; date from the filename prefix when present; id `YYYYMMDD-HHMMSS-<slug>` from file mtime, written once and never regenerated. The body stays byte-identical. Their own `#set page/text` lines come after the header, so they win inside the show scope; verify by compile (page count of a PDF before/after per note).
- Chapters (8), `main.typ`, `template.typ`: do NOT use `tylog.note` (page, heading and font overrides break the template, and a nested `<tylog-note>` per include is noise). Preferred: a header-only `tylog.meta` (same `metadata(...) <tylog-note>`, identity transform) added to the package/helper, then one line per chapter: `#tylog.meta(id: "thesis-ch01", title: "Introduction", kind: "chapter", project: "thesis")`. Chapter body, `references.bib`, `#include` lines and `main.typ` order stay byte-identical. Fallback if no helper change is wanted: leave the 10 files headerless and suppress the issue for `projects/thesis/thesis/` (accept-card style ignore).
- Compile root: a chapter importing `/_system/tylog.typ` needs `--root` = the vault, while today it compiles with root = `thesis/`. Any build script must pass `--root`. Alternative: the metadata helper is inlined (`#metadata((...)) <tylog-note>`, no import), which keeps the folder self-contained and compile-neutral. Recommended.
- `parent`: the header has `project`, not `parent`; use `project: "thesis"` for all, `kind: "chapter"` for chapters, `kind: "note"` for notes. Ordering of chapters stays in `main.typ`.
- Stable ids: derived once from the filename/slug and stored; Hermes must reuse the existing id on every edit and never regenerate it.
- `.md` files: untouched unless the user wants them as notes (then a conversion to `.typ` with the same header, separate decision).
- Exclusions: `papers/` (already converted), `materials/`, `articles/` PDFs, `archive/`, `.git`, `.rag`, `build/`.

## 4. Dry-run design
- Script `tool/thesis_convert.py` (this repo). Dry run is the default: reads the thesis folder, writes no file there, prints per file the unified diff (header insertion only) and a summary (26 files, +N lines). `--apply` is separate and refuses to run unless the git tree of `projects/thesis` is clean (8 modified, 16 untracked today) or `--allow-dirty` is given.
- Backup: `~/.tylog/backups/thesis-<date>/` as a full copy of `projects/thesis` without `.git`, `materials`, `.rag`; the manifest holds a sha256 per file.
- Proof before apply: copy the folder to a temp dir (not the vault), apply there, `typst compile thesis/main.typ` before and after, require equal page count and identical text extraction (`typst query`/pdftotext diff empty); each converted note compiled alone with `--root` = a vault copy; run `scanNote()` on the converted files and require `missing-note-header` = 0.
- Rollback: restore from the backup using the manifest (hash check per file), plus `git checkout` on tracked files if the tree was clean at apply time.
- Hermes quiet window: apply only while Hermes is idle (no open write in the last 10 min via mtime), because it writes the same folder.

## 5. Hermes contract
- Every new file under `projects/thesis/notes/` starts with the import line and `tylog.note.with(...)` header (same shape as `papers/*.typ`; fields id, title, kind, date, tags, aliases, project: "thesis", properties). The id is generated once at creation (`YYYYMMDD-HHMMSS-<slug>`) and kept on every later edit.
- Chapters keep the meta line only; Hermes never changes `template.typ` or `main.typ` structure without the user.
- Never rewrite or delete existing thesis files wholesale; surgical edits only (memory: Hermes thesis folder).
- Shared contract with the article pipeline (header bytes, status vocabulary, marker): memory note "article-pipeline is the LLM producer" and `docs/` format spec; the thesis notes follow the same header bytes.

## 6. Proposed rows (10-15 min each, later wave, after approval)
1. Add inline `tylog-meta` helper (no import) and a core test that a file with only that metadata scans as a note (no `missing-note-header`).
2. `tool/thesis_convert.py` dry run: list + unified diff for the 16 notes (test on fake folder).
3. Same script: chapters/main/template meta line, with compile-equality check on a fake thesis.
4. Backup + manifest + rollback functions and tests.
5. `--apply` guards (clean git tree, Hermes idle) and tests.
6. Manual: dry run on a copy of the real folder; page count before/after; show the user the diff.
7. Manual (after approval): apply, run scanner, confirm 0 missing headers, bump nothing in the app.
8. Hermes instruction update (the contract above) in the Hermes config the user points to.
9. Optional: `.md` notes -> `.typ` conversion (needs a decision).

Open questions for the user:
- Chapters: inline metadata helper (recommended) or leave them headerless and ignored?
- Convert the 60 `.md` files, or keep them as plain files outside the index?
- Commit the 8 modified + 16 untracked files in the thesis git repo first, so the conversion is one clean diff?
- Chapter ids: `thesis-ch01-...` readable ids or generated timestamp ids?
