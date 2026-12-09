# Agent arena verdict: Tylog-Agent-Memo (2026-12-09)

**Setup.** Four headless agents argued the memo over three rounds:
- `gpt-6.2-astra`, extra-high reasoning, one pro side and one con side;
- `claude-fable-5-2`, extra-high reasoning, one pro side and one con side.

**Coverage.** Round 1 (opening) and round 2 (rebuttal) are complete for all four agents. Round 3 (closing) exists for the two Fable agents only. Astra's closings were skipped to save Codex quota; the Fable closings answer both Astra rebuttals.

**Files.** `docs/research/arena/2026-12-09/{r1,r2,r3}/`. Memo: `docs/plans/2026-12-09-tylog-agent-memo/README.md`.

## The one change (all four agents)

Run **Phase 0** before Phase A: the thesis comparison, run as a gate.
- **Design:** a 2×2 of unified against per-source lookup, with the Decision ledger on and off.
- **Data:** a frozen, dated vault snapshot and a fixed entity list. Spans are labelled later and include the mentions the system missed.
- **Measures:** active review seconds, plus the number of rows that earlier feedback could change at all.
- **Cut rules:** written down and committed to git before the run.
- **Reporting:** a null result is publishable.

Why:
- The research question is comparative, and no memo gate measures it.
- The only result so far, the null of Dec 4, used a contaminated design: there was no date cutoff, and accepted mentions turn into inline links.
- Both arms already exist as flags: `eval_links.dart:113`, `:149` and the origin filter.

Proposed cut rules (Fable-con):
- if unified lookup does not beat per-source lookup, the shared DB counts as engineering only;
- if the ledger adds nothing, drop "improves over time" and cut the consolidator;
- if decisions per day fall below proposals per day, add no new proposal stream.

## Facts forced by the code (agreed by both sides)

- **Store:** the app DB cannot be rebuilt from the vault. Revisions, Outbox and ImportJobs are device-local (`tylog_database.dart:157-229`).
- **Mounts:** a mount keeps no pin history. A refresh copies over the snapshot, and the manifest keeps one sha (`mount_fetcher.dart:99-141`). So valid_from/valid_to cannot come from pins yet.
- **Sync:** `_system/` is on the sync allowlist (`sync_paths.dart:21-31`). A `private` episode directory would sync, so it is a label, not a boundary.
- **Ontology gate:** the HermiT check prints INCONSISTENT and still exits 0 (`ontology_hermit_check.py:17-18`), so the Phase E gate cannot fail.
- **Code graph:** graphify gives one `build` node for the six `build` methods in `work_surface.dart`. Its parity key (file, label, kind) collapses same-named methods.
- **Retrieval:** the vector cache is keyed by query text only (`semantic_search_controller.dart:268-275`), so reader filters need a reader-scoped cache.
- **Metrics:** `proposal_metrics.py` reports 50% from 1 decision among 10 shown. `enrich_learning.py` counts undecided offers as ignored.

## Verdict per decision

| Decision | Verdict | Change |
|---|---|---|
| 1 Store | change | First a derived read index in core; the write tables stay in drift until recovery tests pass (unpublished edit, pending annotation, interrupted import). Measure on the P30 `.profiletest` first. |
| 2 Reproducibility | change | Full rendered-request key plus model revision. A Decision pins the output hash it reviewed. Gate wording is "replay", not "same DB hash". A key mismatch marks the record stale; no backfill. |
| 3 Sources | change | Pin log, a local-draft source version, and an agent id bound to the connection. Start with one repo (code + md/typ), then PDF. Memory mode is open. |
| 4 Extractors | change | Count code mentions in the vault first, then import graphify as a baseline. Next, a Dart fixture with the six `build` methods, run with scip-dart against tree-sitter. Then Dart with qualified names. Cut TS/JS, call graphs and communities from the first pass. |
| 5 Ontology | keep | Keep the pack format and the PROV-O mapping, and fix the HermiT exit code. Cut the separate `relations` block, schema.org export, auto-enable and the number six until a named consumer needs them. |
| 6 Memory | keep core | Keep human over agent, append-only episodes, human-only erase and two clocks. The pilot is a local inbox plus explicit `propose`. Open: the consolidator, reader sets, origin_trust, subjects. |
| 7 Query | change | `valid_at` and `known_at` replace `as_of`. First release: `recall` (FTS), `get`, `neighbours`, `why`; the tool list is gated by mode, and these replace three old tools. Dense search waits for the ru/en/pt ablation. No MCP resources. |
| 8 Views | change | Two new widgets only: the Incoming row with quoted evidence, and the Source lens. Two reject scopes, and five-state logging with seconds. The atlas map and memory timeline are open until a task test on Structure. Cut the 50-node rule. |
| 9 Gates | change | Phase 0 comes first. Parity becomes a drift diagnostic, and hand fixtures decide correctness. Do not pre-register guessed thresholds. Public benchmarks are reported, not gated. |

## Still split

- Whether the comparison may cut features (con: yes; pro: it may only reorder them).
- Agent memory in a local inbox or in vault files.
- A SCIP test before any Rust extractor.
- Whether there is a nightly consolidator at all.

## Memo text fixes

- Phases A and G still say "same DB hash".
- "Each ships alone" should read "merges alone".
- Change the novelty line to "none documented in the sources read".
- The numbers 6 relations, 50 nodes and 90% become logged values, not rules.
- A Wilson-interval check: 30 items per stratum gives about 63-91% at 80% accuracy, not ±9 points. Size the set by the smallest paired difference worth finding.

Not checked: the round-3 positions of the two Astra agents, the node counts inside graph.json, and the Ghoniem paper.
