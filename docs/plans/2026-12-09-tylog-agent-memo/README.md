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

## Research results (2026-12-09): proposals awaiting the user's decision
Reports:
- `docs/research/2026-12-09-agent-memory-systems.md` (R1, R2)
- `docs/research/2026-12-09-code-atlas-tools.md`
- `docs/research/2026-12-09-second-brain-ux.md`
- `docs/research/2026-12-09-literature-and-vocabularies.md` (R3, R4)

Spot-checked against primary sources:
- Graphiti `valid_at`/`invalid_at`/`expired_at`/`episodes`, in `graphiti_core/edges.py`;
- OWL-Time is still a Candidate Recommendation Draft (2022-11-15);
- Hindsight `tags_match` any/all/exact (the repo now lives at github.com/hindsightai/hindsight).

All benchmark numbers in the field are vendor-reported. No neutral comparison exists.

### Where TyLog stands in the field
- **Agent memory** (Mem0, Hindsight, OpenViking, Letta, Zep/Graphiti, Cognee, LangMem, Supermemory, Honcho):
  - None documents a propose-then-accept flow or a rule that a human decision outranks an agent write.
  - Only Letta (MemFS) and OpenViking keep memory as readable files, and neither has a rebuild-determinism gate.
  - Graphiti is the only one that is bitemporal.
  - TyLog's Decision ledger + files + provenance to pinned inputs is therefore a real gap in the field, and a thesis claim.
- **Code atlas** (graphify, GitNexus, GitDiagram, Understand Anything, Archify, DeepWiki/Code Wiki, SCIP, CodeQL/Joern, Aider, Serena, Codebase-Memory):
  - No tool links personal notes to code symbols, answers "as of" queries, or lets human corrections survive re-extraction.
  - LLM-drawn diagrams (GitDiagram, DeepWiki) are not reproducible.
  - Licences: GitNexus is PolyForm NC, Serena is GPL-3, the CodeQL engine is restricted, and OpenViking and Honcho are AGPL. Copy ideas only.
- **Second-brain UX** (Obsidian, Tana, Capacities, Anytype, Heptabase, Notion, Mem, Reflect, Khoj; Reor archived 2026-03):
  - Almost all now ship MCP. Only Capacities (mcp:read/write) and Heptabase (read-only vs write) offer real scopes.
  - Only Notion shows an editable memory store.
  - No product shows inline provenance or calibrated confidence.

### Proposed resolutions
- **R1 scopes.** Four explicit fields, never inferred: `agent`, `session`, `visibility` (private / vault / pinned), `tags` with any/all/exact match.
  - No user or org field: the vault is the account.
  - An MCP connection binds one agent id. An agent reads `vault` plus its own `private`, and writes only its own episodes.
  - A fact inherits the narrowest visibility of its episodes. This one is our own design and has no precedent in the field.
  - `forget` writes a tombstone and supersedes the fact. True erase (secrets, legal) is a separate, logged, human-only command.
  - Secrets are redacted to placeholders on write, with detection on by default.
  - Open: encrypt `private` at rest?
- **R2 query API.** Fixed verbs, no query language.
  - Read verbs: `recall(query, filter, as_of, budget)`, `get`, `why`, `neighbours`, `history`, `affected`.
  - Write verbs: `episode`, `propose`, `consolidate`.
  - One shared filter {agent, session, tags + match, kinds, valid/recorded ranges}.
  - Tiered output within a token budget: L0 id + line, L1 fact + provenance ids, L2 source text.
  - Under ~10 verbs in the first release. Facts are also MCP resources (`tylog://fact/<id>`), but tools remain the guaranteed path.
  - Read-only SQL views on the CLI only, for gold-set building. No SPARQL or Cypher.
- **R3 literature.** About 50 sources in six groups, DOI and arXiv ids checked against Crossref/arXiv; some venues are flagged "not checked". Missing: no peer-reviewed study of a human-gated promotion step for agent memory. That gap is itself the thesis contribution.
- **R4 vocabularies** (revises decision 5).
  - Adopt now: PROV-O (ADR mapping + export), schema.org (optional `schema` name per kind and slot), Dublin Core (~8 terms), SKOS (aliases, tag hierarchy), a Wikidata id slot (no lookups).
  - Adopt later: Web Annotation (copy its exact/prefix/suffix selector into the Mention span now), DCAT 3 (Phase C manifests), CodeMeta (read `codemeta.json` when present).
  - Skip: SEON and CodeOntology (cite as precedent; CodeOntology is Java-only and has been idle since 2021), OWL-Time (still a draft; store ISO 8601), FOAF.
  - "Google open knowledge format" is most likely the Knowledge Graph Search API (schema.org JSON-LD, read-only, moving to Cloud Enterprise KG). Data Commons is second. Neither is a file format; schema.org JSON-LD export covers both. Ask the supervisor which was meant.
- **Extractor (Phase D).**
  - Node fields: id `<repo>@<commit>/<path>#<kind>:<qname>`, kind, label, file, start/end line, lang, origin, extractor/version/input_sha.
  - Edge fields: relation (contains, defines, imports, calls, inherits, implements, references, exports, tests), confidence EXTRACTED/INFERRED/AMBIGUOUS + score, context, evidence location, valid_from/valid_to taken from commits.
  - Communities are computed later, with the algorithm and seed pinned in the run record and names taken from content, not ids. Hyperedges come later.
  - Languages: Dart, Rust, Python, TS/JS, then Kotlin, Swift, Shell, data files, doc headings.
  - Parity: gold is `graphify extract --code-only` at the pinned commit. Precision and recall per language, kind and relation, on EXTRACTED edges only; top-50 misses and extras read by hand; determinism hash; speed ratchet against Codebase-Memory (Django 49k nodes in about 6 s).
  - Targets (unmeasured guesses): node recall at least 0.95, and calls/references recall at least 0.80.
  - Open: is graphify's own output byte-identical across runs? Test locally before using it as gold.
- **UX (Phase H and Incoming).**
  - Agent mode picker per agent: off / read-only / notes-assist / memory, shown as a status chip. Every agent write is reversible for 30 days.
  - Origin badge on every row and node. Hidden origins show a "n hidden" counter.
  - The repo atlas opens scoped to one repo or community, never the whole vault: edges labelled with relation and confidence, visible nodes capped behind "show more".
  - Memory timeline: an editable list of facts with an as-of picker, supersede and forget, and the Decision that promoted each fact.
  - Cross-links grouped by origin (human / extractor / agent), with extractor@version and score per row, one-tap accept or hide.
  - Incoming batched by source and run. Accept-all only for exact restatements. Provenance inline. A rejection stops the same proposal from returning.
  - Label scores as "extractor score", not probability, until calibration is measured.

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
