# One file form for "Part of" and other links (plan line W56.L2, Wave 61)

Status: draft 2026-12-03. User chose "Do both" for W56.L2/L3 on 2026-12-02 and asked for a mixed-version check. Evidence below was produced by reading code at HEAD (w59-heal), the tag `v0.30.0+189`, a scratch run of the 0.30.0 core, and a count on the vault copy.

## 1. Current state

Link fields (decisions P2-D4, C2 in `2026-12-02-databases-phase2-design.md`) are written as `"[[<id>|<Title>]]"`, one string or an array (`packages/tylog_core/lib/src/table/cell_codec.dart:33` `entityLinkText`, `:110-121` `storedValue`). `part_of` is the exception (C1): bare note ids.

Readers of the header value:
- Scanner: `_partOf` (`scanner.dart:1352`) copies header strings raw into `NoteRef.partOf`; `_withBody` merges body `part of::` lines (`:1369-1371`); `_bodyProperties` unwraps `[[X]]` in body lines only (`:1940`, `:1956`, `:1961`). `NoteRef.partOf` is a list of ids, titles or aliases, plus the `project` value.
- `childrenByParent` (`models.dart:256-274`) resolves each entry by `byId[entry]` or `byName[lower(entry)]`. A raw `[[id|Title]]` matches neither: **the parent is silently not found**.
- Everything that walks parents goes through `NoteRef.partOf`: `pointingInto` (`ontology.dart:445`), board scope (`board.dart:456,489`), tree layout, `entity_relationships.dart:191`, `relation_picker.dart:62`, `send_issue.dart:23`, `enrich_review.dart:823`, `connector.dart:16`, `namespace_migration.dart:54,84`, `workspace_note_rename.dart:63`, `workspace_note_merge.dart:283`.
- Raw `properties['part_of']` readers (these see the header value, not the scanner list): `entity_table_source.dart:105-125` (also decides which parents are "fixed", i.e. not removable: a value in `partOf` that is not in the header list), `metadata_lines.dart:9,40`, `magic_flow.dart:360`, `workspace_note_merge.dart:189`, `link_retarget.dart:41-63` (`plain`).
- `Ontology.slotValues(raw, entity: true)` (`ontology.dart:337`) already unwraps `[[x]]` and `[[x|T]]`; `incomingRelations` skips `part_of` (`:489`).
- A `[[id|T]]` string in the header already counts as an outgoing link (`_wikiLinkTargets`, `scanner.dart:1807`, header strings other than title/`import_*` are kept), so a link-form `part_of` adds child-to-parent backlinks that bare ids do not.

Writers of `part_of`:
| # | Writer | Where | Today |
|---|---|---|---|
| 1 | Table and record sheet, Part of cell | `lib/table/entity_table_source.dart:245-266` (`replaceNoteProperty`, list of bare ids; "fixed" parents skipped). The record sheet has no writer of its own: it saves through this source | ids |
| 2 | Entity header add/remove parent | `lib/app_mobile/magic_flow.dart:355-386` `_updatePartOf` (`replaceNotePartOf`, `removeNoteProperty`); picker call `:398`; remove `lib/app_mobile.dart:3511` | ids |
| 3 | New entity with a parent (Contains table "New", picker create) | `magic_flow.dart:323-352` (`part_of: partOf` at `:344`); caller `app_mobile.dart:2322-2327` | ids |
| 4 | Details card `part of::` lines | `lib/metadata_lines.dart:71-75,87` (`applyMetadataLines`), written by `navigation_flow.dart:873` with `replaceNoteHeader` | ids or titles typed |
| 5 | Merge | `workspace_note_merge.dart:181-200` (retarget, dedupe, no self-parent), `:283-291` (survivor parents) | ids |
| 6 | Rename | `workspace_note_rename.dart:148` (`plain` title to id for `part_of`) | ids |
| 7 | Namespace migration | `namespace_migration.dart:53-56` (`[...note.partOf, parent]`), `:140` (`part_of: [parent]` on a new page) | ids or titles |
| 8 | Core primitive | `scanner/header_repair.dart:55-72` `replaceNotePartOf`; `scanner/link_retarget.dart:41-63` | strings as given |
| 9 | Pack generator (a tool, not the app) | `packages/tylog_core/tool/olt_places_pack.dart:58,88` | titles |

Not writers: `packages/tylog_import_core` and `packages/typst_flutter/rust` never mention `part_of` (the only Rust hit is an unrelated comment); the Dart import flows and `tool/*.py` do not write it; there is no CLI writer. The separate article-pipeline repo writes `project:`/articles; its contract is unchanged because every reader keeps accepting every form.

Vault copy `~/.tylog/backups/w55-mac-check/vault` (11,238 `.typ` files, `_index` and `thesis` skipped, counts only): 262 notes have a header `part_of`, all as an array. Values: 144 look like bare ids, 119 are plain titles or other text, **0 are `[[...]]`**. 135 notes carry a non-`none` `project:`. 0 body `part of::` lines in the files counted. So today no link-form `part_of` exists anywhere.

## 2. Mixed versions: what 0.30.0 does with `part_of: ("[[par-1|Parent]]",)`

The files involved are identical at HEAD and at `v0.30.0+189` (diff of `scanner.dart` is only the unrelated `olt-` skip at `:1291`; `models.dart`, `ontology.dart`, `scanner/`, `table/cell_codec.dart`, `lib/table/entity_table_source.dart`, `workspace_note_*`, `metadata_lines.dart`, `magic_flow.dart` have no part_of change). Proof run: `git archive v0.30.0+189 packages/tylog_core` into a scratch dir, a probe test on a note written with `replaceNoteHeader`. Output:

```
partOf=[[[par-1|Parent]]] prop=[[[par-1|Parent]]] links=[par-1]
children of parent=0
after unrelated write: [[[par-1|Parent]]]
after add-parent: [[[par-1|Parent]], par-1]
retarget=[[[par-2|Parent]]]
```
and `entityLinks('[[[[par-1|Parent]]]], [[x|X]]')` returns `(target: '[[par-1', label: 'Parent')`.

Reading, from that run and the code:
1. The parent is **not read**: `childrenByParent` finds 0 children, so the parent's Contains, tree, boards, picker second line and entity header "Part of" row show the raw text or nothing. No error.
2. The raw string is **kept byte for byte** by every write that does not touch Part of (`replaceNoteProperty` is surgical) and by a merge retarget (the `links` pass rewrites the target inside `[[ ]]`).
3. Adding a parent in the 0.30.0 header keeps the old string and appends the bare id: a duplicate, not a loss.
4. **Data corruption path:** the 0.30.0 table builds the Part of cell as `'[[$value]]'` around the unresolved raw string (`entity_table_source.dart:119-121`), i.e. `[[[[par-1|Parent]]]]`. If the user edits that cell on 0.30.0 (adds or removes any parent in that row), `entityLinks` yields the id `[[par-1`, which is written back to the header. The parent is lost and a broken id is stored. Only on an explicit Part of cell edit of a row the new version rewrote.
5. Details card on 0.30.0 (`metadata_lines.dart:9-18,40-50`): shows `part of:: [[par-1|Parent]]`, saves it back unchanged (the title map misses, the text stays). No loss.

Conclusion: writing the link form before every device runs the reader build is **not** loss-free (point 4, and points 1 as silent invisibility). 0.30.0 is on the A24 and Mac today; the P30 test app is older or equal. The design therefore ships the reader first and gates the writers (section 4).

## 3. Approaches

A. Normalize at the reader only (scanner unwraps links into `NoteRef.partOf`; raw readers use one helper), writers keep bare ids. Safe for every old device. Does not reach the goal "one file form".

B. Reader plus writers in the same build, writers always on. Reaches the goal immediately. Mixed-version hazard in section 2 (points 1 and 4) for any device still on 0.30.0 that syncs a rewritten note and edits its Part of cell. Window: until the A24 (Obtainium), the P30 (USB) and the Mac are all updated.

C (pick). Reader plus writers in the same wave, writers behind one switch `partOfWritesLinks` (core, default `false`). Reader, index bump and every writer path ship in the one release FR with the switch off, so the build is exactly as safe as A. The switch is flipped (W61.14) in the first build after every device is on FR; it needs no release of its own, it rides with whatever ships next. Tests run both switch states, so the flip is a one-line change plus updating the tests that pin bare ids.

Why not B: the user's rule is that an old device must not lose data; B corrupts a parent on a plain edit. The cost of C is that the one form appears one build later; no extra release is required.

## 4. Design (approach C)

- Core `packages/tylog_core/lib/src/part_of.dart` (new, exported from `tylog_core.dart`):
  - `List<String> partOfTargets(Object? raw)`: a string or list; each item bare id, plain title, `[[Title]]` or `[[id|Title]]` gives its target (trimmed, empty dropped, order kept, duplicates dropped case-sensitively).
  - `List<String> partOfValue(Iterable<String> targets, ({String id, String title})? Function(String) resolve)`: the list a writer stores. Switch off: the targets as given (ids stay ids; a title stays a title, exactly today). Switch on: a resolved target becomes `entityLinkText(id, title)`; an unresolved one becomes `[[target]]`. Duplicates by resolved id are dropped. Always a list (see call 3).
  - `bool partOfWritesLinks = false;` top-level, mutable so tests can set it (`// shortcut: global switch, delete at the flip`).
- Scanner: `_partOf` (`scanner.dart:1352`) and `_headerFacts`' length compare (`:1387`) use `partOfTargets`, so `NoteRef.partOf` stays a list of targets and all 11 consumers in section 1 need no change. `kVaultIndexVersion` 27 to 28.
- Raw readers and writers use `partOfTargets` / `partOfValue` (rows 6 to 11). The "fixed" test in the table compares targets, not raw strings (else a link-form header parent would look un-removable).
- `retargetLinks` needs no change: its wiki pass already retargets `[[old]]` and `[[old|label]]` anywhere in the header, `plain` still handles bare values (proof test in W61.4).
- Labels: `[[id|Title]]` labels may lag a rename (P2-D4); readers always show the live title. Merge writes the kept page's title as the label.

### Index bump
`kVaultIndexVersion` 27 to 28, derive-only (`kVaultQueryVersion` stays 1: the Typst query is unchanged, a cached entry is re-derived from its stored query facts, not recompiled; the phone full-rebuild cost, P30 14.2 min for 5,086 notes, applies only to a query-version bump). The 26 to 27 derive-only bump took 10 s on the Mac for 11k notes (W55.T109). Phone time for a derive-only bump is not measured here; the FR device pass measures it. No other index bump is planned in Waves 57 to 61 (grep of `docs/plans`: none), so this is the one bump in FR. Rules that already apply: `make install-indexer` with the release, not before (W55.18b note), the LaunchAgent binary must match the app's version.
The bump is needed even with the switch off: header values like `[[Title]]` already exist in other vaults and today are stored raw in `partOf`.

### Side effects after the flip (accepted, Claude's call)
- A link-form parent is an outgoing link: parents gain backlinks from children, and a parent id that is not in the vault (or a title with no page) becomes a "broken link" problem where a bare id was silent. This is the real state of the data; `olt-` targets stay exempt (`scanner.dart:1291`).
- Graph views that draw both partOf and link edges may draw two edges per pair; check in FR.

## 5. Decisions

| # | Decision | Status |
|---|---|---|
| L1 | When writers start writing `[[id|Title]]`: A) in FR, switch on (one-step, hazard in section 2) B) switch off in FR, flip after all devices run FR (pick) | **user decides** (changes what ships) |
| L2 | One-time rewrite of the 262 existing header `part_of` values | Claude's call (default: none). Values are rewritten when a writer next touches the row. A forced rewrite touches ~262 files, syncs to every device, and each rewritten file triggers the section 2 hazard on an old device. It can be a Wave 59 heal rule later if wanted. |
| L3 | Shape: always an array, also for one parent | Claude's call (default: array). Matches today's `part_of` and the merge code (`workspace_note_merge.dart:190` expects a list); readers accept a string. Other link fields keep "string when one". |
| L4 | Parents from `project:` or a body line stay non-removable in the table; the switch does not write them into the header | Claude's call (default: unchanged, C1) |
| L5 | Rename does not rewrite labels in `[[id|Title]]` | Claude's call (default: no, P2-D4) |
| L6 | An unresolved typed parent is stored as `[[Name]]` (resolves later by title) | Claude's call (default: yes) |

## 6. Rows
Rows and briefs: `docs/plans/w61/`. Core 1 to 5, app 6 to 12, Claude rows 13 (vault copy) and 14 (the flip, stays open until FR is installed on every device).
