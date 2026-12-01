# Table view UX research (TyLog CSV / entity tables)

Date of research: 2026-11-30. Legend: **[doc]** = documented behaviour from official docs; **[user]** = opinion or report of an individual user; **[3p]** = third-party article/plugin listing. Search-snippet coverage was thin for Reddit (no usable r/Notion, r/logseq, r/Anytype threads surfaced), so user opinion below comes mainly from official forums. Items marked "unverified" came from search summaries I could not open directly.

## 1. Summary

1. Phone tables are not grids. Excel and Coda (and Anytype by fallback) turn a table into a card/list of rows; a tap opens a row detail page where edits happen. Excel adds PREVIOUS/NEXT.
2. In-grid editing on phones is the weak point: Airtable documents in-line editing as desktop-only in its comparison table (ambiguous, see 2.5); Obsidian's table editor had no mobile version in Jan 2024.
3. Read-only by default is a real, unmet need: Obsidian users asked for it in 2025 because Bases has no undo and a stray tap on "X" deletes data; the team declined. Notion's "Lock database" does NOT lock cell data.
4. Entry points that work: a database is a first-class page (Notion full page, Obsidian `.base` file) AND embeddable inline (Notion inline, Obsidian code block). Inline mode hides controls until hover/tap.
5. Wide tables: freeze header and first column (Sheets/Excel), hide fields per view, and a compact card fallback.
6. Search is a bottom-of-screen button in Excel Cards View; filters/sorts per view, not global.
7. CSV is lossy: types, leading zeros, dates, BOM and quoted newlines break round trips. Preserve the detected dialect and never silently rewrite (csvzall learned this).
8. Unsaved-cell highlight + AutoSave option (csvzall) is the only visible safety pattern for file-backed tables on mobile; undo is rarely present.

## 2. Per app

### 2.1 Notion
- **How tables open [doc]:** Full-page databases live in the sidebar; inline databases sit inside a page with controls shown "only on hover"; convertible both ways. https://www.notion.com/help/intro-to-databases
- **Row open [doc]:** Each row opens "side peek, center peek, or full page"; table defaults to side peek. https://www.notion.com/help/views-filters-and-sorts
- **Linked views [doc]:** A view of another database can be embedded elsewhere; per-view filters/sorts do not carry across views.
- **Read-only/lock [doc]:** "Lock database" stops changes to properties and options; "Lock views" stops view changes "while still allowing data edits". So there is no lock for cell values. https://www.notion.com/help/intro-to-databases ; confirmed by a 3p guide: people "can edit data such as rows and property values" under lock (https://sparxno.com/blog/notion-lock-page) [3p].
- **Mobile editing:** Official pages checked do not describe it. One 2021 r/Notion thread complained about missing basic iOS table functionality such as reordering properties (via search summary, mirror: https://axebps-redlib.hf.space/r/Notion/comments/mhsrxs/if_notion_doesnt_seriously_step_up_their_mobile) [user, old]. Nov 2024 r/Notion feedback thread asked for "device-aware" views (https://nyc1.lr.ggtyler.dev/r/Notion/comments/1gk8qjl/product_feedback_for_notion/lvvuj51/?context=3) [user, unverified].
- **CSV [doc]:** Import creates a new database; mixed-type columns "may import as text ... to avoid data loss"; dates expected MM/DD/YYYY; numbers with $/% may fail; comma values mapped to Select may not appear; imports only add rows, never update ("watch for duplicates"); cannot create relations/rollups/formulas; 5 MB free / 50 MB paid; garbled text means "re-export your CSV as UTF-8". https://www.notion.com/help/import-data-into-notion
- **Strengths:** same data, many views; row-as-page.
- **Complaints:** lock does not protect values (above); mobile table parity (user, dated).

### 2.2 Obsidian
- **Bases (core, since 1.9.0, May 2025) [doc]:** "a core plugin that lets you create database-like views of your notes"; views Table, Cards, List (plus Kanban/Map); stored as `.base` file or embedded in a code block in Markdown; data stays in note properties. https://obsidian.md/help/bases ; changelog https://obsidian.md/changelog/2025-05-21-desktop-v1.9.0
- **Read-only request [user]:** May 28 2025: "It's currently very easy to accidentally hit the 'X' next to a list item in a Base"; without Undo it "feels risky, especially on mobile". June 2025 user wants to view customer data without editing. Oct 2025: team said not planned; kepano said Bases stay editable in reading mode, CSS snippet can change that. Users shared CSS workarounds, one broke link clicks (Jan 2026). https://forum.obsidian.md/t/bases-readonly-mode/101202
- **Mobile bug [user]:** long-pressing a Bases column does nothing on mobile. https://forum.obsidian.md/t/holding-long-pressing-on-a-bases-column-on-mobile-does-not-do-anything/106155
- **Plugin ecosystem [3p]:** community Bases add-ons for inline cell editing (GoodBases, Extended Base, Bases Multi Edit with "desktop and mobile layouts"), Base Source Editor "handy for mobile" (https://community.obsidian.md/plugins/good-bases, /extended-base, /bases-multi-edit, /base-source-editor).
- **Markdown tables [user]:** Jan 16 2024: user on iPad asked when core table editing arrives on mobile and could not get Advanced Tables keyboard navigation working; reply: features reach desktop first, no date. https://forum.obsidian.md/t/table-editor-mobile/75090
- **Dataview [user]:** on iPhone/iPad a user could write a query but "see no </> button" to re-edit it. https://forum.obsidian.md/t/no-option-to-edit-dataview-or-query-on-mobile/70971
- **CSV plugins [3p]:** csvzall Lite (mobile-focused), CSV Lite, Tablite ("virtual scrolling, inline editing, column filtering, auto encoding detection"), CSV TSV Viewer (read-only), CSV Editor by deathau (listing says "data loss is a very real possibility", last updated six years ago). Several claim the same `.csv` extension handler; run only one. https://community.obsidian.md/plugins/csv-lite , /tablite , /csv-tsv-viewer , /rich-csv
- **csvzall details [user/author, Nov 2026]:** blank "Add Row" row at end; unsaved cells highlighted; AutoSave added after a user email, optional default; earlier versions "silently rewrote files to use `,` and `"`", now detected format is kept. https://forum.obsidian.md/t/csvzall-view-edit-csvs-create-graphs-run-export-sqlite-queries/121545
- **Strengths:** files stay plain; embed + standalone file. **Complaints:** no read-only, no undo, thin mobile.

### 2.3 Logseq
- File-version query tables are read-only renderings; "edit property values within the table" was the top request in the "Reimagining Query Tables" thread and is marked done in a limited form, fuller solution deferred to DB version. https://discuss.logseq.com/t/reimagining-query-tables-editing-database-features-etc/9568 [user thread + staff].
- DB version, Mar-Apr 2026 [user]: direct edit works in List View but not Database View for one user; in table view "click a node's row to enter edit mode, then press Enter"; edits reverted at first; editing fails when the node is also open in the sidebar. Nov 29 2026: "I often leave a query to fix small typos or statuses on the original page" (a desire for in-place edit). https://discuss.logseq.com/t/directly-editable-query-results/34910
- DB changelog shows ongoing table-view render fixes. https://discuss.logseq.com/t/logseq-db-changelog/30013
- Takeaway: editing query results in place is wanted, and the fragile part is keeping the source and the view in sync.

### 2.4 Anytype
- Sets/Collections are database views; Grid views made on desktop "display as List on mobile", and Queries/Collections default to List on mobile (App Store listing, [3p/doc-ish] https://apps.apple.com/app/anytype-secure-notes/id6449487029).
- Mobile gaps [user]: inline sets/kanban not available on mobile; "re-doing all the filters on mobile every time I want to view an inline set". https://community.anytype.io/t/views-consistency-across-devices-for-inline-sets/8736 ; wish "Feature parity with mobile apps" https://community.anytype.io/t/what-do-you-want-to-be-added-in-sets-collections-v2/22425 . Most posts undated/older.
- Takeaway: a vendor chose list-on-phone rather than a squeezed grid; filters not persisting on mobile annoyed users.

### 2.5 Airtable
- **Official comparison [doc]:** table "Airtable desktop and mobile feature differences" lists grid view on iOS/Android but in-line editing as desktop-only (`In-line editing | ✅ | ❌ | ❌`); a separate article says mobile apps "may become slow or fail to load" with tens of thousands of records. The mobile-interfaces article has a different matrix; column mapping was ambiguous in my fetch. https://support.airtable.com/articles/9609457174-airtable-desktop-and-mobile-feature-differences (page fetch returned 404 for the .md variant; figures came via search snippets, unverified).
- **Mobile pattern:** grid view for browsing; edits through the expanded record. Complaints [user, 2020-2022]: expanded record shows all fields including those hidden in grid (https://community.airtable.com/t5/product-ideas/the-mobile-android-or-ios-app-of-airtable-doesn-t-follow-the/m-p/91334 ); iPad users asked for table editing "without opening the entire record" (https://community.airtable.com/other-questions-13/ipad-app-table-editing-without-opening-the-entire-record-17788 ).
- **Strengths:** typed fields (select, multi-select, date, checkbox) with native pickers.

### 2.6 Coda
- Mobile renders a table as a "card" per row via an automatic algorithm; staff reply: no way to force layout; "Coda will show the table" when no card fits; a hidden helper column was suggested as workaround. https://connect.superhuman.com/t/layouts-or-views-in-mobile-devices/11105 , https://connect.superhuman.com/t/mobile-table-layout-algorithm-detail/50254 [user + staff].
- Complaints [user]: default cards "HUGE, wastes a lot of space" (https://connect.superhuman.com/t/how-can-i-force-coda-on-mobile-to-use-a-more-compact-view-the-default-is-huge-wastes-a-lot-of-space/25745 ); no control of which columns show (https://connect.superhuman.com/t/how-to-change-what-shows-in-tables-on-mobile/37013 ); detail view opened the wrong table's row (https://connect.superhuman.com/t/card-detail-views-are-from-a-different-table-when-viewing-the-mobile-version-of-a-doc/22287 ).
- Takeaway: auto-layout without user control frustrates; large cards waste screen.

### 2.7 Google Sheets (mobile)
- Freeze: sources (3p, conflicting) say phone app lets you freeze rows/columns from long-press menu; one claims only first row/column can be frozen, another describes arrows to set count. https://www.thebricks.com/resources/guide-how-to-freeze-pane-in-google-sheets-mobile , https://www.makeuseof.com/freeze-rows-columns-google-sheets/ [3p, conflicting; no official page surfaced]. Cell edit/copy/selection behaviour: not verified in this research.

### 2.8 Excel (mobile)
- **Cards View [doc]:** on iPhone and Android phones, tap inside a table, tap Cards View; "one summarized card per row"; search button at bottom; tap card opens detail with PREVIOUS/NEXT; "tap a value to change it"; triple-dot menu on a card to add/delete rows; "only works with Excel tables". https://support.microsoft.com/en-us/office/use-cards-view-to-work-with-table-data-on-your-phone-fda6099e-2de8-4a52-a926-90a7ee61a32b ; GA announcement https://techcommunity.microsoft.com/blog/microsoft_365blog/cards-view-in-excel-now-generally-available-on-mobile/1266783
- Freeze panes [doc]: Microsoft page covers iPad/iPhone; Android support not confirmed. https://support.microsoft.com/en-us/office/freeze-panes-to-lock-the-first-row-or-column-8ba0678c-74d3-46e7-be12-5f4197fbce58
- Closest official precedent for TyLog's phone flow: table -> card list -> row detail -> next/prev.

## 3. Cross-app patterns

| Topic | What apps do | Evidence |
|---|---|---|
| Entry point | Table is its own page/file AND embeddable. Notion full-page + inline; Obsidian `.base` file + code-block embed. Row opens in peek/side/full page. | Notion help, Obsidian help |
| Edit mode / lock | Almost none protect values. Notion lock = structure only; Obsidian refused read-only. csvzall highlights unsaved cells. | Notion help, forum.obsidian.md bases-readonly |
| Mobile editing | Row detail page (Excel Cards, Airtable expanded record, Coda detail view) beats in-grid. Obsidian/Airtable in-line editing weak or desktop-only. | MS Cards View, Airtable differences, Obsidian forum |
| Wide tables | Card/list fallback (Excel, Coda, Anytype), freeze header/first col (Sheets/Excel), per-view hidden fields (Airtable complaint when expanded view ignored it). | sources above |
| Sort/filter/search | Per-view config (Notion); search button at bottom (Excel Cards); Anytype users resent non-persistent filters on mobile. | Notion help, MS, Anytype forum |
| Copy | Not documented in any fetched official mobile page; not verified. Obsidian Bases multi-row paste is a desktop changelog fix. | gap |
| Add/delete row | Excel: per-card triple-dot; csvzall: trailing "Add Row" line; Obsidian list "X" deletes too easily. | MS, csvzall, Obsidian forum |
| Undo / sync safety | No undo in Bases (user claim). csvzall AutoSave optional. Logseq: edits revert / fail when node also open in sidebar (two views of one source). | forum threads |
| CSV round trip | Notion: type guessing, date format, no update-merge, UTF-8. General: leading zeros lost, dates misread, long numbers to scientific, BOM corrupts first header, Excel mis-splits quoted commas, CRLF vs LF, dialect varies (`;`, tab, Windows-1252). csvzall: keep detected dialect. | Notion help; https://dev.to/willivan0706/csv-explained-the-quirks-that-quietly-corrupt-your-data-and-how-to-avoid-them-1697 [3p]; https://donatstudios.com/Falsehoods-Programmers-Believe-About-CSVs [3p] |

## 4. Candidate flows for TyLog

| Flow | Pros | Cons |
|---|---|---|
| A. Tap CSV chip -> full-screen table | Simple; mirrors Notion/Obsidian "file opens as view"; enough width for header + frozen col; matches chip-as-attachment model. | Context loss (leaves note); nothing visible without tapping; no overview of all tables. |
| B. Inline preview in note (first N rows, read-only) + tap for full screen | Matches Notion inline/Obsidian embed; glanceable; keeps read-only default natural (preview never edits). Anytype/Logseq complaints show inline views are fragile on mobile (filters lost). | Preview on a 360 dp screen is cramped; scroll inside note = nested scroll (TyLog rule: single scroll); heavier note rendering for big CSVs. |
| C. Library "Tables" list + chip | Good for entity collections (students, issues); discoverable; Notion sidebar analogue. | Extra surface to build/maintain; CSV attachments not in a list are invisible until opened from notes; duplicates entry points. |
| D (suggested). Chip -> full-screen table whose default is a card/list of rows; toggle to grid on wide screens (desktop/tablet); optional small "N rows, cols" summary on the chip; Library list added later for entity collections | Follows Excel Cards View (official) and Anytype list fallback; no nested scroll; read-only default. | Two layouts to maintain; card layout needs column choice (Coda complaint: users want control of which columns show). |

## 5. Recommendations for TyLog

1. **Ship A first, with a chip that shows "name, N rows".** Both Notion (page) and Obsidian (`.base` file) treat the table as its own destination; the tap target is the chip. Defer inline preview (B): Anytype users complain inline sets lose filters on mobile (https://community.anytype.io/t/views-consistency-across-devices-for-inline-sets/8736) and TyLog forbids nested scrolls.
2. **Default read-only, with an explicit Edit toggle that also arms add/delete.** Obsidian users asked for exactly this and were refused (https://forum.obsidian.md/t/bases-readonly-mode/101202); Notion lock does not cover values, so do not copy it. Make the lock cover values.
3. **Phone edit = tap row -> row detail sheet/page with typed pickers and PREVIOUS/NEXT**, not in-cell editing. Source: Excel Cards View (MS doc), Airtable in-line editing desktop-only, Airtable iPad users wanting "without opening the entire record" suggests also offering quick toggles for checkbox/select directly in the grid on wide screens.
4. **Default phone layout: row list with 2-3 chosen columns per row and a column picker; grid view as toggle with frozen header + first column.** Coda complaints: auto layout, no control, huge cards (superhuman threads above); Sheets/Excel freeze is the standard answer to width.
5. **Search as a persistent bottom/top bar; sort and filter saved per table** (store in sidecar or table metadata, not a view that resets). Source: Excel bottom search; Anytype filters re-done each visit.
6. **Show unsaved-edit highlight and save explicitly (with optional autosave) and keep an in-session undo stack.** csvzall highlight + AutoSave; Obsidian "no Undo" makes Bases "feel risky" on mobile.
7. **Round-trip safely: read as strings by default, infer types only for display, preserve dialect, BOM, quoting and line endings, write only edited cells' rows if possible, and re-verify by reading back before replacing the file.** csvzall ("silently rewrote files" until fixed), Notion type-guessing/date format docs, 3p CSV pitfalls list. Keep leading-zero IDs and dates as text unless a column type is declared.
8. **Concurrent edit / sync guard:** CSV is one file synced by Nextcloud; re-read mtime before save and offer merge-or-keep on change. Logseq's "edit fails when node also open elsewhere" shows two live views of one source breaks; one open editor per table. (Inference from sources; not a documented sync case in any app.)
9. **Later: Library "Tables" list for entity collections (C)**, built on the same screen; entity tables then reuse the card/row-detail UI.
10. **Copy:** no source documented mobile copy UX; propose long-press cell/row -> "Copy" (TSV for row) and test on device. This is a gap, not a finding.

## 6. Sources

Official docs
- https://www.notion.com/help/intro-to-databases
- https://www.notion.com/help/views-filters-and-sorts
- https://www.notion.com/help/import-data-into-notion
- https://www.notion.com/help/lock-pages-and-databases (surfaced by search; not opened)
- https://obsidian.md/help/bases
- https://obsidian.md/changelog/2025-05-21-desktop-v1.9.0
- https://support.microsoft.com/en-us/office/use-cards-view-to-work-with-table-data-on-your-phone-fda6099e-2de8-4a52-a926-90a7ee61a32b
- https://techcommunity.microsoft.com/blog/microsoft_365blog/cards-view-in-excel-now-generally-available-on-mobile/1266783
- https://support.microsoft.com/en-us/office/freeze-panes-to-lock-the-first-row-or-column-8ba0678c-74d3-46e7-be12-5f4197fbce58
- https://support.airtable.com/articles/9609457174-airtable-desktop-and-mobile-feature-differences (via search snippet)
- https://apps.apple.com/app/anytype-secure-notes/id6449487029 (via search snippet)

Forums / community
- https://forum.obsidian.md/t/bases-readonly-mode/101202 (May 2025 - Apr 2026)
- https://forum.obsidian.md/t/table-editor-mobile/75090 (Jan 2024)
- https://forum.obsidian.md/t/holding-long-pressing-on-a-bases-column-on-mobile-does-not-do-anything/106155
- https://forum.obsidian.md/t/no-option-to-edit-dataview-or-query-on-mobile/70971
- https://forum.obsidian.md/t/csvzall-view-edit-csvs-create-graphs-run-export-sqlite-queries/121545 (Nov 2026)
- https://community.obsidian.md/plugins/csv-lite , /tablite , /csv-tsv-viewer , /rich-csv , /good-bases , /extended-base , /bases-multi-edit , /base-source-editor
- https://discuss.logseq.com/t/directly-editable-query-results/34910 (Mar-Nov 2026)
- https://discuss.logseq.com/t/reimagining-query-tables-editing-database-features-etc/9568
- https://discuss.logseq.com/t/logseq-db-changelog/30013
- https://community.anytype.io/t/views-consistency-across-devices-for-inline-sets/8736
- https://community.anytype.io/t/what-do-you-want-to-be-added-in-sets-collections-v2/22425
- https://community.airtable.com/t5/product-ideas/the-mobile-android-or-ios-app-of-airtable-doesn-t-follow-the/m-p/91334
- https://community.airtable.com/other-questions-13/ipad-app-table-editing-without-opening-the-entire-record-17788
- https://connect.superhuman.com/t/layouts-or-views-in-mobile-devices/11105 (Coda community, now Superhuman)
- https://connect.superhuman.com/t/mobile-table-layout-algorithm-detail/50254
- https://connect.superhuman.com/t/how-can-i-force-coda-on-mobile-to-use-a-more-compact-view-the-default-is-huge-wastes-a-lot-of-space/25745
- https://connect.superhuman.com/t/how-to-change-what-shows-in-tables-on-mobile/37013
- https://connect.superhuman.com/t/card-detail-views-are-from-a-different-table-when-viewing-the-mobile-version-of-a-doc/22287
- https://axebps-redlib.hf.space/r/Notion/comments/mhsrxs/if_notion_doesnt_seriously_step_up_their_mobile (2021)

Third-party
- https://sparxno.com/blog/notion-lock-page
- https://www.thebricks.com/resources/guide-how-to-freeze-pane-in-google-sheets-mobile
- https://www.makeuseof.com/freeze-rows-columns-google-sheets/
- https://dev.to/willivan0706/csv-explained-the-quirks-that-quietly-corrupt-your-data-and-how-to-avoid-them-1697
- https://donatstudios.com/Falsehoods-Programmers-Believe-About-CSVs

## Gaps (not verified)
Reddit threads for r/Notion mobile 2025, r/logseq, r/Anytype; Google Sheets official mobile docs (edit/copy/selection); Excel Android freeze panes; Notion mobile database editing doc; app-store reviews; Airtable mobile in-line editing matrix (column mapping ambiguous).

## 2026-12-01 addendum: databases over notes

Question: what should a Notion-style database over all note kinds (articles, screenshots, papers, people, and more) look like, phone first? Source: the approved plan for Wave 55; spec `docs/superpowers/specs/2026-12-01-databases-design.md`.

### Research lines (2026-12-01)
- Notion: rows are pages; a database holds data sources (API 2025-09-03); 23 property types; views table, board, list, calendar, timeline, gallery, form, chart, map, dashboard, each with its own layout, visible properties, nested filters, sort, group, and "open pages in" side peek, center peek or full page; row layout with pinned properties and a property panel; offline keeps only 50 rows; deep formula and rollup chains slow large tables.
  - https://developers.notion.com/docs/upgrade-guide-2025-09-03
  - https://developers.notion.com/reference/property-object
  - https://developers.notion.com/guides/data-apis/working-with-views
  - https://www.notion.com/help/views-filters-and-sorts
  - https://www.notion.com/help/layouts
  - https://www.notion.com/help/use-pages-offline
- Obsidian Bases (closest model): values stay in note headers; a `.base` YAML file holds filters, formulas, display properties and views (table, cards, list, kanban, map); embeddable; desktop cell selection, copy/paste, undo; uneditable cells greyed; the phone folds controls into one Display menu.
  - https://obsidian.md/help/bases/syntax
  - https://obsidian.md/help/bases/views
  - https://obsidian.md/changelog/2025-10-01-desktop-v1.10.0/
- Anytype (type is the schema, a set is a live query, views include graph), Tana supertags, Logseq DB beta (tags as classes), AppFlowy (one row set, several views), Airtable phone (computed fields view-only).
  - https://doc.anytype.io/anytype/organize/views
  - https://tana.inc/docs/supertags
  - https://github.com/logseq/logseq
  - https://docs.appflowy.io/docs/documentation/software-contributions/architecture/frontend/database-view
  - https://support.airtable.com/articles/9609457174-airtable-desktop-and-mobile-feature-differences

### Not verified
Notion's phone table layout; table calculations footer; Bases cell editing on phones.

### What this changes versus the 2026-11-30 recommendations
1. Recommendation 4 ("phone = row list with 2-3 columns") is replaced by property cards: labelled, wrapped fields, "+ add" on empty ones; Table and Board become other views.
2. Recommendation 2 ("read-only by default with an Edit switch") is replaced by peek-to-edit: a row tap opens a typed sheet that saves on close with Undo; desktop edits a cell in place; locks apply per field, not per table.
3. Recommendation 3 stands in spirit (typed pickers on a row sheet), now as the peek sheet; Previous/Next can stay.
4. Recommendation 5 changes only in storage: saved views live in `_system/databases/*.views.json`, written on explicit view changes; the active view and search text stay device-local.
5. Recommendations 1, 6, 7, 8, 9 and 10 stand; recommendation 9 (entity collections on the same screen) is now the main goal.
