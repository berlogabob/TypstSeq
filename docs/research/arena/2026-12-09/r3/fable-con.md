Citations: "memo" is `docs/plans/2026-12-09-tylog-agent-memo/README.md`; research files by suffix under `docs/research/2026-12-09-`; the four rebuttals are `r2/fable-pro`, `r2/astra-pro`, `r2/astra-con` and my own `r2/fable-con`; code is path:line. Verdicts and alternatives are (opinion) unless cited.

## Decision 1: Store

- **Concede:** my FTS `search` needs SQLite in core, and `tylog_core` has none (`packages/tylog_core/pubspec.yaml:9-12`). So some core index is needed (fable-pro).
- **Concede:** one file per source leaves the query service reconciling freshness and ids, and per-source lookup is the control arm, not the design (astra-pro, fable-pro).
- **Hold:** the app DB is not "rebuilt from the synced vault" (memo:56). Revisions, OutboxEntries, DerivedInvalidations, ImportJobs and ImportItems are device-local (`lib/database/tylog_database.dart:157-229`). Both PROs now concede this.
- **Hold:** the Phase B gate still checks search only (memo:332).
- **Verdict: change.** One derived read index in `tylog_core`. The write tables stay in drift until the three recovery tests and the vault-isolation test pass. Measure size and time on the P30 `.profiletest` first.

## Decision 2: Reproducibility

- **Concede:** my churn claim was overstated. Candidates are capped at 30 and must share a token with the note (`tool/enrich_worker.py:134-152`), plus a 7-day window (`:489-512`).
- **Concede:** a key that omits an input returns a wrong hit silently, so the key is the full rendered request (fable-pro, blind-privacy Topic 15). My "fields, not key" loses.
- **Concede:** write-once names for reviewed outputs, because the worker overwrites one file per note (`:596-598`).
- **Hold:** a key mismatch marks a record stale and does not trigger a backfill.
- **Hold:** "same DB hash" on the Mac and the P30 is unproven (blind-method, "Still unknown"), and the gates still say it (memo:123, :328, :350, :393).
- **Verdict: change.** Full key, a Decision pinned to the output hash it reviewed, replay wording, and Phase A scoped to enrichment only.

## Decision 3: Sources

- **Concede:** `save_conversation` is the wrong base for agent memory (fable-pro, astra-pro). My r1 shortcut fails.
- **Concede:** an episode is an Item and a fact is a Link plus a Decision, so this is not a second model once the memo prints the mapping (fable-pro; `docs/thesis/conceptual-model.md`, "Entities").
- **Concede:** PDF has a named task (memo:386), and 83 equipment and 51 place notes exist as institutional targets (`docs/thesis/2026-12-04-status-v2.typ`, "Re-check, 8 Dec").
- **Hold:** all four files agree a mount can hold bytes that are in no commit, so `valid_from/valid_to` from pins (memo:73) has no data yet.
- **Hold:** `private` is a label, not a boundary. Episodes go under `_system/agents/` (memo:65), and `_system/` is in the sync allowlist (`packages/tylog_core/lib/sync_paths.dart:21-31`). Encryption is "not researched" (memo:134).
- **Verdict: change** for mounts: one repo, code plus md/typ, then PDF; verified blobs, a pin log and a local-draft version. **Open** for memory mode.

## Decision 4: Extractors

- **Concede:** "import graphify instead of building" is withdrawn as a destination. `lib/widgets/work_surface.dart` has six `build` declarations (lines 40, 100, 349, 572, 785, 1176), and astra-pro reports one graph node for them. I could not read `graph.json` to confirm the node count.
- **Concede:** ids by blob and qualified name, with the commit as an occurrence (fable-pro).
- **Hold:** the same collapse breaks the parity key `(file, norm_label, kind)` (memo:126). Parity is the wrong correctness gate, not just an unvalidated one.
- **Hold:** the gap found is symbol identity. SCIP gives "compiler-grade symbol identity, which tree-sitter does not" and lists a Dart indexer (code-atlas, SCIP section).
- **Hold:** fable-pro's phone objection to SCIP assumes per-device recompute. The research premise is that the P30 "never runs the extractor" (code-atlas §3(b); memo:77).
- **Hold:** nobody has counted code mentions in the vault, so "highest-value edge" (memo:76) is a guess. Fable-pro agrees the claim fails if the count is near zero.
- **Verdict: change.** Order: the count, then the graphify baseline, then the six-`build` fixture run with scip-dart against tree-sitter on the Studio, then Dart only. **Cut** call graphs, communities and TS/JS from the first pass.

## Decision 5: Ontology

- **Concede:** Turtle has a named reader, Protégé (`docs/ontology/README.md`, "Export").
- **Concede:** a transitive relation is used: competency question 2 follows `part_of` (`packages/tylog_core/lib/src/ontology.dart:441-468`). My r2 opinion was wrong for that relation.
- **Hold:** the same file says "Not built: General inverse/transitive inference (only `part_of` is followed)". The one relation that is needed works without a `relations` block (memo:79).
- **Hold:** the HermiT gate (memo:344) cannot fail. The script prints `INCONSISTENT` and exits 0 (`tool/ontology_hermit_check.py:17-18`). The fix is one `sys.exit(1)`.
- **Verdict: keep** the pack format and the PROV-O mapping. **Cut** the `relations` block, auto-enabled packs, new exports and the number six until a competency question or a consumer needs them.

## Decision 6: Memory lifecycle

- **Concede:** the learning mechanism exists. A fixture turns an ambiguous André into a correct link (`packages/tylog_core/test/eval_links_test.dart:109-122`).
- **Concede:** the 4 Dec null is narrow (at most 26 movable rows, fable-pro) and contaminated, since an accepted mention also becomes an inline link (`packages/tylog_core/lib/src/enrich.dart:533-535`). I withdraw "non-zero effect before any memory work"; a null is publishable.
- **Concede:** authority (a human outranks an agent) is a separate claim from learning, and two clocks are cheap as fields.
- **Hold:** the real vault has shown no learning effect three times: 40 and 181 rows on 23 Nov (`docs/ontology/README.md`, "Resolver") and 156 rows on 4 Dec (status-v2, "Link evidence"). The model still states it as fact (conceptual-model, rule 2).
- **Hold:** human input is tiny. The ledger held 26 decisions on 23 Nov (`docs/ontology/README.md`, "Handing a class to a small model"; my sum). In week 50, 2 of 10 shown offers were decided (`docs/plans/activity-plan.md:3276`). Human seconds are still pending (status-v2, "Effort table").
- **Hold:** consolidator safety is unmeasured (blind-security, "Still unknown").
- **Hold:** a device-local inbox has precedent: external Items "are cached outside the synced vault and become a note only when the user acts" (conceptual-model, "Attention and Decision").
- **Verdict: keep** human precedence, no agent hard-delete and human-only erase. **Change** the pilot to a connection-bound local inbox plus explicit `propose`. **Open:** the consolidator, reader sets, `origin_trust` and `subjects`. **Cut** the date picker.

## Decision 7: Query

- **Concede:** the filter already has separate valid and recorded ranges (memo:110). Exposing `valid_at` and `known_at` settles it.
- **Concede:** replacing three old tools and gating the list by mode answers my tool count (fable-pro).
- **Hold:** dense retrieval is not free to reuse. The vector cache is keyed by query text and takes 200 candidates before any reader filter (`lib/retrieval/semantic_search_controller.dart:268-275`, `:299`; astra-con).
- **Hold:** neither PRO argued for MCP resources.
- **Verdict: change.** First release is `recall` (FTS, names first), `get`, `neighbours` and `why`. Dense retrieval waits for the ru/en/pt ablation. No resources, and no `consolidate` or `affected` until their stores exist.

## Decision 8: Views

- **Concede:** it is two new widgets, not six surfaces (fable-pro).
- **Concede:** a scoped graph is a fair candidate for path following (astra-pro, Ghoniem; not read by me).
- **Hold:** the attention instrument is wrong today. `tool/proposal_metrics.py:43-46` reports 50% from 1 of 2 decided out of 10 shown, and `tool/enrich_learning.py:55-66` counts undecided offers as ignored.
- **Hold:** a reject is keyed by surface and entity and extends by stem for people (`enrich.dart:615-624`). "A rejection stops the same proposal from returning" (memo:120) needs two scopes.
- **Hold:** the Phase H gate is layout only (memo:353).
- **Verdict: change.** First the Incoming row with quoted evidence, two reject scopes and five-state logging with seconds. **Open:** the cross-links view and atlas modes, after a task test on Structure. **Cut** the 50-node rule.

## Decision 9: Gates

- **Concede:** rerunning the 156 rows cannot be the gate. The sampler takes extracted mentions and first occurrences only, with no date cutoff (`packages/tylog_core/lib/src/eval_links.dart:42`, `:72`, `:149-155`).
- **Concede:** a public benchmark may stay as an optional bridge, and the set is sized by the smallest paired difference.
- **Hold:** fable-pro adds the thesis measures but reverses nothing (its summary, line 1). A measurement that cannot change the plan is a report.
- **Hold:** do not pre-register the guessed thresholds (memo:129): "do not fix a recall target before the first run" (blind-code-linking:126).
- **Verdict: change.** The thesis comparison runs first. Parity becomes a drift diagnostic, hand fixtures give correctness, and the engineering gates stay in CI.

## Review summary: decisions that would change

- **Converged in all four files:** replay wording, Decision-pinned outputs, write-queue recovery tests, blob ids, import first, the explicit/prose split, propose before consolidation, mode-gated tools, softer novelty wording, and 6/50/90% as logged numbers.
- **Still split:**
  - whether the comparison can cut anything;
  - local inbox or vault files;
  - a SCIP test before any Rust;
  - whether there is a consolidator at all.
- **Concede:** "ships alone" can mean merged and gated on a vault copy (fable-pro). But ledger rows come only from released features: "real vault has no proposed: rows yet (feature unreleased)" (`activity-plan.md:3276`).
- **Verdict on memo:296-319:**
  - adopt the lines for Decisions 2, 4 and 7;
  - drop the numbers in 5 and 8;
  - treat the Decision 6 bundle (memo:300-308) as preconditions of a feature that is not yet scheduled.

## The one change

Insert a Phase 0 ahead of Phase A: the thesis comparison, run as a gate with its cut rules committed to git before the run.

- **What it is:** a 2×2 of unified or per-source lookup with the ledger on or off. It uses a dated snapshot, a frozen entity inventory and later-labelled raw passages. It reports the count of rows where earlier feedback could apply before any effect.
- **Why this one:**
  - the research question is comparative (conceptual-model, "Research question");
  - no memo gate measures it (memo:122-131), and all four rebuttals agree;
  - nine phases are queued on it regardless (`activity-plan.md:3289-3297`);
  - the scarce input is human decisions, and every new proposal stream in Decisions 4 and 6 lands in the same queue.
- **Cost:** both arms already exist as flags (`eval_links.dart:113`, `:149`; the `origin` filter). It needs no new platform.
- **Cut rules (opinion):**
  - if unified does not beat per-source, the shared DB is engineering only;
  - if the ledger adds nothing at adequate power, drop "improves over time" and cut the consolidator;
  - if decisions per day fall below proposals per day, add no new proposal stream;
  - if too few rows can move, collect weeks of use on 0.38.0 before building.

Not checked: `graph.json` node counts (single-line file), `hybrid_search.dart` and `mount_fetcher.dart` this round (cited as agreed by all four files), the Ghoniem paper, and the current size of the real-vault ledger.

## Summary

1. Conceded: import-only code atlas, fields-not-key caching, `save_conversation` memory, the 156-row gate, and "non-zero ledger effect first".
2. Held: the app DB is not rebuildable, `private` episodes would sync, parity collapses same-named methods, and the HermiT gate cannot fail.
3. Verdicts: change 1, 2, 3, 4, 7, 8 and 9; keep the core of 5 and 6; cut the relations block, exports, communities, the date picker and the fixed numbers.
4. Open: memory-mode consolidation, a native multi-language extractor, phone delivery of code facts, and new atlas views.
5. Most important: Phase 0, the unified-or-silo and ledger-on-or-off comparison, with cut rules written first.
