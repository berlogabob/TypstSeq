# Tylog-Agent-Memo


## Context
TyLog grows from a personal second brain into one reproducible knowledge system with three sources of knowledge:
- the person: notes, dailies, media;
- agents: an optional memory bank, the role Mem0, Hindsight and OpenViking play;
- downloaded repositories and file collections: a code and file atlas, the role graphify, GitNexus, GitDiagram, Understand Anything and Archify play.

All three sit under one ontology and one provenance model, so any derived fact can be rebuilt from its inputs and comes out the same. The work extends the thesis model in `docs/thesis/conceptual-model.md` (Source → Item → Mention → Link → Entity + Decision, ADR 0002 states) and the graph atlas (`docs/plans/2026-11-28-graph-atlas/`). It does not replace them.

## The primitive: Derivation
derive(source snapshot, extractor@version, config) → facts + provenance.
- The key is a full input hash: content, extractor version, model, prompt, and the context given (for example the entity candidates).
- Outputs are cached in synced `_system/derived/<extractor>@<version>/<key>.json`.
- Each pass writes a run record, `_system/runs/<run-id>.json`, with inputs, versions, output hash, counts and timings.
- The enrichment worker already does most of this (`tool/enrich_worker.py:566-596`, keyed by content_sha + PROMPT_VERSION). Two gaps: the model and the entity candidates are not in its key.

## Decisions taken (2026-12-09, step by step)
1. **Store.** One shared core DB.
   - The drift schema (`lib/database/tylog_database.dart`, schema 9: Nodes, Edges with validFrom/validTo, Sources, SourceVersions, Chunks with embeddingModel, Annotations, FTS5 `node_search_fts`) moves into `packages/tylog_core` on plain sqlite3.
   - The app, CLI, MCP and the indexer LaunchAgent share it.
   - It lives per device and is rebuilt from the synced vault plus `_system/derived`.
2. **Reproducibility.** Synced `_system/derived/` with the full-input-hash key. Enrichment migrates into this layout.
3. **Sources.**
   - Mount pin, refresh and manifests move from `lib/github/mount_fetcher.dart` to `packages/tylog_core`. Already in place: commit pin, git blob sha1 per file, safe unzip, 20/500 MB caps, push outbox.
   - Every common file type in a mount is derived: code, md/typ/txt/rst/html, PDF, images and media, json/yaml/toml/csv. Today only `.typ` under `ext/` is indexed.
   - Agents work in two opt-in modes:
     - **notes-assist** is today's MCP, improved;
     - **memory mode**: the agent is a Source, writes append-only episodes to `_system/agents/<agent>/<date>.jsonl`, and facts are promoted through Decisions.
4. **Extractors.**
   - A native tree-sitter extractor goes into the Rust crate `packages/typst_flutter/rust`.
   - graphify's graph.json is the reference schema and the parity gold set: nodes with community and source_file/location, links with relation and confidence + score, hyperedges, `built_at_commit`.
   - Heavy runs (LLM, OCR, ASR, big AST) happen on the Studio, and the Mac only coordinates. Phones replay `_system/derived`.
5. **Ontology.**
   - Keep the current pack format (the thesis basis). Add an optional `relations` block (domain, range, inverse, transitive, cardinality) only where needed.
   - Ship `code` and `memory` packs, auto-enabled by use.
   - Align with schema.org, PROV-O and a code ontology (SEON / CodeOntology / CodeMeta). Candidates: SKOS, Dublin Core, OWL-Time, W3C Web Annotation, DCAT, Wikidata IDs. "Google open knowledge format" is to be clarified (Knowledge Graph JSON-LD or Data Commons).
6. **Memory lifecycle.**
   - Consolidation is a scheduled derivation, nightly on the Studio plus an on-demand MCP `consolidate`. Its outputs are proposed in Incoming; exact restatements are applied as auto.
   - Facts are bitemporal: valid_from/valid_to + recorded_at. Supersede, never delete. A human Decision outranks an agent's. Recall can be asked as of a date.
   - Seeds already exist: `save_conversation` (an episode), `upsert_record` (with owner), `propose_mention` (feeds Incoming).
7. **Query transport.** Local stdio MCP first.
8. **Views.** All of these are wanted:
   - new origins `code`, `file`, `agent` plus a Source lens and filter (hidden by default);
   - a repo atlas map;
   - a memory timeline;
   - a cross-links view.
9. **Gates.** All of these are wanted:
   - rebuild determinism (same DB hash twice, on the Mac and on the phone);
   - extractor parity vs graphify on pinned commits;
   - memory benchmarks (own recall@k plus LongMemEval/LoCoMo);
   - scale and speed (index time per 1k nodes, DB size, recall latency on the Mac and the P30 `.profiletest`) with a ratchet.

## Open: research before design (Phase R)
- **R1. Memory scopes and privacy.** Mem0 (user/agent/run ids), Letta/MemGPT, Zep/Graphiti, OpenViking (viking:// scopes, ACLs, privacy refs), Hindsight. Also ACL models for personal data.
- **R2. Query API shape.** Fixed verbs (recall, query, path, explain, neighbours, affected, why, as_of) vs verbs + a structured language (SPARQL over TTL, SQL views, Cypher-like). Look at graphify, GitNexus MCP tools, Zep, Mem0 and OpenViking search, the MCP spec (tools vs resources), and token-budgeted answers.
- **R3. Literature for the thesis**, on every new feature: provenance (PROV-O), agent memory systems, code knowledge graphs (CodeOntology, SEON, code property graphs, GitNexus, graphify), ontology alignment, bitemporal KGs, and the memory benchmarks. Goes into literature section 9.
- **R4. Vocabulary alignment.** Pick the final list from the candidates in decision 5.

Each research task produces a file in `docs/research/` (research skill) and closes with a decision added back into this memo.

## Phases (each ships alone and passes its gate)
- **R. Research** R1–R4 above.
- **A. Contract.**
  - ADR "Derivation, runs and sources": PROV-O mapping, key format, run record.
  - Provenance columns (source, derivation, extractor, version, input_sha, status) in the schema; `kVaultIndexVersion` bump.
  - Enrichment re-keyed.
  - Gate: rebuilding a copy of the real vault twice gives the same DB hash.
- **B. Core DB move.**
  - The drift schema moves to `tylog_core` (sqlite3), and the app, CLI and MCP switch to it.
  - The FTS5 + vector hybrid (`lib/retrieval/hybrid_search.dart` `fuseSearchHits`, `semantic_search_controller`) moves with it.
  - Gate: the app's search results are unchanged on fixtures, and the MCP `search` becomes hybrid.
- **C. Sources in core.**
  - Mounts in `tylog_core`, a manifest per source, and Sources/SourceVersions fed by mounts.
  - The `agent` source kind with episode files.
  - Gate: re-pinning an unchanged repo is a no-op, and a changed file re-derives only that file.
- **D. Extractors.**
  - The Rust tree-sitter extractor: languages in the order of the vault's mounted repos (Dart, Rust, Python, TS first).
  - Document, PDF, media and data extractors are registered with versions.
  - Gate: parity with graphify on 3 pinned commits (precision and recall reported), and the run is reproducible.
- **E. Ontology packs.** Optional `relations` block, `code` + `memory` packs, auto-enable, TTL with the chosen alignments. Gate: HermiT check passes (`tool/ontology_hermit_check.py`), and existing packs load unchanged.
- **F. Query service.** Shaped by R2. One service is exposed through the CLI subcommands and stdio MCP tools. Gate: an MCP test answers a cross-source question with `why` chains back to pinned inputs.
- **G. Memory mode.** Episodes, nightly consolidation, bitemporal facts, supersede and forget, scopes per R1. Gate: recall@k on our gold set, a LongMemEval/LoCoMo run, and the same episodes give the same facts on rerun.
- **H. Atlas views.** New origins + Source lens, repo atlas map, memory timeline, cross-links view. Gate: a macOS verify-skill run, no layout shift, a single scroll.
- **I. Eval ratchet.** All four gate families are wired into run records and CI (fixture vault + fixture repo).

## Checks carried from earlier problems
- Any index content change bumps `kVaultIndexVersion`.
- Writer tests compile the Typst output; parsing alone is not enough.
- The index does not sync: DBs are per device and rebuilt from synced inputs.
- Do not overload the Mac: heavy work runs on the Studio. There is one Flutter tree and a free-disk guard.
- Derived and external pages are read-only, and enrichment skips them (the OLT rule).
- Measure on the P30 `.profiletest` profile build only, never on the prod package.
- Never write inside `projects/thesis`, the Hermes folder.
- Releases: one release at the end, after all phases.

## Delegation
Work goes in small traceable pairs: one implementation step plus its gate test.
- codex luna/terra: Dart and Rust implementation.
- A Sonnet agent driving Ornith 35b on the Studio: Python extractors and consolidation prompts.
- Haiku: run-log checks.
- Research R1–R4: background research agents.
- Flutter gates run locally.

## Critical files
- `docs/thesis/conceptual-model.md`, `docs/adr/` (new ADR)
- `lib/database/tylog_database.dart` → `packages/tylog_core` (store)
- `lib/retrieval/hybrid_search.dart`, `lib/retrieval/semantic_search_controller.dart` (search)
- `packages/tylog_core/lib/src/mounts.dart`, `lib/github/mount_fetcher.dart` (sources)
- `packages/typst_flutter/rust/src/api/` (new tree-sitter extractor next to `embedding.rs`)
- `packages/tylog_core/lib/src/ontology.dart`, `docs/ontology/*.json` (packs)
- `packages/tylog_core/bin/mcp.dart`, `packages/tylog_core/bin/tylog.dart` (query surface)
- `tool/enrich_worker.py` (re-keyed stochastic extractor)

## Verification (end to end)
Steps:
1. Mount this repo and a papers folder.
2. Write agent episodes over MCP in memory mode and run consolidation.
3. From one stdio MCP session, ask: "which notes discuss the code that handles sync conflicts, and what did I decide about it, as of last month".

Pass when:
- the answer matches gold;
- every `why` chain resolves to pinned inputs;
- a full rebuild on the Mac and the P30 gives the same DB hash;
- the speed numbers stay within the ratchet.
