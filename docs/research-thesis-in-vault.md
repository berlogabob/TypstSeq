# Thesis inside the vault: research notes

## What this means for TyLog

1. Draft-only notes: define one `note[...]` function in `template.typ` that renders only when `sys.inputs.final` is not `"true"`. No package; chapters stay plain Typst. The PDF build adds `--input final=true`.
2. Use relative imports (`../template.typ`) in chapters, and keep `references.bib` beside `main.typ`. Compile with the thesis folder as root. TyLog should preview a chapter through a generated wrapper that imports the template, includes the chapter and adds the bibliography, because a bare chapter has no bibliography in scope.
3. Map notes to the outline by structure: `chapters/NN-*.typ` are the sections, quick ideas go in the daily note as a link to the chapter section, and the section holds a `note[...]`. This is the Longform (index note + scene notes) and Scrivener (Draft vs Research) model.
4. Citations: pin Better BibTeX keys, make each paper page's filename equal the citekey, and resolve `@key` in `.typ` to that page. Logseq's Zotero integration already works this way.
5. Git: keep the repo inside the vault, but exclude `.git/` from Nextcloud sync (or do not sync the working copy). GitHub is the source of truth, and the phone edits `.typ` files only. Sources on this are forum-level, not official.

## 1. Draft-only notes

Typst passes string values with `--input key=value`, available as `sys.inputs.key` ([sys docs](https://typst.app/docs/reference/foundations/sys/)). Values are always strings, so test `== "true"`.

Packages exist but couple chapters to a dependency:
- `drafting` (v0.2.2, Unlicense) gives margin and inline notes. Hide them with `#set-margin-note-defaults(hidden: true)`; it needs Typst 0.13+ ([Universe](https://typst.app/universe/package/drafting)).
- `zebra-notes` (v0.1.0, MIT) hides all annotations with one `#zebra-final()` line ([Universe](https://typst.app/universe/package/zebra-notes)).
- `deixis` (v0.2.0, MIT, needs Typst 0.15) puts review comments in a series and omits it in final builds. Its page shows `--input final=false/true` ([Universe](https://typst.app/universe/package/deixis)). The page does not say how `sys.inputs` maps to `omit`.

Recommendation: a ~5-line `note` helper in `template.typ`. I did not find a primary source for this exact pattern. It follows from `sys.inputs` plus ordinary Typst conditionals, and I have not compiled it. A `//` comment is the zero-code fallback: it never renders, but it is never visible in a preview either.

TyLog's editor would need to treat `#note[...]` as a styled block. Margin notes (`drafting`) need page geometry that a phone preview may not honour.

## 2. Multi-file projects

Relative paths resolve from the file that calls the function. A leading `/` is absolute and resolves from the project root. By default the root is the folder of the main file, and `--root` changes it. The main file must lie inside the root, and nothing outside the root is reachable ([path docs](https://typst.app/docs/reference/foundations/path/)). The CLI help describes `--root` as "the project root (for absolute paths)" ([args.rs](https://raw.githubusercontent.com/typst/typst/main/crates/typst-cli/src/args.rs)).

Consequence: an absolute `/template.typ` in a chapter only works if the compile root is the thesis folder. If TyLog compiles with the vault as root, it breaks. Relative paths work under any root that contains both files.

Standalone chapters: the bibliography docs say citing needs a bibliography in the document ([bibliography](https://typst.app/docs/reference/model/bibliography/), [cite](https://typst.app/docs/reference/model/cite/)). They do not say what a missing one produces, so test this on the real thesis. Expect a failed compile or unresolved `@key`. Neither page describes a per-chapter preview pattern. A wrapper file that includes the chapter and sets the bibliography is my inference, not a documented practice. Per the bibliography docs, one `#bibliography` serves citations from the whole document, so `main.typ` keeps the only real one.

## 3. Long-form writing in a PKM

- Longform (Obsidian) finds projects by a `longform` frontmatter key on an index note. The index lists scenes as separate notes, which can be reordered or nested. Drafts are separate projects with the same title, and compile steps assemble the manuscript ([repo](https://github.com/kevboh/longform)). This matches the `main.typ` + `#include` structure.
- Scrivener's Binder has three roots: Draft (text only, compiled on export), Research (any media) and Trash ([Scrivener help](https://scrivener.tenderapp.com/help/kb/features-and-usage/the-three-root-folders)). Map Draft to `chapters/` and Research to paper pages and daily notes.
- Ahrens distinguishes fleeting, literature and permanent notes; fleeting notes are reviewed about daily and either turned into permanent notes or discarded ([zettelkasten.de](https://zettelkasten.de/posts/concepts-sohnke-ahrens-explained/)). The daily note is the fleeting inbox. A supervisor remark becomes a link into a section and is then cleared.
- Sources were thin on how Ahrens or Luhmann go from notes to outline. Secondary summaries only; I did not read the book. I found no primary Logseq thesis workflow beyond a forum post ([Zotero > Logseq > Zettlr > Word](https://discuss.logseq.com/t/my-zotero-logseq-zettlr-word-workflow/8900)).

## 4. Citation keys as links

- Better BibTeX keys are deterministic and conservative: changing the formula does not change existing keys unless you Refresh, and keys can be pinned. The default formula is `auth.lower + shorttitle(3,3) + year`. It drag-drops `[@citekey]` for Markdown. It does not mention Typst ([docs](https://retorque.re/zotero-better-bibtex/citing/)). Typst uses `@key` natively, so the BibTeX keys work unchanged.
- Logseq's Zotero integration creates a page titled with the citekey, with metadata and a PDF link. A forum user notes the citekey-as-title setting does not work without pinned keys ([Logseq blog](https://blog.logseq.com/citation-needed-how-to-use-logseqs-zotero-integration/), [forum](https://discuss.logseq.com/t/logseq-and-zotero-integration/35009)).
- Obsidian's Citations plugin uses a note title template such as `@{{citekey}}`, with variables like citekey, title, DOI and year. Zotero Integration imports from a template at import time only ([Citations plugin](https://community.obsidian.md/plugins/obsidian-citation-plugin), [forum thread](https://forum.obsidian.md/t/zotero-integration-import-templates/36310/105)).

All of these name the note after the key. TyLog can do the same: page `@key`, and a `@key` in a chapter is a link target. This is search-result-level evidence, not read from plugin docs.

## 5. Git inside a Nextcloud folder

I found no official Nextcloud or Dropbox guidance. The Dropbox help URL I tried returned 404.
- Nextcloud forum: one thread on repos in synced folders reports conflicts and traffic; a participant calls working on a synced copy while pushing to a server risky ("here be dragons"). Excluding repos left empty folders on other machines, and whether the exclusion persists across devices was unanswered ([thread](https://help.nextcloud.com/t/how-do-you-manage-git-repos-inside-nextcloud-two-way-synced-files/249437)).
- Failure mode: iCloud renamed ref files in `.git/refs/heads` with numbered suffixes and git failed with `bad object refs/heads/main 2` ([write-up](https://dev.to/architchandra/a-side-effect-of-storing-a-git-repository-in-icloud-drive-7ed)). The same class of corruption is reported for OneDrive ([Microsoft forum](https://techcommunity.microsoft.com/discussions/onedriveforbusiness/onedrive-is-corrupting-my-git-repositories/3898283)).
- Ignoring `.git/` is done in the desktop client's "Edit Ignored Files" list, which writes `sync-exclude.lst`. One user's `.git/` ignore still synced under an older client ([forum](https://help.nextcloud.com/t/how-to-ignore-directories-in-ubuntu-client/126814)).
- Safer patterns, from the same sources: sync a bare repo, or a snapshot with `.git` excluded and the remote on GitHub. Syncing only the working tree means one machine commits, and the phone must never run git.

## 6. Supervisor feedback

- typst.app web-app comments are anchored to text, need reviewers to have a Typst account with Review or Write access, need the owner on Pro, and do not appear in the PDF ([docs](https://typst.app/docs/web-app/comments/)).
- `deixis` offers author/status review comments that disappear in the final build ([Universe](https://typst.app/universe/package/deixis)).
- I found nothing primary on diff PDFs for Typst (no latexdiff equivalent). Git diff on `.typ` source is the available option. Thin on sources.
