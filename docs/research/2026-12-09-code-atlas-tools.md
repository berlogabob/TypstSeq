# Code and repo knowledge tools: what TyLog's atlas should copy

Date: 2026-12-09. Feeds Phase D of `docs/plans/2026-12-09-tylog-agent-memo/README.md` (extractors) and R2 (query shape).

Method: official READMEs, docs and one paper, fetched on 2026-12-09. Every claim carries a source number from the list at the end, written as [n]. "Unknown" means the primary page did not say, not that the feature is absent. Star counts come from README pages as fetched and were not independently checked.

Local evidence: graphify 0.9.125 output for this repo is in `graphify-out/graph.json` (read only, [S1] and the local stats section below).

## 1. Tool by tool

### graphify (safishamsi/graphify)
- Extraction: tree-sitter for code, local, no LLM, about 40 languages; docs, PDFs, images and audio/video go through an LLM pass (audio via local faster-whisper). Optional extras: docx/xlsx, SQL, live PostgreSQL, Terraform. `# NOTE:` / `# WHY:` comments and ADR/RFC citations become nodes. [1]
- Model: typed edges (`calls`, `imports`, `inherits`, `mixes_in`, `references` and more) tagged EXTRACTED / INFERRED (plus a score); a path's confidence is its weakest hop. Communities by Leiden, or Louvain if the `leiden` extra is missing, and switching reshuffles ids. No embeddings. [1] Hyperedges are not in the README, but the output has them (see local stats). [S1]
- Reproducibility: AST part is deterministic; INFERRED edges from a model can differ between runs per the vendor's own blog [2]. Incremental: `update` re-extracts changed files with no LLM, `watch`, git hooks, `--cluster-only`, `merge-graphs`. [1] `graph.json` records `built_at_commit`, `schema_version`, `graphify_version`. [S1] A third-party review mentions an incremental graph-loss issue on v0.9.42 (#3580); contents not seen. [3]
- Query: CLI `query` (BFS, `--budget` default 2000 tokens, `--depth` default 2, max 6), `path`, `explain`, `affected`, `god-nodes`, `cycles`, `section`, plus `def`, `callers`, `callees`, `chain`, `importers`, `tests`, `outline`. Exit codes 0 answer, 3 ambiguous, 4 no match. MCP: `query_graph`, `affected`, `shortest_path`, `get_node`, `get_neighbors`, `get_community`, `god_nodes`, `get_section`, `graph_stats`, PR tools. Local stdio `graphify-mcp` and a hosted server. [1] `save-result` and `reflect` feed question outcomes back as a lessons doc. [S2]
- Output: `graph.html`, `GRAPH_REPORT.md`, `graph.json`, optional wiki and Mermaid. HTML shows everything up to 5,000 nodes, then an aggregated community view. [1]
- Scale: this repo gives 27.5k nodes, 40k edges, 19 MB JSON (local). Third-party large-repo timing: unknown. LOCOMO recall@10 0.497 and LongMemEval-S 76% are the README's own claims. [1]
- Complaints: no independent critical review found; the main caveat is "treat INFERRED as leads". [2][3] License: README lists Apache-2.0 and MIT. [1]

### GitNexus (abhigyanpatwari/GitNexus)
- Extraction: tree-sitter; providers for C, C++, C#, COBOL, Dart, Go, Java, JS, Kotlin, Objective-C, PHP, Python, Ruby, Rust, Swift, TS, Vue, Zig; R experimental. Code only; docs and PDFs unknown. [4]
- Model: symbols, calls, dependencies, execution flows. Node and edge type lists, clustering and confidence are not on the README page (pointed to ARCHITECTURE.md, not read). Embedded graph DB with vector support (LadybugDB, formerly KuzuDB). [4]
- Reproducibility: `analyze --watch`, `status` for freshness. Incremental mechanism and determinism: unknown. [4]
- Query: MCP `query`, `context`, `impact`, `trace`, `detect_changes` (git diff blast radius), `rename`; CLI `analyze`, `setup`, `query`, `impact`, `status`, `list`, `serve`, `mcp --http`. [4]
- Output: writes `AGENTS.md` / `CLAUDE.md` and agent skills; Sigma.js web explorer with AI chat; wiki generation. [4]
- Scale: no benchmark on the README. Local, no LLM for indexing; embeddings, chat and wiki are optional with your provider. [4]
- License: PolyForm Noncommercial 1.0.0, commercial licence via a vendor. That blocks reuse of its code in TyLog if TyLog is ever commercial. [4]

### GitDiagram (ahmedkhaleel2004/gitdiagram)
- Extraction: LLM-generated from a GitHub URL; pipeline detail is in docs/architecture.md (not read). Public repos, private with a token. Built with Mermaid. [5]
- Model: none persisted beyond Mermaid text and an explanation; components link to files. [5]
- Reproducibility: LLM output, so not deterministic; unknown otherwise.
- Query: remote MCP for public repos returns explanation, components, connections, Mermaid. No graph verbs. [5]
- Output: interactive diagram, PNG, Mermaid copy, `.md` per repo, narrated video (early access). [5]
- Scale and accuracy for large repos: not addressed. [5]
- Cloud at gitdiagram.com; local needs Bun, Cloudflare R2, Upstash Redis and an LLM key. MIT. [5]

### Understand Anything (Lum1104/Understand-Anything)
- Extraction: tree-sitter for structure ("same input, same output"), LLM agents for summaries, tags, layers, domains, tours. Source-language list unknown. [6]
- Model: file, function, class, dependency nodes; imports, exports, calls, inheritance edges; formal type list not published. Domain mode adds domains, flows, steps; knowledge mode adds entities and claims. [6]
- Reproducibility: structural part deterministic; LLM part not claimed to be. Fingerprint-based incremental re-analysis; `.ua/` can be committed (git-lfs for graphs of 10 MB or more). [6]
- Query: slash commands `/understand`, `-dashboard`, `-chat`, `-diff`, `-explain`, `-onboard`, `-domain`, `-knowledge`; no MCP verbs listed. [6]
- Output: interactive dashboard with layers, search, guided tours, persona-adaptive UI; read-only viewer with no LLM. First run can burn many tokens. [6]
- Local; MIT. [6]

### Archify (tt-a1i/archify)
- Extraction: an agent reads the repo and writes typed JSON; validators check it. Code Analysis lists JS/TS, Python, Java, Go, Rust, C, C++; whether it uses a parser or the LLM is not stated. [7]
- Model: a diagram IR (10 diagram types incl. architecture, sequence, ERD, class). Nodes can be pinned to git-verified files and line ranges at one public commit. [7]
- Reproducibility: pinned commit for evidence, but generation is agent-driven. Architecture Delta compares two snapshots. [7]
- Query: none; it is a render skill. [7]
- Output: one self-contained HTML per diagram, PNG/PDF/video, PR attachments. Not a general editor. [7]
- Local, offline output, Apache-2.0 (earlier MIT). [7]

### DeepWiki (Devin) and Google Code Wiki
- DeepWiki: generated wikis with diagrams and source links; steered by `.devin/wiki.json`; limits 30 pages per wiki (80 enterprise), 100 notes. MCP gives docs and Q&A only. Low effort is free, medium and high cost ACUs. Cloud. [8]
- Code Wiki: Gemini-based, public preview since 2025-11-13, regenerates docs on change, chat over the wiki; public repos only, local Gemini CLI extension announced. [9] The Register noted accuracy disclaimers and a case where an end-of-life repo was not flagged. [10]
- Neither publishes a graph schema, parsers, or a reproducibility story. DeepWiki's page does not describe its parser; unknown for both.

### Sourcegraph code graph and SCIP
- SCIP is a Protobuf protocol for symbol-level indexes; indexers for Java/Scala/Kotlin, TS/JS, Rust (rust-analyzer), C/C++, Ruby, Python, C#/VB, Dart, PHP. Apache-2.0. [11] Schema fields (documents, occurrences, symbols, relationships) were not on the README page; check `scip.proto`.
- Precise navigation: one SCIP upload per project per revision, CI or auto-indexing; Enterprise plans; falls back to search-based results when the index is for another commit. [12]
- Relevant for TyLog: SCIP gives compiler-grade symbol identity, which tree-sitter does not.

### CodeQL and Joern (code property graphs)
- CodeQL: per-language extractors build a relational database, compiled languages by watching the build; QL query language. [13] Queries are MIT; the CLI engine is licensed separately and closed-source analysis needs a commercial licence. [14] Not usable as an embedded engine.
- Joern: code property graph from fuzzy parsers, frontends for C/C++, Java, JS, Python, x86, JVM bytecode, Kotlin, PHP, Go, Ruby, Swift, C#; Scala query DSL; Apache-2.0. Incremental analysis and scale: unknown. [15][16]
- Both are security-grade (data flow, control flow); too heavy for a phone, useful only as a design reference for edge types.

### Aider repo-map
- tree-sitter tags (defs and refs) per file, a file graph ranked by a "graph ranking algorithm" (PageRank is the usual reading but the docs do not name it), and the top part that fits `--map-tokens` (default 1k) is sent. [17][18] Not a persisted graph, no MCP, no non-code. The key idea is ranking under a token budget.

### Serena (oraios/serena)
- LSP-based (default) or paid JetBrains plugin backend; 40+ languages; symbol retrieval, references, rename, symbolic edits; memory system; no graph persisted. [19]
- License: SolidLSP MIT, rest GPL-3.0-or-later. [19] The GPL rules out copying code.

### 2026 newcomers (found by search; only abstract or listing read)
- Codebase-Memory (arXiv 2603.27277, March 2026): tree-sitter graph in SQLite, 66 languages, 14 MCP tools, single C binary, MIT. Nodes: Project, Package, Folder, File, Module, Function, Method, Class, Interface, Enum, Type, Route. Edges include CALLS, HTTP_CALLS, IMPORTS, DEFINES, INHERITS, IMPLEMENTS, USES_TYPE, TESTS, FILE_CHANGES_WITH, MEMBER_OF. Linux kernel (2.1M nodes, 4.9M edges) in about 3 minutes; Django in about 6 s; incremental 1.2 s via XXH3 hashes. Answer quality 0.83 against 0.92 for a file-exploring agent at about 10x fewer tokens. Authors list limits: static only, no macros, one repo per language, first author graded. [20]
- code-review-graph (tirth8205): tree-sitter, SQLite, re-parses changed files, MCP blast-radius tools. Only a PyPI listing was seen; details unknown. [21]
- Code-Graph-RAG / graph-code (vitali87): tree-sitter into Memgraph, RAG CLI, MCP mode. Search listing only. [21]
- "CodeGraphContext": search returned nothing; I cannot identify this tool and say nothing about it.

## 2. Local graphify stats (this repo, graph.json)

| Fact | Value |
| --- | --- |
| Top-level keys | directed, multigraph, graph, nodes, links, hyperedges, built_at_commit |
| Nodes / links / hyperedges | 27,536 / 39,999 / 40 |
| Node file_type | code 22,142; document 4,163; concept 753; rationale 472; paper 6 |
| Node origin | ast 26,527; semantic 817; none 192 |
| Node fields | id, label, norm_label, file_type, source_file, source_location, community, community_name, node_kind (heading, page), type (external, module, package), plus private `_` flags |
| Communities | 2,055 distinct ids, named |
| Edge relations (top) | defines 16,150; imports 7,301; contains 6,291; references 4,207; calls 3,284; inherits 546; method 458; rationale_for 438; implements 360; imports_from 267; indirect_call 222; conceptually_related_to 145 |
| Edge confidence | EXTRACTED 39,372; INFERRED 626; AMBIGUOUS 1; each with confidence_score |
| Edge extras | context (call, variable_type, import, type_lookup, parameter_type), source_file, source_location, weight, also_seen[] |
| Hyperedge | id, label, nodes[], relation (participate_in, form), confidence, confidence_score, source_file |
| Code nodes by extension | .dart 17,669; .py 1,647; .rs 555; .sh 249; .kt 152; .yml 118; .yaml 85; .swift 71 |
| Extraction cost | AST edges all EXTRACTED; the 1,000 semantic edges come from LLM runs (cost.json logs input tokens, 0 output) |

Observation: 99.7% of edges are AST-derived and deterministic. Parity for the atlas is therefore mostly a parser-and-resolver problem, not an LLM problem.

## 3(a). Comparison table

| Tool | Extractor | Non-code | Persisted graph | Confidence / provenance | Incremental | Query surface | Local | License |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| graphify | tree-sitter + LLM | docs, PDF, images, audio | JSON, communities, hyperedges | EXTRACTED/INFERRED + score, commit stamp | yes | CLI + MCP, token budget | yes (hosted option) | Apache-2.0 / MIT |
| GitNexus | tree-sitter | unknown | graph DB (LadybugDB) | no scores seen | watch; unknown detail | MCP + CLI | yes | PolyForm NC |
| GitDiagram | LLM | no | Mermaid text | none | no | MCP (public repos) | cloud (self-host heavy) | MIT |
| Understand Anything | tree-sitter + LLM | docs, wiki | JSON in `.ua/` | not described | fingerprints | slash commands | yes | MIT |
| Archify | agent writes JSON | no | HTML diagrams | commit-pinned evidence | delta snapshots | none | yes | Apache-2.0 |
| DeepWiki | unknown (LLM) | docs in repo | wiki pages | none seen | regenerate | MCP Q&A | cloud | proprietary |
| Code Wiki | Gemini | unknown | wiki pages | none seen | regenerates on change | chat | cloud (local planned) | proprietary |
| Sourcegraph / SCIP | language indexers (compiler-grade) | no | SCIP index | symbol identity | per revision upload | code nav, search | self-host or cloud | SCIP Apache-2.0; product Enterprise |
| CodeQL | per-language extractor | no | relational DB | n/a | rebuild | QL | yes | queries MIT; engine restricted |
| Joern | fuzzy parsers | no | CPG | n/a | unknown | Scala DSL | yes | Apache-2.0 |
| Aider repo-map | tree-sitter tags | no | none (ephemeral) | n/a | per run | token-budgeted map | yes | not checked |
| Serena | LSP / JetBrains | no | none | n/a | live | MCP symbol tools | yes | MIT part + GPL-3 |
| Codebase-Memory | tree-sitter | no | SQLite | not described | XXH3, 1.2 s | 14 MCP tools | yes | MIT |

## 3(b). What TyLog should copy, avoid, and where it is different

Copy:
- graphify's three-level edge honesty (EXTRACTED / INFERRED / AMBIGUOUS plus a score) and its rule that a path is only as strong as its weakest hop. Store the score and also the extractor@version that produced it, which fits the Derivation key.
- graphify's token-budgeted BFS (budget and depth as arguments), exit codes for ambiguous and no-match, and `affected`. These map directly to R2 verbs.
- Codebase-Memory's content-hash incremental model (hash per file, delete and re-parse changed files, recompute communities) and its public numbers as a speed ratchet baseline: 2.1M nodes in about 3 minutes, 1.2 s incremental. [20]
- Aider's idea of ranking by reference graph to fit a small budget, for the phone and for MCP answers. [17]
- Archify's commit-pinned source evidence (file plus line range at one commit); TyLog already has the commit pin and blob sha1 per file.
- Understand Anything's split: deterministic structure, LLM only for summaries, and a read-only viewer that makes no LLM calls.
- graphify's `save-result` / `reflect` loop only if it can write into the Decision ledger instead of a side folder.

Avoid:
- LLM-drawn graphs as ground truth (GitDiagram, DeepWiki, Code Wiki): not reproducible, no provenance.
- Community ids that reshuffle when the algorithm changes (graphify Louvain vs Leiden [1]). Pin the algorithm and seed in the run record, and name communities from content, not number.
- Copying code from GitNexus (PolyForm NC), Serena (GPL-3) or CodeQL's engine. Read them for ideas only.
- A Cypher or Scala-style query language in the first release; fixed verbs first (matches the memo's Phase F).
- Putting derived code facts in synced notes. They stay in `_system/derived` and the per-device DB, as the memo says.
- Large static HTML graphs; graphify itself falls back to an aggregated view above 5,000 nodes. [1]

Where TyLog differs:
- Personal notes are first-class sources, so the highest-value edge is note-to-symbol or note-to-file (a mention resolved to a code node). No tool above has this; graphify links docs to code only by extraction. This edge needs a confidence and a human Decision that can supersede it.
- The Decision ledger and ontology packs give a place for human corrections that survive a rebuild. graphify's `--update` and `reflect` have no equivalent that outranks the extractor.
- Bitemporal facts and "as of a date" queries: none of these tools offer them for code. Code edges can take validFrom/validTo from the commit pin, which the existing Edges table already has.
- Mobile: the P30 replays `_system/derived` and never runs the extractor, so the schema must stay small and flat. SCIP-grade precision is not available there.
- One DB for people, agents and repos, so `why` chains cross all three.

## 3(c). Minimal schema, languages, and parity measurement

Nodes (one table, fields only):
| Field | Meaning |
| --- | --- |
| id | stable: `<repo>@<commit-or-blob>/<path>#<kind>:<qualified name>` |
| kind | repo, dir, file, module, class, interface, enum, function, method, field, heading, doc, external |
| label, norm_label | display and lowercase lookup |
| source_file, start_line, end_line | location (graphify has only a start line) |
| lang | tree-sitter grammar name or file type (code, document, data, image, media) |
| origin | ast, llm, note, agent |
| extractor, version, input_sha | provenance (from the memo's provenance columns) |
| community | assigned later by a pinned algorithm, not stored in the extractor output |

Edges:
| Field | Meaning |
| --- | --- |
| src, dst | node ids |
| relation | contains, defines, imports, calls, inherits, implements, references, exports, tests, rationale_for |
| confidence, score | EXTRACTED, INFERRED, AMBIGUOUS plus 0..1 |
| context | call, type, import, argument (same values as graphify) |
| source_file, start_line | evidence location |
| extractor, version, valid_from, valid_to | provenance and time |

Hyperedges: optional table (id, label, relation, member node ids, confidence), filled only by LLM or by a human; graphify has 40 here, all derived from docs. [S1] Skip in the first extractor release.

Languages, in order: Dart, Rust, Python, TypeScript/JavaScript (the memo's order), then Kotlin, Swift, Shell, YAML/TOML/JSON (data), Markdown/Typst/rst headings. This matches the local graph, where .dart, .py, .rs, .sh, .kt, .yml, .swift cover nearly all code nodes. [S1] Add Go, Java, C/C++, C# after the first parity gate. Reuse graphify's `.graphifyrc` idea for ambiguous extensions.

Parity measurement against graphify, on 3 pinned commits (one Dart, one Rust or Python, one mixed):
1. Run `graphify extract <path> --code-only` at the pinned commit; keep `graph.json` plus its `built_at_commit` as gold. Run the TyLog extractor at the same commit and the same ignore rules.
2. Normalize both: node key = (source_file, normalized label, kind); edge key = (src key, relation, dst key). Map graphify relations to the TyLog set, and drop `_` private fields and `rationale`/`concept`/`paper` nodes (LLM-derived).
3. Report precision and recall per language, per node kind, and per relation, for EXTRACTED edges only. Report INFERRED edges separately, never in the headline number.
4. Starting target (a guess, not measured): node recall at least 0.95 and `defines`/`imports`/`contains` edge recall at least 0.95; `calls` and `references` recall at least 0.80, because graphify resolves some calls with language-specific logic.
5. Always list the top 50 misses and top 50 extras so differences are read, not just counted; some will be TyLog being right.
6. Determinism gate: run the extractor twice and compare output hashes; any difference is a failure.
7. Speed ratchet: nodes per second and index time per 1k nodes on the Mac. Reference points: graphify on this repo is 27.5k nodes; Codebase-Memory reports Django (49k nodes) in about 6 s. [20] Phone numbers come from replaying derived output only.

Unknowns to close before design is frozen: GitNexus's real schema and incremental method (read ARCHITECTURE.md); the `scip.proto` field list; whether `graphify extract --code-only` gives byte-identical output across runs on the same commit (test locally); Understand Anything's language list.

## Sources

Local:
- S1: `/Users/berloga/Documents/GitHub/TypstSeq/graphify-out/graph.json`, `manifest.json`, `cost.json` (graphify 0.9.125, built at commit 4326ad36).
- S2: `graphify --help` output on this machine.

Web (fetched 2026-12-09):
1. https://github.com/safishamsi/graphify
2. https://graphify.com/blog/extracted-inferred-ambiguous-graphifys-edge-tags-explained.md
3. https://rywalker.com/research/graphify
4. https://github.com/abhigyanpatwari/GitNexus and https://raw.githubusercontent.com/abhigyanpatwari/GitNexus/main/README.md
5. https://github.com/ahmedkhaleel2004/gitdiagram
6. https://github.com/Lum1104/Understand-Anything and https://raw.githubusercontent.com/Lum1104/Understand-Anything/main/README.md
7. https://raw.githubusercontent.com/tt-a1i/archify/main/README.md (search listing: https://github.com/tt-a1i/archify)
8. https://docs.devin.ai/work-with-devin/deepwiki
9. https://developers.googleblog.com/introducing-code-wiki-accelerating-your-code-understanding/
10. https://www.theregister.com/2025/11/17/google_previews_code_wiki/
11. https://github.com/scip-code/scip
12. https://sourcegraph.com/docs/code-search/code-navigation/precise_code_navigation
13. https://codeql.github.com/docs/codeql-overview/about-codeql/
14. https://github.com/github/codeql
15. https://docs.joern.io/
16. https://github.com/joernio/joern
17. https://aider.chat/docs/repomap.html
18. https://aider.chat/2023/10/22/repomap.html
19. https://github.com/oraios/serena
20. https://arxiv.org/abs/2603.27277 and https://arxiv.org/html/2603.27277v1
21. Search results only: https://pypi.org/project/code-review-graph/2.3.3/ and the Code-Graph-RAG listing named in the same search (vitali87); repo page not opened.
