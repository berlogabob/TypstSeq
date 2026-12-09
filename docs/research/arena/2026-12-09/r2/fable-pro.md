Citations: "memo" is `docs/plans/2026-12-09-tylog-agent-memo/README.md`. Research files are named by their suffix under `docs/research/2026-12-09-`. "Astra" and "Fable" are the two con openings in `docs/research/arena/2026-12-09/r1/`; "Fable 2" is Fable's numbered point 2 under that decision. Code is cited as path:line.

# PRO rebuttal

## Decision 1. Store
**Position: hold. Phase B's gate grows.**
- **Concede (both):** the drift DB holds a device-local write queue that cannot be rebuilt from the vault. `Revisions`, `OutboxEntries`, `DerivedInvalidations`, `ImportJobs` and `ImportItems` (`lib/database/tylog_database.dart:156-229`) are written in one transaction with the node or annotation (`:1196-1245`). The memo's move list names only index tables, and Phase B's gate checks search only. Change: the gate adds Astra's three recovery cases (an offline edit, an annotation awaiting upload, an interrupted import).
- **Concede (Fable 1):** `packages/tylog_core/pubspec.yaml` has no SQLite, and the memo never says what the JSON index becomes. Phase A still bumps `kVaultIndexVersion` (memo, Phases), so the JSON index stays as scanner output (my reading). The memo should say so.
- **Wrong (Fable's alternative, one SQLite file per source joined by the query service):** that is the "per-source silos" arm the research question compares against (`docs/thesis/conceptual-model.md`, Research question). It is the control, not the design.
- **Wrong (Fable 5, Handa):** the review that quotes Handa concludes that TyLog's "file-first store, with a rebuildable index, is the mitigation" (`blind-hci-attention.md`, Effect on the memo, Decision 5).
- **New evidence:** the app already pays for two stores. `mergeKeywordResults` exists because "The SQLite projection can lag synced files" (`lib/retrieval/hybrid_search.dart:156-162`). `projectNodes` already separates projection-only rows from authored rows (`tylog_database.dart:875-879`), and that split is the migration boundary.
- **Fable 3 (valid-time columns unused):** true (grep finds only the schema, generated code and `lib/database/portable_snapshot.dart:336-337`). The memo cites them as existing schema, and Decision 6 is their first writer.
- **Accept (Fable 4):** load `graphify-out/graph.json` into the schema on the P30 `.profiletest` and time it before Phase B. The memo already lists phone scale under "measurement settles it" (memo, Blind spots, last paragraph).
- **Cons disagree:** Astra wants no DB work and a read-only projection; Fable wants new SQLite files on the desktop. Astra's projection is what `evaluateLinks` already does (`packages/tylog_core/lib/src/eval_links.dart:1`), and it leaves agents on a 50-match text scan (`packages/tylog_core/bin/mcp.dart:139-141`).

## Decision 2. Reproducibility
**Position: hold. Two changes accepted.**
- **Concede (Astra):** markers and domain types also feed the prompt and the parser (`tool/enrich_worker.py:542-543`, `:581-582`), and the skip test at `:573` sees none of them. Accept Astra's key: a hash of the rendered request, model revision, decoding settings and parser version. That makes the memo's "the context given" exact (memo, The primitive).
- **Concede (both):** "lowest output hash" is a bad tie-break once a person has reviewed one output. Change: a Decision stores the output hash it reviewed, and replay prefers that output.
- **Wrong (Fable 2, "a complete key defeats the cache"):** candidates are not the live index. `select_candidates` keeps at most 30 entities that share a token with the note's own lines, then tops up from the previous 7 days (`enrich_worker.py:134-152`, `:489-512`). A new page re-keys only notes that share a token with its names or that fall in that window (my reading).
- **Wrong (Fable 2, 80 s per note):** that is the thinking-on figure. The same file gives about 3 s per day with thinking off (`enrich_worker.py:446-447`).
- **Wrong (Fable's alternative, model and candidates as fields, not key parts):** a key that omits an input returns a wrong hit silently (Mokhov, `blind-privacy-sync-retrieval.md` Topic 15, failure 4). Middle path (opinion): the key is complete, a mismatch marks the record stale, and replay keeps the recorded output until a scheduled re-derive.
- **Fable's single producer is already the memo:** "Heavy runs (LLM, OCR, ASR, big AST) happen on the Studio" (memo, Decision 4). Write-once names are the net for when that rule slips.
- **Fable 1 ("the gate proves nothing"):** conceded in round 1 as the replay wording. The gate still catches a real bug class: the repo already tests that re-derivation equals a full recompile, because drift would leave "the fleet quietly disagreeing" (`packages/tylog_core/test/rederive_equivalence_test.dart:8-11`).
- **Fable 3 (small files over SAF):** syncing only LLM, OCR and ASR output "removes most files and most failure modes" (`blind-privacy-sync-retrieval.md`, Effect on the memo). Accepted in round 1.
- **Cons disagree:** Astra puts more into the key; Fable takes inputs out. Astra needs every reviewed output to stay addressable; Fable keeps one file per note, which the worker overwrites on re-extraction (`enrich_worker.py:596-598`). Astra's requirement supports the review's write-once `<key>.<outhash>.json` names.
- **Astra's "start with enrichment alone" is Phase A** ("Enrichment re-keyed", memo, Phases).

## Decision 3. Sources
**Position: hold. Narrower first step.**
- **Concede (Astra):** verified. On refresh, a file with a pending outbox entry is copied over the new snapshot and keeps its old blob id or loses it, while the manifest takes the new commit sha (`lib/github/mount_fetcher.dart:99-131`). Change: the extractor hashes the bytes it reads, and a hash that differs from the manifest is a local-draft source version. Phase C's gate adds Astra's test.
- **Concede (Fable 1):** no research file names a task that needs mount images, media or CSV derived. Phase D starts with code plus md/typ in one mount; the other extractors wait for a named task.
- **Wrong (Fable 2, "a second model"):** an episode is an Item from a Source with a derivation, and a promoted fact is a Link plus a Decision (`conceptual-model.md`, Entities; Source and derivation). Supersession already has a state, `obsolete` (`docs/adr/0002-knowledge-states.md`, Decision). Concede that the memo should print this mapping as a table.
- **Wrong (Fable's alternative, agent memory through `save_conversation`):** by its description it writes a note and links it from today's daily page (`mcp.dart:70-72`), so every agent session lands in the human's journal. Astra rejects the same tool because `agent` comes from the caller (`mcp.dart:77`).
- **Concede (Astra):** memory mode must take the agent id from the connection, as the memo states (memo, Decision 6, Scope rules), and ignore that argument.
- **Fable 3 (no loan data):** true (`docs/thesis/2026-12-04-status-v2.typ`, What is still open). Those rows are "Pending (user)", so they wait on human actions, not on engineering time (opinion).
- **Cons disagree:** Fable builds agent memory on `save_conversation`; Astra calls it a poor starting point. Fable ships file-based agent memory now; Astra defers agent episodes.

## Decision 4. Extractors
**Position: hold the native extractor. Fix the id; import first.**
- **Concede (Astra):** a commit in every node id breaks both the changed-file-only gate and Decision survival. The research file had the fix: `<repo>@<commit-or-blob>/<path>#…` (`code-atlas-tools.md` §3(c)); the memo dropped "or-blob". Change: the id uses the blob, so an untouched file keeps its ids. A Decision binds to (repo, path, kind, qualified name), and the commit marks the occurrence.
- **Accept Astra's three tests** in the Phase D gate. The resolver already abstains on two plausible targets (`eval_links.dart:166`, bucket "review").
- **Concede (both), sequencing:** import first. The parity gate already runs `graphify extract --code-only` (memo, Decision 9), so loading its EXTRACTED rows gives a symbol table before any Rust is written.
- **Accept (Fable 5):** count the backticked identifiers and paths in the vault that match symbol names. If the count is near zero, the "highest-value edge" claim fails.
- **Wrong (import instead of an extractor):**
  - graphify stores only a start line (`code-atlas-tools.md` §3(c));
  - its community ids reshuffle with the algorithm (§1);
  - byte-identical output across runs is untested (memo, Still open);
  - a third-party review reports incremental graph loss on v0.9.42 (§1);
  - it is a Python tool, so no phone can recompute it, and the review's fix for Decision 2 is per-device recompute (memo, review item 15). Fable 3 names this contradiction and does not resolve it.
- **Wrong (Fable 2, SCIP first):** SCIP needs one index per project per revision from language indexers, and that precision "is not available" on the phone (`code-atlas-tools.md`, SCIP section and §3(b)). Take its split of symbols and occurrences as the id model once `scip.proto` is read, which the memo already schedules (memo, Still open).
- **Wrong (Fable 1, "best outcome is equality"):** the report lists what graphify lacks: note-to-symbol edges, a correction that outranks the extractor, and as-of queries (`code-atlas-tools.md` §3(b)). Parity is the floor.
- **Fable 4 (14 grammars):** the list is an order, and the gate needs three commits (memo, Decision 9). The memo should say "Dart first, gate, then the rest".
- **Concede, clustering:** the default entry is the directory tree; communities become a colour lens later. Even the best clustering matches real architectures only modestly (Garcia 2013, `blind-code-linking.md` Topic 12).

## Decision 5. Ontology
**Position: hold the pack format. Exports wait.**
- **Concede (both):** the export has no named consumer. Anything beyond the ADR mapping waits for the supervisor's answer, which the memo already lists as open (memo, Still open).
- **Hold:** the `schema` name per kind and the PROV-O mapping in the ADR. A design-science thesis needs a transferable design principle (Baskerville 2018, `blind-method-evaluation.md` Topic 6), and a mapping to frozen Recommendations states the model in shared terms (opinion).
- **Wrong (Fable 2):** the section Fable quotes concludes that the `relations` block "needs no external ontology" (`literature-and-vocabularies.md` §4.4). That argues for a local block.
- **Wrong (Fable's alternative, `inverse` only):** slots already carry type, range, domain and max (`packages/tylog_core/lib/src/ontology.dart:12-19`). The block adds only `inverse` and `transitive`.
- **Cons disagree:** Astra says the Gnowsis study (n = 8) cannot pick the number six; Fable uses the same study to cut relations. I side with Astra: no fixed number, and measure minutes per pack entry.

## Decision 6. Memory lifecycle
**Position: hold. The consolidator ships second.**
- **The 4 Dec null (Fable 1, Astra):** true as reported (`status-v2.typ`, Link evidence). It is narrow.
  - The resolver links an exact name without the ledger; the ledger only adds candidates and a prior (`packages/tylog_core/lib/src/enrich.dart:795-825`, `:634-644`, my reading).
  - The rule linked 130 of 156 rows, so at most 26 could move (19 review, 5 propose, 2 wrong; my arithmetic).
  - The evaluator drops feedback for the same note and surface (`eval_links.dart:149-155`), so only another note's accept can help.
- **It does not reach this decision.** Here the Decision is authority: who may promote, and what outranks what. The review argues against learning auto-accept rules from accept history (Salerno 2026, `blind-hci-attention.md` Topic 2).
- **Concede:** run the ablation before Phase B and publish a null if it holds.
- **Wrong (Fable 2, "capped or bypassed"):** the cap is on proposals shown, and "the rest stay as a count" (`blind-hci-attention.md`, Effect on the memo). Waiting items stay `proposed` (ADR 0002). Facts below human trust are never auto-applied (`blind-security-scopes.md`, Effect on the memo).
- **Concede (both), sequencing:** Phase G starts with episodes plus an explicit `propose` into Incoming. The nightly consolidator ships after the injection set exists.
- **Wrong (no consolidator at all):** add-only memory keeps duplicates and contradictions (Mem0 [S18], `agent-memory-systems.md` §3, Avoid). Without dedup every agent write is a queue row, which is the flood Fable 2 warns about.
- **Fable's v0 is the memo's layout:** a directory per agent, files, proposals through Incoming (memo, Decision 3).
- **Wrong (Astra, a device-local inbox):** it adds device-local primary state, which Astra objects to in Decision 1, and it breaks "the vault files stay the source of truth" (ADR 0002, Consequences).
- **Concede (Astra):** an erase must report which copies it reached. The review's device acks and server checklist do that (`blind-privacy-sync-retrieval.md`, erase steps 4-5).
- **Fable 4 (bitemporal demand):** concede that no measured user task asks for it. Hold the four timestamps: supersede-without-delete needs them, and LongMemEval tests knowledge updates and temporal reasoning (`literature-and-vocabularies.md` §3.6). Defer the date picker.
- **Concede (Fable 5):** log episodes per agent per day from Phase C and set the cap from that.
- **Cons disagree:** Fable requires a non-zero ledger effect before any memory work; Astra says a null "should be publishable".

## Decision 7. Query
**Position: hold the verbs. Fix the count.**
- **Concede (Fable 1):** 11 tools exist (`mcp.dart:11-161`), and 9 more makes 20. Change: `recall`, `get` and `neighbours` replace `search`, `get_note` and `backlinks`, and the mode picker sets the list. That gives 9 tools in read-only, 12 in memory mode and 14 in notes-assist (my count, assuming modes do not stack). The literature has no threshold between 5 and 30 tools (`blind-privacy-sync-retrieval.md`, Still unknown).
- **Wrong (Fable's alternative, FTS in MCP `search`):** FTS5 lives in the drift schema (`tylog_database.dart:1247-1255`), and `tylog_core` has no SQLite. Fable's Decision 7 needs the move that Fable's Decision 1 refuses.
- **Wrong (Astra, "one `as_of` cannot express both"):** the shared filter carries separate valid and recorded ranges (memo, Decision 7); `as_of` is shorthand. Concede that the shorthand needs one stated meaning, and take the Monday/Wednesday case as an acceptance test.
- **Concede (Astra):** fusion already failed here once. Name matches go first because fusion put a title match third (`hybrid_search.dart:133-153`). Phase B names only `fuseSearchHits`; `mergeHybridSearchResults` must move too.
- **Concede (Fable 4):** the end-to-end question is prose-to-code only. Add an explicit-mention question.
- **Cons agree** on read-only first and an ablation before dense retrieval. The ablation is already in the review (memo, review item 10).

## Decision 8. Views
**Position: hold. Fewer new widgets.**
- **Wrong (Fable 1, "six new surfaces"):** the Source lens extends the Origin filter that already sits on all maps (`docs/plans/2026-11-28-graph-atlas/README.md`, Design), and Incoming exists. Fable's alternative (existing lens, hidden by default) is the memo's own text.
- **Concede:** build the repo atlas as a mode of the Structure map and the memory timeline as a mode of Timeline. Only the mode picker and the cross-links view are new.
- **Fable 3 (2,055 communities):** that is about 13 nodes per community (27,536 / 2,055, my arithmetic from `code-atlas-tools.md` §2), well under the 50-node fallback. Entry is from a link or a search hit, not from a community list (opinion).
- **Concede (Astra):** "ignored" is shown minus decided (`tool/enrich_learning.py:55-66`), so an offer still waiting counts as ignored. Report Astra's five states. The Decision row already has seen, scheduled, dismissed and ignored (`conceptual-model.md`, Attention and Decision).
- **Concede (Astra):** the 30-day precedent covers deletes (`second-brain-ux.md` §2.3). Memory-mode writes are reversible by construction: append-only, supersede, never delete. Notes-assist writes get the promise only where an inverse is tested.
- **Concede (Fable 4):** the Phase H gate checks layout only. The graph-against-list task goes in as a report.
- **Cons disagree:** Fable wants that test on an existing map before anything is built; Astra starts with a list and one Incoming row and asks for no map test.

## Decision 9. Gates
**Position: hold four families. Add the thesis measures.**
- **Concede (both):** no memo gate measures the research question. Add the thesis measures (`conceptual-model.md`, What the thesis measures) to Phase A and run Astra's 2×2.
- **New evidence:** both arms are flags in the memo's design. Per-source lookup is the `origin` filter on `recall` (memo, Decision 7), and ledger on/off already exists (`eval_links.dart:113`, `:149`). One DB makes the silo arm a filter, not a second system (opinion).
- **Wrong (Fable's alternative, the 156 rows as the gate):** Astra shows why that set cannot settle it: 33 pages were created during review, the sample starts from extracted mentions, and feedback has no date cutoff (`status-v2.typ`; `eval_links.dart:43-99`). The 156 rows are a pilot; Astra's later frozen-inventory set is the gate.
- **Wrong (Fable 3, drop public benchmarks):** they are the bridge for n = 1 (`blind-method-evaluation.md` Topic 6, external validity). Astra's own framing (Peffers, FEDS) includes that bridge.
- **Concede (Astra):** 24 of 30 gives a 95% Wilson interval of about 63–90% (my check), not ±9 points. Size the set by the smallest paired difference worth detecting and use paired tests (Smucker 2007, `blind-method-evaluation.md` Topic 7).
- **Concede (Astra):** a trace proves only an exercised call. Trace coverage and graphify agreement are separate, labelled diagnostics.

## Review summary: decisions that would change
- **Fable 1 ("adds 30, cuts none"):** round 1 cut or deferred `subjects`, a new label model and most of the 5,000 labels. This round defers exports, media and CSV extractors, the nightly consolidator, communities, the date picker and two map widgets.
- **Fable 2 (5,000 labels):** agreed in round 1, with the same arithmetic.
- **Wrong (Fable 4, "ships alone" contradicts "one release"):** a phase ships by merging and passing its gate. Gates run on a copy of the real vault (memo, Phase A) and on the P30 `.profiletest` build, which "already has a real-vault copy" (`AGENTS.md`, On-device profiling). That feedback needs no release.
- **Wrong (Fable 5, "in neither framing"):** the natural-language rows name GitHub mounts as a connector to audit for write-back (`docs/plans/activity-plan.md:2831`), and NC.1 is a propose, confirm, write primitive (`:2828`), the same Decision flow. Concede the ordering question: NC rows are "(later)" while AM rows are queued (`:3289-3297`), and that order is the user's call.
- **Astra (phase gates still say "same hash"):** the review changes are "awaiting the user's decision" (memo, Review findings), so the phase text is pending, not contradictory. Accept the rewording in Phases A and G and in Verification.
- **Accept (Astra):** compare a Studio-built compact index with an on-device rebuild on `.profiletest`. That measurement settles my round-1 objection to per-device AST recompute.
- **Accept (Astra):** the test that a private episode leaves another agent's answers unchanged. It conflicts with the review's "1 hidden source" in `why` (`blind-security-scopes.md`, Decision 7), so hidden counters stay in the human UI only.
- **Concede (Astra, novelty wording):** the survey says "absence not proven" and records Cognee promoting "accepted session knowledge" (`agent-memory-systems.md` §1 Cognee, §5). The claim becomes "none documented in the sources read", plus the gap in peer-reviewed work (`literature-and-vocabularies.md` §3.5).
- **Agree (Astra):** the six-relation target, the 50-node fallback and the 90% trigger stay logged numbers, not gates.

Not checked: the size of the feedback ledger in the real vault, the `save_conversation` handler body, `scip.proto`, the HermiT script, and whether notes-assist writes have any revision history.

## Summary
1. No decision is reversed. About a dozen verified catches become gate rows, one id fix and wording: write-queue recovery, id by blob, Decision-pinned outputs, draft against pin, tool lists per mode.
2. Most con alternatives restate the memo at smaller scope (the Phase A re-key, per-agent files, the Origin lens, a single producer) or contradict each other (bigger or smaller key, `save_conversation` yes or no, 156 rows or a new set, drop or keep the public bridge).
3. Two alternatives fail on their own terms: Fable's FTS search needs the DB move it rejects, and a graphify importer leaves the phone with no atlas.
4. The 4 Dec null is real but narrow (at most 26 movable rows), and Decision 6 uses the ledger as authority, not as a learner.
5. Sequencing conceded: the ledger and silo ablation and the symbol-mention count run before Phase B, import comes before the native extractor, and propose-only memory comes before the consolidator.
