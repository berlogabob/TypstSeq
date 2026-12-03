<!-- Design written 2026-11-29 (Waves 45 to 47), approved by the user with the Wave 45 plan; copied here 2026-12-03 for Wave 59. Wave 45 (prevention) is done; Wave 59 builds Wave 46 (heal engine). -->
# Plan: self-healing layer for TyLog (Waves 45 to 47)

## 0. What the code says, and how it changes the brief
- **Exact-span rewrite already exists.** `locateTypstCalls` (scanner.dart:321) and `_renameReferences` (lib/workspace_note_rename.dart:152) already rewrite links in place. Rename and merge already rewrite inbound refs, but only for notes in the app's current index. Delete and `tylog dedupe` do not rewrite them; dedupe deletes article duplicates without repointing, which is one more source of broken links.
- **Merges record paths, not ids.** The merge Decision is `source:'duplicate-merge'`, item = loser path, target = survivor path. The loser's id is lost, so a redirect rule has nothing to read yet.
- **Idea (ii) is mostly built.** The index is built in memory and written with temp+rename (`writeFileAtomic`, storage.dart:12, via maintenance.dart:380). The missing part is a success gate: a degraded scan (dead inspector, many metadata-fallbacks) still replaces a good index.
- **Idea (iv) is mostly built.** `matchClusters` (clusters.dart:38) already returns new/split/rename/merge/gone. What is missing is snapshot history (snapshot.json is overwritten each run) and a diff command.
- **`VaultLock` cannot stop two devices.** It lives only in the app (lib/vault_lock.dart) and in `.tylog/`, which never syncs. So it cannot keep two devices from applying the same fix.
- **No thesis guard in Dart.** The `projects/thesis/` skip exists only in Python and in the W44 harnesses.
- **House pattern for machine suggestions:** clusters derive proposals each run and keep user decisions in `_system/decisions`. The heal layer follows it.

## 1. The one primitive: `HealRecord`
New file `packages/tylog_core/lib/src/heal_record.dart`:
```dart
class HealEdit { final String path; final int start; final String before, after; }   // create-page: before '' , start 0
class HealRecord {
  final String id;        // sha1("$detector\n$path\n$before\n$after").substring(0,16) — every device derives the same id
  final String detector;  // 'journal-date','literal-code','redirect','md-path','anchor','case-only','empty-target','raw-ref',
                          // 'same-name','create-page','needs-import','drop-link','deleted-target','merge','enrich','shadow:<model>'
  final int tier;         // 1 auto, 2 review card, 0 shadow (never applied)
  final String status;    // proposed|applied|accepted|rejected|ignored|reverted|outdated
  final String at, device;
  final String subject;
  final List<HealEdit> edits;               // every identical before->after occurrence in the file = one record
  final Map<String, String> shaBefore, shaAfter;   // per path
  final Map<String, Object?> evidence;      // problem code, target, candidates, scores, by: 'heal/1'|'qwen3-reranker-0.6b'
}
```
**Storage.** `_system/heal/<device>.jsonl`, append-only. It syncs: `_system/` is in `sync_paths.dart`, and one file per device means no merge conflicts.
- `proposed` is never written for heal. Proposals are worked out fresh from the index and the files on every run, so no proposals file is needed.
- Status = the newest line per id, with two exceptions: `outdated` never overrides `applied` or `accepted`, and `ignored` expires after 7 days. Silence is not rejection.
- A record with `rejected` or `reverted` is never proposed again.
- The ledger line is written **before** the file is written. Its before text is the exact undo data.

**How the same record serves everything:**

| Use | tier | statuses |
|---|---|---|
| Heal auto-fix | 1 | applied, reverted |
| Heal review card | 2 | accepted, rejected, ignored, outdated |
| Enrich link suggestions | 2 | The existing `_system/enrich/feedback` is read through an adapter (same pattern as `loadDecisions`, attention.dart:109), not migrated |
| Link status (idea i) | — | Derived: no record = source text; applied = machine; accepted = user decision; broken = outdated |
| SLM shadow (idea iii) | 0 | `proposed`, written to `_system/heal/shadow/<date>.jsonl`, never to the ledger, never applied |

## 2. Heal engine
New core files:
- **`heal_detect.dart`:** `List<HealRecord> detectHeal(VaultIndex index, String Function(String path) read, HealLedger ledger)`.
  - Input is the index problems (`broken-link` and `ambiguous-link`; the `<status> link: <target>` message is parsed back), plus one new rule: `raw-ref`.
  - It reads only files that have problems.
  - It refuses to run when the index is degraded (more than 100 `metadata-fallback`, or `index-publish-held`).
  - One top-level function per detector. A const `detectorTier` map; ambiguous evidence always lowers tier 1 to a tier-2 card.
- **`heal_apply.dart`:**
  - `String? applyEdits(String current, HealRecord r)` applies spans in reverse order and checks `before` at `start`. If the offsets have shifted, it falls back to a unique occurrence of `before`, else returns null. It throws on `projects/thesis/` paths as a second guard.
  - `String? revertEdits(String current, HealRecord r)`: undo when the file sha matches `shaAfter`, or when each `after` occurs exactly once; otherwise null and a card "can't undo automatically".
  - Writes go through a callback, `Future<bool> Function(String path, String Function(String) transform)`. The app passes `mutateNote` (which handles the open editor buffer); the CLI passes storage.
- **Shared span finder:** `refNoteCalls(String source)` in scanner/link_resolution.dart, on top of `locateTypstCalls`. Returns start, end, unescaped target and label span.

**Where it runs:**
- **CLI.** `tylog heal <vault> [--only D] [--json] [--apply] [--undo ID] [--claim]` in bin/tylog.dart. `--apply` does only tier 1, and only if all of these hold:
  - this host is the one in `_system/heal/healer.json` (written once by `--claim`; this keeps the Studio PC or a second desktop out);
  - `pgrep -x TyLog` finds nothing (the `require_app_closed` rule from the Python tools);
  - the index is not degraded.

  Then, in order: backup to `~/.tylog/backups/heal-<stamp>/`, ledger line, write, compile each touched file before and after (revert a file that compiled before and fails after), reindex with `_republishIndexArtifacts`. If the broken-link count rose, the whole run is reverted. It prints a one-line summary (applied per detector / cards / broken before→after).
- **Mac background job.** The `org.tylog.indexer` plist runs `/bin/sh -c 'tylog index V && tylog heal V --apply'`. WatchPaths re-triggering is harmless: the second run finds no new proposals.
- **Mac app (open).** The CLI skips while the app runs, so on the healer host the app runs tier 1 after `refreshIndex`, through `mutateNote`, throttled to every 15 minutes.
- **Phones.** No tier-1 auto-fixes. They work out cards in memory when the Repairs screen opens. Accept and Undo go through `mutateNote` with the span precondition. If two devices accept the same card, the second one's precondition fails, so it writes `outdated` and edits nothing.
- **Cards screen.** A new `ReviewQueueType.heal('Repairs')` in lib/review_queue.dart, rendered in lib/app_mobile/enrich_flow.dart: the span before and after with about 40 characters of context, Accept / Decline / Later, and a "Recently auto-fixed" list with Undo. Merge cards call the existing `previewDuplicateMerge` / `mergeDuplicate`.

## 3. Port order (smallest first)
**Test vault:** `~/.tylog/w46-vault`, made from `~/.tylog/backups/vault-pre-w44-merge-2026-11-29.tgz` (it still has the damage), then `tylog index`.

**Acceptance for every detector:** `python3 -I tool/heal_parity.py ~/.tylog/w46-vault --detector D` prints `missing 0 extra 0`. The script imports the Python planner and compares (path, old, new) tuples with `tylog heal --json`. Every touched file must also compile.

| # | Detector | Tier | Python source |
|---|---|---|---|
| 1 | empty-target | 1 | dead_link_repair `empty` |
| 2 | journal-date | 1 | plain_names `plan_dates` + `date` group |
| 3 | literal-code | 1 | `plan_literal` (code, junk) |
| 4 | case-only | 1 | `case_only` |
| 5 | md-path | 1 if unique, else card | `md_path` |
| 6 | anchor | 1 if the heading is found | `anchor` (the largest group: 458 refs) |
| 7 | redirect | 1 | `id_map` + `repoint_links` + redirect Decisions from W45.14 |
| 8 | raw-ref | 1 | New rule: `#tylog.ref-note(...)` inside raw or comment spans of notes that have `import_format` becomes `[[L]]` / `[[T\|L]]` |
| 9 | same-name | 2 | `same_page_map` |
| 10 | create-page | 2 | `plan_pages` / `create_pages`; the stub uses `serializeNoteHeader` and `findExistingPage` |
| 11 | needs-import, drop-link, deleted-target | 2 | `plan_drops` + `IADE/`, `_assets/`, `.pdf` |

The raw-ref rule (8) has no Python twin, so its acceptance is unit tests plus compile.

**W45.0 acceptance:** on a copy of today's real vault, `tylog heal --json` covers 93/93 IADE links, each in exactly one record, with every tier-1 fix compiling. After the IADE packs are imported, apply plus accepted cards must give `dead_links_total` 0.

**Python retirement:** each ported function stays until parity passes and the engine has run on the real vault for one week. Then the function and its tests are deleted. `vault_dedupe.py`, `vault_filenames.py` and `vault_junk_articles.py` stay as one-off structural tools.

## 4. Prevention (Wave 45), ranked by repair saved
Counts are from the W44.9 baseline of 1852 broken refs.

| Rank | Source | Refs saved |
|---|---|---|
| 1 | `#Page N` / `Page#Heading` anchors: trace the origin, then the importer emits `ref-note(id, heading:)` | 458 |
| 2 | Shared link-rule fixture corpus (prevents Rust/Dart drift) | Enables all the rest |
| 3 | Importer skips `[[..]]` in code, inline code and HTML comments; empty targets become text; `title:: [[X]]` | Code/literal group + hidden damage |
| 4 | Journal-title targets become date-refs at import | 69+ |
| 5 | `.md` path targets resolved at import | 51 |
| 6 | Redirect Decisions from merge/rename/delete/dedupe, so links on unsynced devices heal at tier 1 | Covers `suffix_id`-style and dead-id cases (48) |
| 7 | One `findExistingPage` (folded title + aliases) in `createPage` | Duplicate pages (W44.16 merges) |
| 8 | One header shape (`_noteSource`, Rust `assemble_note`) | Merge refusals (W44.16/17) |
| 9 | Article-pipeline contract | Related links to pages that were pruned later |
| 10 | Logseq bullet tables | The rebuilt page (W44.37) |

## 5. Note features (Wave 47)
- **(i) Link status.** `linkStatus(path, target, ledger, index, enrichFeedback)` is computed when read. No index field and no `kVaultIndexVersion` bump. The UI shows it in one place first: a badge in lib/widgets/links_panel.dart (machine, with Undo / user / outdated; plain source text gets no badge).
- **(ii) Publish gate.** `holdIndexPublish(previous, next)` in maintenance.dart `buildIndex`, before `writeBytes`. Hold when notes shrink more than 20% (previous ≥ 500) or metadata-fallback exceeds max(100, 5× previous), unless `force`. A held index keeps the old file, adds the `index-publish-held` problem, skips the donor publish, and blocks heal.
- **(iii) Shadow SLM report.** `tylog eval-links --sample N` already gives the current resolver's candidates. Add `line`/`context` to its rows. `tool/shadow_rerank.py` (stdlib urllib, like enrich_worker.py) calls `$TYLOG_RERANK_URL/v1/rerank` on the Studio PC and writes tier-0 records. It prints top-1 agreement and accuracy against gold and against enrich accept/reject. It writes no `.typ` files.
- **(iv) Cluster diff.** `runClusterStep` also writes `_system/clusters/history/<date>.json` (keep the last 60). `tylog cluster-diff <vault> --from D --to D` calls `matchClusters` and prints appeared / split / renamed / merged / gone.

## 6. Tasks
Every task is test first and under 2 hours. Claude runs all cargo, flutter and dart gates; codex has no cargo network (see W44.22).

**Wave 45: prevention (after the W44 release)**

| Task | Who | What and files | DONE WHEN |
|---|---|---|---|
| W45.1 | Claude | Trace `#Page N`: grep the source packs for `[[#Page`, `#page=`; name the importer function; add a failing corpus case | Origin written in activity-plan.md |
| W45.2 | Ornith | `spec/fixtures/links/cases.jsonl`, at least 30 rows `{name, md, typ, targets, known?}`: code fence, inline code, HTML comment, `title::`, `[[]]`, 3 date forms, `#Heading`, `Page#H`, `.md`, alias, URL, `//`, `/* */`, raw, `#link` line, table cells | Every line parses, at least 30 |
| W45.3 | luna | `packages/tylog_core/test/link_fixtures_test.dart`: `scanNote(typ).outgoingLinks == targets` (rows with `known` skip) | `dart test test/link_fixtures_test.dart` green |
| W45.4 | luna (Claude runs) | `#[test] link_fixtures` in vault_import.rs via `include_str!` | `cargo test link_fixtures` runs; failures = W45.5–8 |
| W45.5 | luna | `preprocess`/`replace_wikilinks_with` (vault_import.rs:663/1081) skip code and comments | Corpus code/comment rows pass |
| W45.6 | luna | Empty targets become text (`wikilink_parts` :1125); `title:: [[X]]` becomes `X` (:193) | Rows pass |
| W45.7 | luna | Journal-title targets become `#tylog.date-ref` (reuse `journal_date` :606) | Rows pass |
| W45.8 | luna | Heading anchors and `.md` targets (plus the W45.1 case) | Rows pass |
| W45.9 | Claude | Native rebuild; `test/native_libs_fresh_test.dart`; re-import one sample pack | Broken links per group ≤ before |
| W45.10 | luna | `NoteRef? findExistingPage(notes, name)` in link_resolution.dart (NFKC casefold over title, aliases, stem; null if 0 or ≥2 matches) | Core test green |
| W45.11 | luna | `WorkspaceController.createPage` (workspace_controller.dart:1546) returns the existing page (all create paths go through it; verified for magic_flow and navigation_flow) | New `test/create_page_existing_test.dart` green |
| W45.12 | luna | `_noteSource` (lib/vault.dart:574) uses `serializeNoteHeader`; Rust `assemble_note` uses the same field order (`spec/fixtures/header/import.typ` read by both tests) | Created page compiles; both tests green |
| W45.13 | Ornith | Document `// tylog:auto-related` in docs/vault-format.md and spec/tylog-format-v1.md | grep finds 3/3 topics |
| W45.14 | luna | `Decision(source:'redirect', item: oldId, target: newId or '', context: merge/rename/delete/dedupe)` in `_mergeDuplicate`, `_renameNote`, `deleteNote`, CLI `_dedupe` | Flutter + `dedupe_test.dart` green |
| W45.15 | Claude | Turn the legacy Python manifests and `w44-merge-pairs.tsv` into redirect rows on the copy | Row count = merges done |
| W45.16 | user (pipeline repo) | `find_related` in tag_scan.py links only ids in `_index/index.json`; contract test against `spec/fixtures/auto_related.typ` | Pipeline test green |
| W45.17 | luna (low priority) | Logseq bullet-table corpus row (lib.rs:25) | Row passes or is marked `known` |

**Wave 46: heal engine**

| Task | Who | What and files | DONE WHEN |
|---|---|---|---|
| W46.1 | luna | heal_record.dart: parse/encode, status resolution, ignored expiry, malformed-line skip | `dart test test/heal_record_test.dart` |
| W46.2 | terra | heal_apply.dart: shifted offsets, duplicates, sha mismatch, thesis throws, re-apply is a no-op | `heal_apply_test.dart` |
| W46.3 | luna | `refNoteCalls` | `link_resolution_test.dart` |
| W46.4 | Ornith | `tool/heal_parity.py` + `tool/w46_metrics.sh` | Runs on the copy |
| W46.5 | luna | heal_detect.dart skeleton + empty-target; CLI dry-run `--json` | `heal_cli_test.dart`; parity 0/0 |
| W46.6 | terra | `--apply`, `--claim`, `--undo`: healer check, pgrep, backup, ledger first, compile before/after, regression revert, reindex | Temp-vault test with real `typst` |
| W46.7–W46.13 | luna, one each | Tier-1 detectors 2–8 from section 3 | Parity 0/0 (raw-ref: unit tests); compile 100% |
| W46.14–W46.17 | luna | Tier-2 detectors 9–11 | Unit tests; W45.0 coverage 93/93 |
| W46.18 | luna | `ReviewQueueType.heal` + cards in enrich_flow.dart | Widget test |
| W46.19 | terra | App accept/undo via `mutateNote`; healer-host tier 1 after `refreshIndex` | Flutter test: two devices accept, one edit, one `outdated` |
| W46.20 | Claude | Plist + install; real vault: backup, user yes, first `--apply` | Broken links not up; compile failures 0 |
| W46.21 | luna | Delete ported Python functions and their tests | `pytest tool` green, after one clean week |

**Wave 47: note features**

| Task | Who | What and files | DONE WHEN |
|---|---|---|---|
| W47.1 | luna | `linkStatus` | Test covers 4 statuses |
| W47.2 | luna | Badge in links_panel.dart | Widget test |
| W47.3 | terra | `holdIndexPublish` | `maintenance_publish_gate_test.dart` |
| W47.4 | luna | `line`/`context` in `sampleLinks` (eval_links.dart) | `eval_links_test.dart` |
| W47.5 | Ornith | `tool/shadow_rerank.py` + test with a fake `http.server`; asserts no `.typ` mtime changes | pytest green |
| W47.6 | user + Claude | Serve Qwen3-Reranker-0.6B on the Studio PC; 200-mention report | Report file exists |
| W47.7 | luna | Cluster history | `cluster_step_test.dart` |
| W47.8 | luna | `cluster-diff` | `cluster_cli_test.dart` |

**Dependencies:** W45.2 → W45.3/W45.4 → W45.5–8 → W45.9. W45.14 → W46.11 (redirect). W46.1–3 → W46.5 → W46.7+. W46.6 → W46.20. W45.10 → W46.15. W47.3 should land before the Wave 46 real-vault run (W46.20) if possible.

## 7. Risks, and what not to build
**Risks**
- Healing against a degraded index would "fix" links that are correct. The gate in W47.3 and the refusal in heal_detect.dart prevent this.
- A label containing `]` can produce broken Typst. The compile check before and after catches it.
- If the Mac app is always open, the CLI never applies anything. W46.19 covers that case.
- Undo after later edits works only on an exact sha match or a unique occurrence; otherwise it falls back to a card.
- Python retirement must wait for parity plus a clean week.
- I did not check that the Android write path (SAF `write`) is atomic.

**Not to build**
- A cross-device lease. A fixed healer host is enough.
- Automatic promotion of tier-2 detectors to tier 1.
- Per-link provenance inside `.typ` files or the index.
- Graph edge styles.
- Migrating the enrich ledger.
- A proposals file on disk.
- A UI for the shadow report.
- Heal for file renames or junk articles.

---
Not done: I did not run `graphify`, check Studio server support for `/v1/rerank`, or count the Wave 44 code/literal group. The main risk is writing to the real vault while the Mac app has a note open, so all app-side writes must go through `mutateNote`.

### Critical Files for Implementation
- /Users/berloga/Documents/GitHub/TypstSeq/packages/tylog_core/bin/tylog.dart
- /Users/berloga/Documents/GitHub/TypstSeq/packages/tylog_core/lib/src/scanner/link_resolution.dart
- /Users/berloga/Documents/GitHub/TypstSeq/packages/tylog_core/lib/src/maintenance.dart
- /Users/berloga/Documents/GitHub/TypstSeq/packages/tylog_import_core/src/vault_import.rs
