# Agent memory systems: research for TyLog memory mode (R1, R2)

Date: 2026-12-09. Scope: Mem0, Hindsight, OpenViking, Letta, Zep + Graphiti, Cognee, LangMem, and newcomers (Supermemory, Honcho). Primary sources only (docs, READMEs, code, arXiv). Source numbers like [S3] point to the list at the end. "Unknown" means I did not find it in a primary source; it is not a claim that the feature is absent.

Method note: pages were read through a summarising fetch tool, not line by line. Treat exact figures as "as reported on that page" and re-check before quoting in the thesis.

## 1. Per-system findings

### Mem0
- **Data model.** Memories scoped by `user_id`, `agent_id`, `app_id`, `run_id` [S5]. April 2026 algorithm: single-pass ADD-only extraction, one LLM call, no UPDATE/DELETE; entities are extracted, embedded and linked across memories [S1]. Full schema: unknown (README does not give it).
- **Temporal / conflict.** Retrieval has "time-aware ranking" [S1]; no valid_from/valid_to fields documented. Because writes are additive, contradiction handling is left to retrieval and to explicit `update`/`delete` calls [S4]. A third-party post reports the older resolver could silently DELETE a fact [S19]; this is a user report, not vendor documentation.
- **Write path.** Automatic extraction from messages (1 LLM call per add, default gpt-5-mini) or direct import with `infer=False` [S1][S5]. No nightly consolidation documented.
- **Read path.** `search(query, filters, top_k)`; semantic + BM25 + entity matching fused [S1]. Filters are AND/OR trees on ids and metadata [S5]. Time travel and token budgets: unknown. MCP: not in the README [S1]; a separate integration may exist (unknown).
- **Scopes / privacy.** Four ids. On the default path facts from user messages get `user_id` and facts from assistant messages get `agent_id`, so a record never has both; AND of the two returns nothing, you must use OR [S5]. Delete by id, batch (up to 1000), or by filter; no-filter delete now errors; `"*"` opts into bulk delete [S6]. Immutable memories exist; fix is delete and re-add [S6]. Delete audit trail: not documented [S6]. Org/ACL sharing: unknown.
- **Storage.** Self-host server (docker compose, auth on by default) and managed platform; library for Python and JS [S1].
- **Benchmarks.** Vendor README (managed platform; says OSS differs): LoCoMo 92.5, LongMemEval 94.4, BEAM 1M 64.1, BEAM 10M 48.6, about 7K tokens per query [S1]. Paper (Mem0 authors): 26% relative gain over OpenAI memory on LoCoMo LLM-judge, p95 latency 91% below full context, over 90% token savings [S2]. Third-party DolphinBench run reported by OpenViking (competitor): Mem0 OSS 424/600 [S3].
- **UX.** Dashboard on the platform (S5 mentions it). Review/approval flow: unknown. Complaints: duplicates persist by design in the ADD-only path, quality depends on filters and rerank [S18]; silent-delete report [S19].
- **License.** Apache 2.0 [S1]. Mature, large user base (stars not checked).

### Hindsight (Vectorize)
- **Data model.** Four memory kinds: world facts, experiences, observations (consolidated, evidence-backed beliefs with proof counts), mental models [S7]. Entities, relationships, time series, sparse + dense vectors in Postgres/pgvector [S7]. Paper describes four networks: world facts, agent experiences, entity summaries, evolving beliefs [S8].
- **Temporal / conflict.** Retain takes a `timestamp`; recall has a temporal strategy [S7]. Observations are deduplicated and refined as evidence arrives [S7]. Formal bitemporal valid/transaction fields: unknown.
- **Write path.** `retain`: an LLM extracts facts, entities, relations, time [S7]. `reflect`: deeper reasoning over memory, can create mental models [S7][S9]. Consolidation into observations is automatic (mechanism details: unknown).
- **Read path.** `recall` runs semantic, BM25, graph and temporal strategies, RRF merge, cross-encoder rerank, trim to token limit [S7]. MCP tools: retain, sync_retain, recall, reflect, list_memories, get_memory, clear_memories, mental-model CRUD, directives, documents, operations, tags, bank, pages, knowledge banks [S9]. All are tools; no MCP resources mentioned [S9]. `as_of` time travel: unknown.
- **Scopes.** Bank = strictly isolated store for a user, agent or project [S7]. Inside a bank, `tags` on retain and `tags_match` modes (any, all, any_strict, all_strict, exact) plus boolean `tag_groups` on recall; directives and mental models are tag-scoped [S9]. Single-bank MCP URL `/mcp/{bank_id}/` makes the bank implicit; multi-bank adds `list_banks` etc. [S9]. Delete: `delete_document`, `clear_memories`, `delete_bank` [S9].
- **Storage.** Self-host: Docker, Compose with Postgres, pip, Helm, or embedded Python; 25+ LLM providers incl. local [S7]. Not file-based.
- **Benchmarks.** Paper (Hindsight authors): LongMemEval 91.4% with a larger backbone, 83.6% with an open 20B model (full-context baseline 39%); LoCoMo up to 89.61% vs 75.78% for the strongest prior open system [S8]. README says Virginia Tech and The Washington Post reproduced results [S7]; I did not find the reproduction itself.
- **UX.** Self-hosted UI on port 9999 [S7]; MCP exposes list/get memory, mental model update/refresh, and pages CRUD, so a human or agent can read and edit [S9]. Approval flow: unknown.
- **License.** MIT; separate model licences [S7]. Active, paper plus company backing.

### OpenViking (Volcengine)
- **Data model.** A virtual filesystem under `viking://` (resources, user memories, skills); every entry has L0 abstract, L1 overview, L2 full content; directories carry `.abstract.md` and `.overview.md` [S10]. Session commit archives the conversation and extracts memories as Markdown files "users can inspect, edit, and merge" [S10]. Pipeline: SessionCompressorV3, ExtractLoop, MemoryUpdater, SemanticQueue [S12]. Dedup/merge rules and LLM calls per commit: unknown [S12]. Temporal validity fields: unknown.
- **Write path.** Automatic on `commit_session`; explicit `remember`, `write` (replace/append/create), `edit` (string replace) [S11].
- **Read path.** `find` (direct vector retrieval under a URI, with `min_score`, `level`, `tags`, `events_time_decay_protection`) and `search` (session-aware planning; `mode` list or context with `max_tokens`), plus `read`, `list`, `tree`, `grep`, `glob`, `session_history`, `rule_search` [S11]. Everything is tools; "resources" is only a URI namespace, not the MCP primitive [S11]. Time travel: unknown.
- **Scopes / ACL.** Account (tenant) > user > peer. Memories and sessions isolated by user; normal user sees only own space [S13]. No agent-level memory scope in the docs; agent identity lives in peer/session metadata [S13]. Roles ROOT, ADMIN, USER [S13]. ACLs only on `viking://resources/...`: principals `user:id`, `group:id`, `user:*`; levels read < write < manage; `inherit` or `restricted` mode; off by default [S14]. Private user resources and memories cannot take ACLs [S14].
- **Privacy refs.** Secrets are replaced by placeholders `{{ov_privacy:...}}` in skills and sessions; values live under `viking://user/{id}/privacy/...` with `history/version_N.json`; auto-detection mode defaults to off; passwords are not auto-detected [S15]. `forget(uri, recursive)` deletes [S11].
- **Storage.** Self-host server (AGPLv3), uv or Docker; no activation key; commercial Self-Managed edition adds distributed deployment [S10].
- **Benchmarks.** Vendor's own DolphinBench table, 600 office-memory tasks, Hermes Agent with one model: OpenViking 475 (79.2%), Mem0 OSS 424, Hindsight 417, Honcho 411, built-in 394, Supermemory 355; its full run is not yet merged into the official leaderboard [S10]. Self-reported by a competitor of the others.
- **UX.** Files are Markdown and addressable; `read`, `edit`, `tree` give a browse-and-edit surface [S10][S11]. Approval flow: unknown.
- **License.** AGPLv3 server; SDK/CLI Apache 2.0; README restricts wholesale rewrite and re-release without written authorization [S10]. This clause matters for copying code; ideas are fine.

### Letta (MemGPT)
- **Data model.** Core memory blocks (label, description, value, char `limit`, `read_only`) pinned in the context window; blocks can be shared across agents; all messages persisted and retrievable [S16]. Newer MemFS ("context repositories"): memory is a git repo of Markdown files with YAML frontmatter, a root `MEMORY.md` index, files at root loaded each turn; every edit committed; reflection ("dreaming", "memory doctor") subagents use git worktrees [S17][S20]. Archival memory details and temporal fields: unknown (page not read).
- **Write path.** The agent edits its own memory with tools; developers can edit via API; setting a block value replaces all content, so concurrent writes can clobber [S16]. Background subagents reorganise memory in MemFS [S17].
- **Read path.** Blocks are always in context; search tools for recall/archival (names unverified). Letta Code 0.15+ has MemFS on by default for new agents [S20].
- **Scopes.** Per agent; sharing is attach-the-same-block [S16]. Shared repositories are a cloud feature; self-hosted can use its own git remote [S20]. Per-user ACLs: unknown.
- **Storage.** `letta server` self-hosts [S21]. MemFS local-only agents commit to a repo on the machine; user must back it up [S17].
- **Benchmarks.** None found on the pages read (unknown).
- **UX.** Closest to TyLog: human-readable Markdown, git history, edits by a human are plain file edits (the doc does not spell out human editing [S17]). Approval flow: unknown.
- **License.** Apache 2.0 [S22]. Third-party review calls git-backed memory early with added infrastructure complexity [S20].

### Zep + Graphiti
- **Data model.** Episodes (raw ground truth, text or JSON), entity nodes with evolving summaries, edges as facts with validity windows; custom types via Pydantic; groups of nodes into communities [S23][S24]. Edge fields: `valid_at` (fact became true), `invalid_at` (fact stopped being true), `created_at`, `expired_at` (when the system marked it superseded, transaction time), `episodes` (provenance list), `group_id` [S25]. This is the only system found with explicit bitemporal fields plus episode provenance on each fact.
- **Conflict / supersede.** On add: candidates are searched in the same `group_id`; one LLM call returns duplicates and contradictions; contradicted older edges get `invalid_at` = new edge's `valid_at` and `expired_at` = now. Nothing is deleted. A later-starting candidate can instead end the new edge [S26]. Extra small-model calls for timestamps and attributes; exact matches skip the LLM [S26].
- **Read path.** Hybrid (embeddings, BM25, graph traversal) with reranking by graph distance [S23]. MCP tools: `add_memory`, `add_triplet`, `search_nodes`, `search_memory_facts` (filters `valid_at_after/before`, `invalid_at_after/before`, `center_node_uuid`), `get_episodes`, `get_episode_entities`, `delete_entity_edge`, `delete_episode`, `clear_graph`, `summarize_saga`, `build_communities` [S27]. All tools; no resources. Zep Cloud: `thread.get_context` returns a context block; `graph.search_edges/nodes/episodes` [S28]. Token budget parameter: unknown.
- **Scopes.** `group_id` partitions the graph and is required on every MCP call; the reference server has no authentication or authorization by design and is "not production" [S27]. Zep Cloud: users, threads, user graphs and shared graphs [S28]. Access control model beyond that: unknown.
- **Delete.** Hard delete exists (`delete_episode` cascades to entities and facts it alone created) [S27], so "never delete" is a policy the caller must keep.
- **Storage.** Graphiti: Neo4j, FalkorDB (incl. embedded Lite), Neptune; another embedded backend is listed; Kuzu is deprecated [S23][S29]. Graph DB needed; not file-based.
- **Benchmarks.** Zep paper (Zep authors): DMR 94.8% vs MemGPT 93.4%; LongMemEval up to 18.5% accuracy gain and 90% lower latency vs baseline [S30]. Other vendors dispute cross-vendor comparisons; I did not check the dispute.
- **UX.** Cloud has a dashboard (not verified here). Graphiti has none. Approval: unknown.
- **License / maturity.** Graphiti Apache 2.0 [S31]. Zep Community Edition is no longer maintained; open-source effort is Graphiti only [S29].

### Cognee
- **Data model.** Verbs `remember`, `recall`, `improve`, `forget`. Text becomes entities, relationships and chunks; code becomes a graph of symbols and dependencies; retrieval by graph, vector or code context [S32]. Session memory versus permanent memory; `improve` promotes accepted session knowledge into the graph [S32]. Temporal fields: unknown.
- **Write path.** `remember` (ingest + cognify pipeline); runs with local GLiNER extraction and local embeddings without an API key, LLM stages skipped if none configured [S32].
- **Read path.** `recall` with automatic routing or a chosen strategy [S32]. Token budget and as-of: unknown.
- **Scopes.** Named datasets; backend access control on by default (multi-tenant, authenticated user); `ENABLE_BACKEND_ACCESS_CONTROL=false` for single user [S32]. Permission details live in a separate guide I did not read.
- **Storage.** Local defaults, Docker volume, MCP server on port 8001, optional Postgres-only demo [S32].
- **Benchmarks.** BEAM: 0.79 at 100K tokens, 0.67 at 10M; README warns runs are not comparable to others [S32]. No LongMemEval/LoCoMo on the page.
- **UX / licence.** UX: unknown. Apache 2.0 [S33].

### LangMem (LangChain)
- **Data model.** Semantic (facts, as collection or profile), episodic, procedural (prompt rules) [S34]. Namespaced items in a LangGraph store, e.g. organization > user > application with runtime templates like `{user_id}` [S34]. No temporal model documented.
- **Write path.** Hot path (agent saves during conversation, adds latency) or background (reflect after idle). `create_memory_manager` gives an LLM the conversation and current state and returns expanded or consolidated state [S34]. `create_prompt_optimizer` rewrites prompt rules [S34].
- **Read path / tools.** `create_manage_memory_tool`, search tool; designed for LangGraph [S34].
- **Scopes.** Namespace path only; no ACL [S34].
- **Benchmarks.** None in README (unknown) [S35]. **UX:** library only, no UI found. **Licence:** MIT [S36]. Maintenance status: unknown.

### Newcomers
- **Supermemory.** Documents plus extracted memories plus a maintained static/dynamic user profile; namespaces per user; verbs add, profile, search, list, forget; MCP tools `memory`, `recall`, `context`; local server and `~/.supermemory` [S37]. Reports 95% Recall@15 on LongMemEval at about 720 added tokens (own report) [S37]. A separate vendor page claims 94.0% vs Honcho 90.4% from Honcho's own result files, not a shared setup [S38]. Licence not stated on the README page [S37].
- **Honcho (Plastic Labs).** Workspace > peer > session; a background "deriver" writes conclusions, representations, peer cards and session summaries; queries: chat (natural language), context (token-limited bundle), representation, search; MCP via integrations [S39]. AGPL-3.0; PRs limited to maintainers; no numbers on the README [S39].
- **MemOS.** Only seen in a survey; no primary source read. Unknown.

## 2. Comparison table

| System | Temporal model | Supersede rule | Scopes | Delete / forget | Human-readable store | Human review UI | Self-host | Licence |
|---|---|---|---|---|---|---|---|---|
| Mem0 | time-aware ranking only [S1] | ADD-only; explicit update/delete [S1][S4] | user, agent, app, run [S5] | by id, batch, filter [S6] | no (vector DB) | platform dashboard [S5] | yes, compose [S1] | Apache 2.0 |
| Hindsight | timestamp + temporal recall [S7] | observations refined with evidence [S7] | bank + tags [S9] | documents, clear, bank [S9] | no (Postgres) | UI :9999, MCP edit tools [S7][S9] | yes, many modes [S7] | MIT |
| OpenViking | not documented | MemoryUpdater, rules unknown [S12] | account > user > peer; ACL on shared resources only [S13][S14] | `forget(uri)` [S11] | Markdown files [S10] | file edit via API [S11] | yes, AGPL [S10] | AGPLv3 / Apache |
| Letta | not documented | agent rewrites blocks; git history [S16][S17] | per agent; shared blocks [S16] | edit or git revert (implied) | Markdown + git [S17] | file edit; no approval doc | yes [S21] | Apache 2.0 |
| Zep/Graphiti | bitemporal edges [S25] | invalidate, never delete [S26] | `group_id`; no auth on reference MCP [S27] | hard delete tools [S27] | no (graph DB) | none in Graphiti | yes; CE retired [S29] | Apache 2.0 |
| Cognee | unknown | unknown | datasets + access control [S32] | `forget` [S32] | no | unknown | yes, local default [S32] | Apache 2.0 |
| LangMem | none | LLM manager consolidates [S34] | namespace path [S34] | store ops | store-dependent | none | library | MIT |
| Supermemory | unknown | unknown | namespace/project [S37] | `forget` [S37] | no | unknown | yes, local server [S37] | unknown |
| Honcho | unknown | background derivation [S39] | workspace, peer, session, scope [S39] | unknown | no | unknown | yes [S39] | AGPL-3.0 |

Benchmark headline numbers (all vendor- or author-reported unless marked): Mem0 LoCoMo 92.5 and LongMemEval 94.4 [S1]; Hindsight LongMemEval 91.4 and LoCoMo 89.61 [S8]; Zep DMR 94.8 [S30]; Supermemory LongMemEval Recall@15 95% [S37]; Cognee BEAM 0.79 at 100K [S32]; OpenViking DolphinBench 79.2% [S10]. These use different judges, models and metrics (accuracy vs Recall@k), so they are not comparable with each other. I found no neutral third-party table.

## 3. What TyLog should copy, avoid, and where it differs

**Copy**
- Graphiti's four timestamps and per-fact `episodes` list [S25]: map to valid_from, valid_to, recorded_at, superseded_at and a `source_episodes` array. Its supersede procedure (search same-scope candidates, one judge call, close the old edge's validity, never remove) [S26] is what the README already specifies.
- Graphiti's rule that exact restatements skip the LLM [S26]; matches TyLog's "exact restatements applied as auto".
- Letta MemFS: memory as Markdown files in git, an index file, reflection run in a separate worktree so the main agent is not blocked [S17]. TyLog already has files and a synced vault.
- Hindsight's tags with explicit match modes (any, all, exact) and its single-bank MCP URL so the scope is implicit and an agent cannot pick the wrong one [S9].
- OpenViking's L0/L1/L2 tiers for token budgets [S10], and its `find` vs `search` split (cheap direct lookup vs session-aware planning) [S11].
- Mem0's safety rules on delete: empty filter is an error, bulk needs explicit `"*"` [S6].
- OpenViking's secret placeholders so credentials never enter episodes [S15]; auto-detect should default on in TyLog, since off-by-default is a known gap [S15].

**Avoid**
- Mem0's speaker-based id assignment that makes `user_id AND agent_id` match nothing [S5]. Scope must be explicit fields, not inferred.
- ADD-only with no consolidation [S1]: duplicates and contradictions persist [S18].
- Hard delete tools next to a "never delete" policy [S27]; expose `retract` (a supersede with no replacement) instead.
- No-auth reference servers [S27]: stdio MCP first is fine, but write paths still need an identity.
- Whole-block overwrite semantics [S16]; use append-only episodes and field-level edits.
- Copying OpenViking or Honcho code (AGPL) [S10][S39]. Copy ideas only.
- Quoting vendor benchmark numbers as ranking evidence; run our own gold set plus LongMemEval/LoCoMo (Phase G gate).

**Where TyLog is different**
- Human-readable files as the source of truth and the DB as a rebuildable index. Only Letta MemFS and OpenViking store memory as files [S10][S17]; neither pairs it with a rebuild-determinism gate.
- A Decision ledger: a human Decision outranks an agent. None of the systems I read documents a precedence rule between a human edit and an agent write; Letta lets either edit and relies on git [S17], Mem0 relies on explicit update [S4]. I found no approval queue in any primary source.
- Ontology packs constrain entity and relation types. Graphiti has Pydantic custom types [S23] and Cognee/Mem0 learn types; TyLog types are reviewable JSON.
- Provenance to pinned inputs: Graphiti's `episodes` list is the nearest [S25]; TyLog adds extractor version and input hash, so a fact can be re-derived.
- Local-first, per-device DB with no server: every system except LangMem needs a server or a graph/vector DB; Supermemory and Cognee run locally but still as services [S32][S37].

## 4. Recommendations

### R1. Scopes
Use four explicit, orthogonal fields on every episode and fact, never inferred:

| Field | Meaning | Source of idea |
|---|---|---|
| `agent` | writing agent id; also the directory `_system/agents/<agent>/` | Mem0 agent_id [S5] |
| `session` | one run or conversation | Mem0 run_id [S5], Honcho session [S39] |
| `visibility` | `private` (agent only), `vault` (default, all agents and the human), `pinned` (human Decision) | OpenViking shared vs user [S13] |
| `tags` | free scopes such as `project:tylog`, with match modes any/all/exact | Hindsight [S9] |

Rules:
1. No `user` or `org` field. TyLog is single-person; the vault is the account. Add a `workspace` later only if multi-vault is needed.
2. Default MCP connection binds one agent id (like Hindsight's per-bank URL [S9]); an agent can read `vault` plus its own `private`, and write only its own episodes.
3. Facts inherit the narrowest visibility of their source episodes, so a private episode cannot leak through a vault-level fact. This is my design proposal; I did not find it in any primary source.
4. Forgetting: `forget` writes a tombstone episode and supersedes the fact with `valid_to` set; derived outputs are rebuilt. A true erase (secrets, legal) is a separate human-only command that rewrites the episode file and re-derives; note this breaks append-only on purpose and should be logged in a run record.
5. Secrets: redact to placeholders on write [S15], detection on by default.
6. ACLs per principal (OpenViking style [S14]) are not needed now; revisit when sharing a vault between people.

Open point: whether `private` should be encrypted at rest. Not researched.

### R2. Query API shape
Fixed verbs over a small structured filter, not a query language:

- Verbs: `recall(query, scope, as_of, budget)`, `get(id)`, `why(id)` (provenance chain), `neighbours(id, relation)`, `history(entity)` (all validity windows), and write verbs `episode`, `propose`, `consolidate`.
- One shared filter object: `{agent, session, tags + match, kinds, valid_at / recorded_at ranges}`, same shape as Graphiti's `valid_at_after/before` and Hindsight's tag modes [S27][S9]. `as_of` sets both a valid-time and a record-time cut, which Graphiti's fields allow [S25].
- Token budget as a parameter, with tiered output L0 (id + one line), L1 (fact + provenance ids), L2 (episode text), following OpenViking `max_tokens` and level [S11]. Honcho's `context` verb (prompt-ready, token-limited) is the model for the default [S39].
- Tools for actions and queries; expose `why` targets and facts as MCP resources by id (`tylog://fact/<id>`) so a client can attach them. None of the systems read uses resources [S9][S11][S27]; this is untested ground, so keep the tool form as the guaranteed path.
- Escape hatch: a read-only SQL view over the core DB (CLI only, not MCP) for debugging and gold-set building. Skip SPARQL and Cypher: no surveyed system needs them, and the tool surface stays small (OpenViking lists about 25 tools [S11]; Hindsight more than 40 [S9], which looks too many for agent tool selection, though I have no measurement).
- Keep the verb count under about 10 for the first release.

## 5. Gaps and unknowns
- Not read: Letta archival memory and sleep-time pages, Cognee permissions guide, Zep Cloud deletion and ACL pages, OpenViking session/dedup page, Mem0 MCP and dashboard pages, Hindsight UI docs.
- No bitemporal field set found in Mem0, Hindsight, OpenViking, Cognee, Supermemory, Honcho.
- No approval flow (propose, then accept) found in any system; absence not proven.
- Benchmarks are vendor-reported; no independent comparison table located. Supermemory's own page flags a BEAM evaluator fix in August 2026 [S38].
- Star counts and release cadence were not checked, so "maturity" is only a rough read from licence, paper and docs.

## 6. Sources
- S1 https://raw.githubusercontent.com/mem0ai/mem0/main/README.md
- S2 https://arxiv.org/abs/2504.19413
- S3 https://raw.githubusercontent.com/volcengine/OpenViking/main/README.md (DolphinBench table)
- S4 https://docs.mem0.ai/core-concepts/memory-types
- S5 https://docs.mem0.ai/platform/features/entity-scoped-memory
- S6 https://docs.mem0.ai/core-concepts/memory-operations/delete
- S7 https://raw.githubusercontent.com/vectorize-io/hindsight/main/README.md
- S8 https://arxiv.org/abs/2512.12818
- S9 https://raw.githubusercontent.com/vectorize-io/hindsight/main/hindsight-docs/docs/developer/mcp-server.md
- S10 https://raw.githubusercontent.com/volcengine/OpenViking/main/README.md
- S11 https://docs.openviking.ai/en/guides/06-mcp-integration
- S12 https://docs.openviking.ai/en/concepts/06-extraction
- S13 https://docs.openviking.ai/en/concepts/11-multi-tenant
- S14 https://docs.openviking.ai/en/concepts/15-acl
- S15 https://docs.openviking.ai/en/concepts/13-privacy
- S16 https://docs.letta.com/guides/core-concepts/memory/memory-blocks
- S17 https://docs.letta.com/letta-code/memfs
- S18 https://github.com/mem0ai/mem0/discussions/4787
- S19 https://dev.to/mukesh_13/mem0-auto-resolves-memory-conflicts-for-you-until-it-silently-deletes-one-you-still-need-4f4m (third party)
- S20 https://letta.com/blog/context-repositories and https://zby.github.io/commonplace/agent-memory-systems/reviews/letta/ (third-party review)
- S21 https://raw.githubusercontent.com/letta-ai/letta/main/README.md
- S22 https://raw.githubusercontent.com/letta-ai/letta/main/LICENSE
- S23 https://raw.githubusercontent.com/getzep/graphiti/main/README.md
- S24 https://github.com/getzep/graphiti
- S25 https://raw.githubusercontent.com/getzep/graphiti/main/graphiti_core/edges.py
- S26 https://raw.githubusercontent.com/getzep/graphiti/main/graphiti_core/utils/maintenance/edge_operations.py
- S27 https://raw.githubusercontent.com/getzep/graphiti/main/mcp_server/README.md
- S28 https://help.getzep.com/concepts
- S29 https://help.getzep.com/ce-deprecation-notice and https://blog.getzep.com/announcing-a-new-direction-for-zeps-open-source-strategy/ (the notice page returned 404 on direct fetch; the claim is from search-result snippets of these pages)
- S30 https://arxiv.org/abs/2501.13956
- S31 https://raw.githubusercontent.com/getzep/graphiti/main/LICENSE
- S32 https://raw.githubusercontent.com/topoteretes/cognee/main/README.md
- S33 https://raw.githubusercontent.com/topoteretes/cognee/main/LICENSE
- S34 https://langchain-ai.github.io/langmem/concepts/conceptual_guide/
- S35 https://raw.githubusercontent.com/langchain-ai/langmem/main/README.md
- S36 https://raw.githubusercontent.com/langchain-ai/langmem/main/LICENSE
- S37 https://raw.githubusercontent.com/supermemoryai/supermemory/main/README.md
- S38 https://supermemory.ai/compare/supermemory-vs-honcho.md (competitor-authored comparison)
- S39 https://raw.githubusercontent.com/plastic-labs/honcho/main/README.md
