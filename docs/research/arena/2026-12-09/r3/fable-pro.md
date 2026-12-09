Sources and code claims re-checked; closing follows.

Citations: "memo" is `docs/plans/2026-12-09-tylog-agent-memo/README.md`. Research files are named by suffix under `docs/research/2026-12-09-`. The r2 files are in `docs/research/arena/2026-12-09/r2/`. Code is path:line.

# PRO closing

## Decision 1. Store
- **Concede:** "rebuilt from the synced vault plus `_system/derived`" (memo:56) is false for the whole DB. Revisions are immutable by trigger (`lib/database/tylog_database.dart:724-739`) and "App-authored nodes always win" (`:879`). The Phase B gate checks search only (memo:332).
- **Hold:** one shared query index is the destination.
  - The app already pays to reconcile two stores (`lib/retrieval/hybrid_search.dart:156-162`).
  - Fable-con concedes that one DB makes a cross-source `why` simpler, and its own alternative puts a SQLite file in `tylog_core` (fable-con r2, Decision 1).
  - A store per source is the control arm of the research question (`docs/thesis/conceptual-model.md:7`).
- **Verdict: change.** Split Phase B: first a read-only derived projection in core, then the writer move, gated on recovering an unpublished edit, a pending annotation and an interrupted import.

## Decision 2. Reproducibility
- **Concede:**
  - The gate is replay determinism, and the key is the rendered request plus model revision.
  - A Decision pins the output hash it reviewed, and the lowest-hash tie-break goes.
  - The equivalence test I cited covers only the deterministic part (fable-con r2, `rederive_equivalence_test.dart:12-59`).
  - Mac and P30 hash equality is untested (memo:256).
- **Hold:** a complete key, because a key that omits an input returns a silent wrong hit (Mokhov, `blind-privacy-sync-retrieval.md` Topic 15). A changed key marks the record stale and does not force a backfill; astra-pro r2 says the same.
- **Verdict: change**, as the memo's own review summary states (memo:297). Phone delivery of AST output is **open** until a Studio bundle is timed against an on-device rebuild on `.profiletest`.

## Decision 3. Sources
- **Concede:**
  - A refresh copies pending local files over the snapshot and stamps the new commit (`lib/github/mount_fetcher.dart:99-112`, `:125-131`).
  - The manifest keeps one sha and the old tree is deleted (`:132-141`), so "valid_from/valid_to taken from commit pins" (memo:73) has nothing to read.
  - The agent id comes from the caller (fable-con r2, `mcp.dart:77`).
  - Media and CSV extractors have no named task.
- **Hold:** commit pins, blob hashes and both opt-in modes. The security review says "Decision 3, memory mode: keep" (`blind-security-scopes.md:87`). `save_conversation` is no substitute, because it writes under `notes/` (astra-pro r2, `mcp.dart:719`).
- **Verdict: change.** Add a pin log, a local-draft source version and a connection-bound agent id. Derive code and md/typ first, then PDF.

## Decision 4. Extractors
- **Concede:**
  - Ids must not contain the commit (memo:68).
  - The parity key (memo:126) collapses same-named methods.
  - Edges are not file-local, so "re-derives only that file" (memo:336) is wrong.
  - The base rate of code-like terms in the vault is unmeasured.
  - TS/JS in tier one has no support in the node counts (fable-con r2).
- **Hold:** a native Dart extractor, now with a measured need. `lib/widgets/links_panel.dart` declares `build` three times (`:78`, `:189`, `:199`) and `work_surface.dart` six times (`:40` to `:1176`). Both Astra files report one graph node per file for them (astra-con r2 and astra-pro r2, Decision 4). An importer cannot keep a reviewer's choice between those methods.
- **Verdict: change.** Import first, count vault terms, then a Dart extractor that emits qualified names and ranges. Parity becomes a drift check. Other languages and communities are **open**.

## Decision 5. Ontology
- **Concede:**
  - No fixed number of relations.
  - The HermiT script prints `INCONSISTENT` and still exits 0 (`tool/ontology_hermit_check.py:17-18`), so the Phase E gate cannot fail.
  - A separate `relations` block adds only two flags over slots, so they go on slots.
- **Hold:**
  - The pack format and the PROV-O mapping in the ADR.
  - The Turtle export has a documented reader, Protégé (`docs/ontology/README.md:45`).
  - `transitive` has a consumer: a competency question follows `part_of` (`:29`), and only that relation is followed today (`:97`).
- **Verdict: keep**, with two cuts: no separate block, and no schema.org JSON-LD export until the supervisor names the target (memo:136).

## Decision 6. Memory lifecycle
- **Concede:**
  - The novelty line (memo:27) becomes "none documented in the sources read" (`agent-memory-systems.md` §5 and Cognee).
  - `_system/` is on the sync allowlist (`packages/tylog_core/lib/sync_paths.dart:30`), so a `private` directory is an access rule between agents and not a storage boundary.
  - Neither metrics tool records seconds per decision (fable-con r2, Decision 6).
  - A tool-free consolidator protects control flow, not content (`blind-security-scopes.md`, Topic 1).
- **Hold:** human over agent, append-only episodes, no agent hard delete, human-only erase, and two clocks; three of the four r2 files keep the clocks. The ledger effect is undecided, not refuted:
  - The 4 Dec null is real (`docs/thesis/2026-12-04-status-v2.typ:59`).
  - The held-out run has no date cutoff (`packages/tylog_core/lib/src/eval_links.dart:149-155`).
  - Accepted mentions also feed context as inline links (`packages/tylog_core/lib/src/enrich.dart:533-535`).
  - The mechanism works in a fixture (`packages/tylog_core/test/eval_links_test.dart:109-122`).
- **Verdict: keep** the authority core with explicit `propose`. The nightly consolidator and `private` storage are **open**, behind the injection set and a measured episode volume.

## Decision 7. Query
- **Concede:**
  - `as_of` becomes separate `valid_at` and `known_at`.
  - Three verbs replace three existing tools, and the list is set per mode.
  - "RRF costs nothing" was wrong: fusion buried title matches (`hybrid_search.dart:133-153`).
  - The vector cache is keyed by query text alone (`lib/retrieval/semantic_search_controller.dart:269-274`), so a reader filter needs a reader-scoped cache.
- **Hold:** fixed verbs, no query language, stdio first, `why`, and the ablation. "For 9 verbs the count is not the risk" (`blind-privacy-sync-retrieval.md:101`) supports replacing tools over adding them.
- **Verdict: change.** MCP resources are cut from the first release; the survey calls them "untested ground" (`agent-memory-systems.md`, R2).

## Decision 8. Views
- **Concede:**
  - The 50-node fallback has no source.
  - The 30-day promise (memo:115) holds only where an inverse is tested.
  - A rejection is keyed by surface and entity (`enrich.dart:615-617`), which is wider than "the same proposal" (memo:120).
  - The Mac-copy rate of 50% is one accept among ten shown (`docs/plans/activity-plan.md:3276`).
  - The Phase H gate checks layout only (memo:353).
- **Hold:** the mode picker, the Source lens with badges, Incoming batching and the "extractor score" label. Both CON files propose the same Incoming row with quoted evidence.
- **Verdict: change.** Two new widgets only. The repo atlas map and memory timeline are **open** until a task test runs on the existing Structure map.

## Decision 9. Gates
- **Concede:**
  - No memo gate measures the research question (memo:122-131).
  - Guessed targets are not pre-registered: "do not fix a recall target before the first run" (`blind-code-linking.md:126`).
  - The label set starts with Dart calls and references, about 440 labels (my arithmetic from fable-con r2: 139 + 81 per stratum, two strata).
  - Public benchmarks are reported, not gated.
- **Hold:** the four engineering gate families in CI, and our own numbers only.
- **Verdict: change.** Add the thesis comparison ahead of Phase B.

## Review summary: decisions that would change
- **Adopt as written:** the Decision 2 and Decision 7 rows, the explicit/prose split, the security rows once consolidation is enabled, and the design-science framing.
- **Drop the numbers:** six relations, 50 nodes and the 90% trigger stay logged values.
- **Defer:** `subjects`. My round-1 reason fails, because an unresolved mention has no entity link to traverse (astra-con r2, review table). Erase by explicit source or episode first.
- **Fix the memo text:**
  - Phases A and G still say "same DB hash" (memo:328, 350).
  - "Each ships alone" (memo:323) should read "merges alone".
  - The order of the NC rows against the AM rows is the user's call (`activity-plan.md:2828-2832`, `:3289-3297`).
- **Withdrawn:** my round-1 line "all nine decisions stand". Eight change in scope or staging. None is reversed in direction.

## The one change
**Add Gate 0 before Phase B: unified against per-source lookup, each with Decisions on and off.** Run it on a frozen vault with a dated cutoff, later-labelled spans that include missed mentions, and active review minutes. A null result is publishable.
- **It is the thesis's own measure.** The research question is comparative (`conceptual-model.md:7`), and "with and without the Decision ledger" and "better over time than per-source silos" are already listed (`:92-94`). The memo dropped them.
- **The only existing result is a null on a contaminated design** (`status-v2.typ:59`; `eval_links.dart:149-155`; `enrich.dart:533-535`).
- **All four r2 files ask for it.**
- **It is cheap.** The ledger switch exists (`eval_links.dart:113`, `:149`); the per-source arm is a candidate list restricted by origin (opinion).
- **Risk if skipped:** with "one release at the end" (memo:364), nine phases can pass their gates while the claimed contribution (memo:37) stays unmeasured.

Not checked: the `build` node counts inside `graph.json` (my grep found no match, so the count rests on the two Astra files), `index_donor.dart`, the `mcp.dart` line numbers cited by others, and the r3 drafts. `graphify query` was not run (no shell).

## Summary
1. Final tally: one keep (Decision 5), eight changes of scope or staging, no reversal of direction, and nothing cut whole.
2. Forced by code: the DB is not fully rebuildable, a mount has no pin history, `_system/` syncs, the HermiT gate cannot fail, and `as_of` needs two parameters.
3. Still held: one shared query index, a complete cache key, pinned sources, a native Dart extractor, human over agent, two clocks, and fixed verbs.
4. Open until measured: phone delivery of AST output, the consolidator, `private` storage, communities, and the two new maps.
5. Most important change: run the silo and ledger comparison on existing data before Phase B, and publish it even if it is null.
