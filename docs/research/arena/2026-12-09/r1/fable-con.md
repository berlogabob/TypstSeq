**Position:** the memo is a nine-phase platform build whose gates do not test the thesis question, and it rests on a Decision ledger whose learning effect has so far measured zero. Cut it to a thin slice and measure before building.

## Decision 1: Store

1. **"Move" hides a merge of two stores.** `packages/tylog_core/pubspec.yaml` has three pure-Dart dependencies and no SQLite. The CLI and MCP run on the JSON index (`kVaultIndexVersion = 28`, `packages/tylog_core/lib/src/models.dart:576`), and the drift DB is a second, app-only store. The memo never says what happens to the JSON index.
2. **The drift DB is not a rebuildable index today.** `projectNodes` keeps app-authored nodes with revisions ("App-authored nodes always win", `lib/database/tylog_database.dart:876-879`). The schema also holds `Revisions`, `OutboxEntries` and `ImportJobs` (`:157-220`), which look like primary state; I did not trace whether each can be rebuilt from the vault.
3. **The cited temporal slot is unused.** `validFromMs`/`validToMs` appear only in the schema (`tylog_database.dart:58-59`) and the export (`lib/database/portable_snapshot.dart:336-337`). The only drift edge insert I found is the importer (`lib/database/portable_import.dart:213`).
4. **Phone cost is unmeasured.** README "Not evidence-backed" lists P30 index scale with derived nodes and FTS5 + vector size as open. graphify gives 27.5k nodes and 40k links for this one repo (README Decision 9).
5. **The closest precedent failed on this.** Handa's post-mortem blames "a huge central store" (blind-hci, Topic 14).

Alternative: no merge in Phase B. Keep the JSON index for notes and put code and agent rows in a separate SQLite file per source, desktop only, joined by the query service. Before deciding, load `graphify-out/graph.json` into the schema on the P30 `.profiletest` and time it.

## Decision 2: Reproducibility

1. **The headline gate proves nothing.** "Same hash" holds only because outputs are cached (literature report §3.1, "Challenge to carry"), and blind-method calls it "true by construction". No peer-reviewed work supports caching as an LLM reproducibility strategy (blind-method, "Still unknown").
2. **A complete key defeats the cache.** Entity candidates come from the live index (`tool/enrich_worker.py:541`, `:579-580`). If they join the key, a new entity page can change the key of an unchanged note (my reading of the code). The worker's own comment puts a backfill at about 80 s per note (`:546-547`).
3. **Sync failure modes are already known here.** Blind-privacy Topic 15 lists same-key divergence, torn files, deletion resurrection (a bug class this project has had) and thousands of small files over SAF, "already the slow path on the P30".

Alternative: one producer. Only the Studio writes LLM, OCR and ASR output, so "same key, two values" cannot happen. Keep the current one-record-per-note layout, which is already an atomic temp-and-rename (`enrich_worker.py:596-598`). Record the model and a candidate-list hash as fields, not key parts. Keep the hash check as a CI regression test and report only measured rerun agreement as thesis evidence.

## Decision 3: Sources

1. **Scope jumps from one file type to about fifteen.** Today only `.typ` under `ext/` is indexed (README Decision 3). No research file names a user task that needs mount images, media or CSV derived.
2. **Memory mode adds a second model beside the thesis model.** The conceptual model has Source, Item, Mention, Link, Entity and Decision (`docs/thesis/conceptual-model.md`, ER diagram). Episode and bitemporal Fact are in neither the diagram nor the RQ's "one provenance-aware Item model".
3. **The existing institutional source still has no data.** Loan tasks are 0, the effort table and shelf count are pending, and the loan gold set is not started (`docs/thesis/2026-12-04-status-v2.typ`, "What is still open").

Alternative: Phase C covers code plus md/typ, one mount (this repo), desktop only. An agent is a Source through what exists: `save_conversation` already writes a note (`packages/tylog_core/bin/mcp.dart:70-72`), so a conversation is an Item and its proposals go through `propose_mention` (`:29`). That adds no new write path.

## Decision 4: Extractors

1. **The gate's best outcome is equality with an installed tool.** graphify already yields 27,536 nodes and 39,999 links here, 99.7% from the AST, under Apache-2.0/MIT (code-atlas §1, §2).
2. **The more accurate option was not read before deciding.** SCIP gives "compiler-grade symbol identity, which tree-sitter does not", with indexers for Dart, Rust, Python and TS/JS (code-atlas, SCIP section). `scip.proto` is still an unread source (README "Still open"). No published accuracy exists for tree-sitter name resolution (blind-code-linking, Topic 4).
3. **Phone contradiction.** The Rust crate has no tree-sitter today (`packages/typst_flutter/rust/Cargo.toml`). Phones "never run the extractor" (code-atlas §3(b)), yet the review reverses phone replay for AST output and leaves delivery an "open question" (README review, item 15).
4. **The language list is far wider than the data.** It names about 14 grammars before the first parity gate (my count of README Decision 4). Dart is 17,669 of 22,142 code nodes (code-atlas §2).
5. **The "highest-value edge" needs only a symbol table.** Explicit mentions reach about 96% (RecoDoc), while prose links reach F1 0.2–0.55 (blind-code-linking, Topic 3). No file counts how often the vault's notes name a symbol at all.

Alternative: Phase D is an importer. Map graphify `graph.json` (EXTRACTED edges only) into the derived schema with `graphify@0.9.125` as the extractor in the run record. First spend one day counting backticked identifiers and paths in the vault that match symbol names. Group repos by directory (`contains`) instead of communities, since even the best clustering matches real architectures only modestly (Garcia 2013, blind-code-linking Topic 12).

## Decision 5: Ontology

1. **The export has no named consumer.** "Google open knowledge format" is unconfirmed (README "Still open"; literature report §4.3).
2. **The two things the memo adds have no vocabulary.** "Code relations and confidence have no home anywhere stable" (literature report §4.1).
3. **Precedent argues against it.** "Using RDF just made it harder" (Handa), and has-part plus is-related sufficed in Gnowsis (blind-hci, Topic 14).
4. **The HermiT gate tests an export the app never reads.**

Alternative: the mapping table in literature report §4.1 goes into the ADR and nothing ships in code. Ask the supervisor the format question first. The `relations` block gets `inverse` only, and code relation names are a fixed enum in the importer.

## Decision 6: Memory lifecycle

1. **The ledger's core claim is unproven.** "An empty ledger and the held-out ledger give the same numbers" (`status-v2.typ`, "Link evidence"). The RQ clause "improves from those decisions over time" has no support yet, and this decision extends the ledger to a new domain.
2. **The novelty is weakened by its own fix.** Human approval is "not supported" as safety (README review, item 2). The proposed cap of 20 per day and the over-90% audit trigger mean most facts either wait or bypass the human.
3. **Five defences guard one unmeasured path.** No paper measures injection against a consolidation write path, and spotlighting does not hold alone (blind-security, "Still unknown"; Nasr 2025).
4. **Bitemporality has no demand evidence.** Eight of nine surveyed systems ship without it (agent-memory §5), and no benchmark measures as-of recall (README blind spot 7).
5. **No file states how many agents connect or how many episodes they write per day.**

Alternative: memory v0 is files only, in the Letta MemFS shape that the memory report lists under "Copy". Each agent gets a directory, and writes are proposals through the existing Incoming. There is no LLM consolidator, so the untested write path does not exist. Visibility is two values enforced by directory, so no label algebra is needed. Before any of it, rerun the 156-row gold set with and without the ledger and require a non-zero difference.

## Decision 7: Query

1. **"Under 10 verbs" is false in sum.** The MCP already has 11 tools (`mcp.dart:13-151`), and notes-assist keeps them (README Decision 3). Nine more makes 20 (my count).
2. **The new verbs duplicate old ones.** `recall`/`get`/`neighbours` overlap `search`/`get_note`/`backlinks`, and overlap is what the review names as the real risk (blind-privacy, Topic 11).
3. **Fusion is unproven here.** That holds for small personal corpora and for ru/en/pt (README review, item 10).
4. **The end-to-end test is one prose-to-code question.** That is the regime with recall of 0.03–0.06 on large repos (blind-code-linking, Topic 3).

Alternative: replace the substring `search` (`mcp.dart:139-141`) with FTS plus date, kind and origin filters. Add one verb, `why(id)`, which returns the provenance already stored per mention (`enrich_worker.py:591-594`). Build a 30-query gold set, run the ablation, then decide on dense retrieval.

## Decision 8: Views

1. **Six new surfaces land on a screen that already has six maps** (`docs/plans/2026-11-28-graph-atlas/README.md`, Design).
2. **No study shows a graph view helps personal re-finding** (README review, item 13). No file reports a usefulness test of the existing maps either.
3. **The scoped entry point is itself a picker problem.** graphify finds 2,055 communities in this repo (code-atlas §2).
4. **The Phase H gate checks layout, not usefulness.**

Alternative: no new maps. Code and agent rows enter through the existing Origin lens and filter, hidden by default. A repo opens in the built Structure map, and agent items in the Timeline map. Run the graph-versus-list task test on an existing map before building anything.

## Decision 9: Gates

1. **No gate measures the RQ.** The thesis measures accept rate, decision latency, ignore rate, gold with and without the ledger, and coverage against per-source silos (`conceptual-model.md`, "What the thesis measures"). The memo has no silo baseline.
2. **Parity is not correctness** (README review, item 4).
3. **LongMemEval and LoCoMo measure none of the claims** (README review, item 7) but stay as cost.

Alternative: two thesis gates on existing data. The first is a ledger and silo ablation on the 156-row gold set. The second is attention metrics from `_system/decisions`, where `tool/enrich_learning.py` already computes accept rate per window. Determinism and speed stay as CI tests, and the public benchmarks are dropped.

## Review summary: decisions that would change

1. **It adds about 30 items and cuts none** (my count).
2. **The label budget is not multiplied out.** 139 edges per language × relation stratum (blind-code-linking, Decision 9) is about 5,000 hand labels for four languages and nine relations (my arithmetic). That comes on top of the 120-item gold set, a note-to-symbol set, an injection set, 20-seed stability runs and a task study, all for one annotator with two human measurements pending since 4 Dec (`status-v2.typ`).
3. **"Readers pick the lowest output hash" chooses between two LLM outputs arbitrarily.** A grow-only set also fights the erase closure. A single producer removes both problems.
4. **The plan contradicts itself.** Phases "each ship alone", but "one release at the end, after all phases" (README, "Phases" and "Checks carried"). Nine index-touching phases then get no real-vault feedback.
5. **Thesis risk.** `docs/plans/activity-plan.md` has 38 open rows. The sentence-to-action rows NC.1–NC.5 are "(later)" (`:2828-2832`) while AM.A–I are queued (`:3289-3297`). The session memory note `thesis-framing-layer` (outside the repo; I did not read the proposal) says the thesis core is a natural-language layer over OLT, GitHub issues and the calendar. Agent memory and a code atlas are in neither framing.

Alternative: accept only the changes that remove work (single producer, explicit mentions only, list before graph, benchmarks as non-evidence). Reject each addition unless it comes with a cut.

Not checked: the vault and the thesis proposal were not read, and I did not confirm whether raw SQL inserts edges or whether Annotations and Revisions can be rebuilt from files.

## Summary

1. The gates test engineering properties; none tests the RQ, and the ledger's learning effect is zero so far.
2. Decisions 1, 2 and 4 rest on unmeasured phone cost, a cache that is true by construction, and an extractor whose best case equals graphify.
3. Decision 6 defends a consolidation path that could be removed, and its human gate is capped or bypassed by its own fix.
4. The review adds about 30 items and thousands of hand labels and cuts nothing; "ships alone" contradicts "one release at the end".
5. Thin slice: ledger ablation first, graphify import plus explicit-mention links, FTS `search` plus `why`, file-based agent memory.
