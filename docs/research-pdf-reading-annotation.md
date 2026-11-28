# PDF reading and annotation: how other tools do it, and what TyLog should store

## What this means for TyLog

1. Store each highlight as a block in the paper's `.typ` page, not in local SQLite: page number, exact quote, 32-char prefix and suffix, optional comment. The quote plus prefix and suffix is the part that survives re-extraction.
2. Give every highlight a short readable id label (Typst label, e.g. `<smith21-p4-a3f>`). Notes link to it with `link(<label>)` across files; do not rely on character offsets.
3. Keep offsets and page rects only as a cache hint (first thing to try, never the source of truth). Re-anchor by page, then quote, then fuzzy prefix/suffix search.
4. Do not build reflow in v1. Provide a "text view" of the current page from pdfrx's extracted text; defer GROBID/Marker to an optional desktop-side step.
5. Phone UX: long-press selects, one tap on a colour saves the highlight, a second tap on the resulting toast adds a comment or "new note from this passage" that pre-fills a link to the passage label.

## 1. How current tools store highlights

**Zotero.** Reader annotations live in Zotero's local SQLite database, not in the PDF; they appear in other readers only after exporting a copy with embedded annotations ([Zotero PDF reader](https://www.zotero.org/support/pdf_reader), [Annotations in database](https://www.zotero.org/support/kb/annotations_in_database)). They reach notes by drag or "Add to Note", and each quoted annotation links back to its PDF page ([PDF reader](https://www.zotero.org/support/pdf_reader)). I could not verify the annotation field schema (position, sortIndex) or mobile-app behaviour from those pages.

**Logseq.** Highlights go to a generated `hls__<pdf name>` page whose blocks hold the quote and a page property; the geometry is in an `.edn` file in assets (per a [community report](https://discuss.logseq.com/t/pdf-annotation-in-logseq/1427) and the [forum thread on the `hl-page` markup](https://discuss.logseq.com/t/how-to-remove-the-pin-and-page-number-of-pdf-annotations/7326)). A block reference to a highlight opens the page but, per a [feature request](https://discuss.logseq.com/t/scroll-to-a-pdf-annotations-position-on-the-page-when-you-click-it/6311), does not scroll to the exact spot. I could not fetch the official docs (page exceeded the fetch size limit), so the property names are unconfirmed from first-party sources.

**Obsidian PDF++.** Highlights are ordinary links of the form `[[file.pdf#page=1&selection=4,0,5,20&color=red]]`, and the viewer draws highlights for any text that has a backlink. The PDF is not modified by default; direct editing is experimental and the author warns of corruption ([PDF++ README](https://github.com/RyotaUshio/obsidian-pdf-plus)). This is the closest model to the TyLog decision: the note is the database.

**Hypothesis.** Annotations are stored server-side with selectors (see section 2) ([Hypothesis fuzzy anchoring](https://web.hypothes.is/blog/fuzzy-anchoring/)). **Readwise Reader**: its help page was not retrievable (404), so I cannot cite where it stores highlights.

## 2. Robust anchoring

The W3C model defines TextQuoteSelector (`exact`, `prefix`, `suffix`) and TextPositionSelector (`start`, `end`). Position selectors are "very brittle with regards to changes to the resource"; multiple selectors can describe the same segment, with alternatives tried in turn; if prefix, exact and suffix match several places, all matches count ([W3C Web Annotation Data Model](https://www.w3.org/TR/annotation-model/)).

Hypothesis saves three selectors: XPath range, text position over the full document text, and a text quote with 32 characters of prefix and suffix. It re-attaches in order: range, position, context-first fuzzy match (prefix then suffix near the expected position), then fuzzy search of the whole document for the quote, using a modified diff-match-patch (Bitap) ([Hypothesis](https://web.hypothes.is/blog/fuzzy-anchoring/)). The same post defers the question of recognising the same PDF across copies, so I found no first-party source on cross-copy identity; the PDF.js internals were also not covered by the pages I could fetch.

Minimum fields for TyLog: page number, `exact`, 32-char `prefix`, 32-char `suffix`, plus optional start/end offsets as a fast path. Page number narrows the fuzzy search, which matters for two-column text where extraction order differs between engines. Normalise whitespace and hyphenation before comparing (my recommendation, not from a source). Also store a file hash or title/DOI on the paper page, so a different copy is at least detectable.

## 3. Two-column reading on a phone

I found no first-party evidence of a mature offline reflow reader. Zotero's pages describe no reflow. The [ScholarPhi repo](https://github.com/allenai/scholarphi) (the Allen AI augmented reader) says nothing about reflow or offline use; the [Semantic Reader project paper](https://arxiv.org/abs/2303.14334) and the [Scim skimming paper](https://ar5iv.arxiv.org/html/2205.04561) cover augmentations (highlights, definitions), which I did not verify as reflow. Treat reflow on phone as unsolved by existing readers.

Structure extraction:
- **GROBID**: Java ML service producing TEI XML with header, references, full-text structure and PDF coordinates; roughly 0.87-0.90 F1 on references; needs about 2-4 GB RAM; consolidation via Crossref is optional and online ([GROBID docs](https://grobid.readthedocs.io/en/latest/Introduction/)). Runs locally on macOS/Linux, not on a phone.
- **Marker**: PDF to Markdown/JSON; CPU-only `fast` mode scores 78.6 on its own benchmark, with 85.6 on its multi-column set; code is Apache 2.0, model weights carry a restricted licence; `--use_llm` calls external services ([Marker](https://github.com/datalab-to/marker)). Scores are the vendor's own.
- **Nougat**: strong on English scientific math/tables but the weights are CC-BY-NC, the page reports `[MISSING_PAGE]` failures, and non-English text does not work ([Nougat](https://github.com/facebookresearch/nougat)). Poor fit for a non-commercial-uncertain app.

Practical read: run Marker or GROBID on the Mac as an optional import step; do not depend on it for anchoring.

## 4. Passage-level link syntax

- **Logseq**: `((uuid))` block references; the `id::` property is written into the file (I could not fetch the official page to quote this). Stable but unreadable.
- **Obsidian**: `[[note#^block-id]]`; custom ids may use only letters, digits and dashes; block links are Obsidian-specific and do not work outside it ([Obsidian links](https://obsidian.md/help/links)). Readable ids are allowed, so readable plus stable is possible.
- **Typst**: a label `<name>` placed after an element, referenced with `@name` (for headings, figures, equations, footnotes) or `#link(<name>)[text]` for any labelled element ([ref](https://typst.app/docs/reference/model/ref/), [link](https://typst.app/docs/reference/model/link/)). Plain `ref` only works on referenceable elements, so a highlight line should be a figure-like element or be linked with `link`. The docs I read do not state label character rules for normal output; for HTML export ids must be alphanumeric, `-` or `_`, not starting with a digit or hyphen ([link](https://typst.app/docs/reference/model/link/)). Cross-file label links work only in Typst's bundle export, so TyLog's own resolver must handle cross-note links.

Trade-off: UUIDs never collide or change when text is edited; readable labels (paper key + page + short suffix) are greppable and survive in raw `.typ` files. A hybrid (readable prefix, 3-4 random chars) gives both.

## 5. Mobile highlight UX

I found no authoritative primary source comparing one-handed highlight flows; this section is weak. What the sources show: PDF++ puts a colour palette in the selection toolbar so one tap on a colour copies a link and highlights ([PDF++](https://github.com/RyotaUshio/obsidian-pdf-plus)); Zotero turns annotations into notes by drag or menu ([PDF reader](https://www.zotero.org/support/pdf_reader)). The flow in the recommendations (select, colour tap, optional comment, "new note from passage") is my design, derived from these, and needs a device test.

## Gaps

Readwise Reader, Zotero mobile, Logseq official docs and PDF.js anchoring internals could not be fetched. Obsidian and Zotero claims rely on the pages quoted above.
