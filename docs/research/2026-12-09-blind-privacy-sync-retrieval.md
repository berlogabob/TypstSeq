# Blind spots 5, 10, 11, 15: erasure, hybrid retrieval, tool surface, synced derived cache (2026-12-09)

Scope: README blind spots 5, 10, 11, 15; decisions 2, 6, 7. Not legal advice.

Verification legend. **V** = DOI checked against Crossref or id checked against the arXiv API on 2026-12-09 (title and year match). **A** = V plus abstract read this session. **U** = not verifiable here; cited from memory or page not readable. A claim marked "(memory)" was not re-read in the paper. EUR-Lex answered every request with an HTTP 202 bot challenge, so legal texts are U.

## Topic 5: erasure vs append-only memory

Law
- GDPR Art. 17 [GDPR] (U): erasure "without undue delay" on listed grounds; 17(2) tells other controllers; 17(3) exceptions (expression, legal claims). Art. 2(2)(c) excludes processing by a natural person in a purely personal or household activity; Recital 18 names correspondence and address books and says the Regulation still binds whoever provides the means for such processing.
- Lindqvist, C-101/01 [Lindqvist] (U, number from memory): publishing personal data on the open internet is not household activity.
- Ryneš, C-212/13 [Rynes] (U, memory): household exemption is read narrowly; processing that reaches beyond the private sphere falls outside it.
- Google Spain, C-131/12 [GoogleSpain] (U, memory): the erasure right in practice is about dereferencing and balancing, not a blanket deletion duty.
- EDPB Guidelines 5/2019 on the right to be forgotten in search engine cases [EDPB5] (page exists, title V; content not read): grounds and exceptions applied to a derived index (the closest official analogue to a derived cache).
- EDPB Opinion 28/2024 on AI models [EDPB28] (page exists, title V; content not read): whether a model trained on personal data is anonymous is decided case by case.
- EDPB Guidelines 01/2025 on pseudonymisation [EDPB01] (page exists, title V; content not read): pseudonymised data stays personal data. Relevant because input hashes of short strings (a name) are guessable.
- EDPB blockchain guidelines 02/2025 (append-only ledgers vs Art. 17): URL not found (404). Unverified, not cited as a source.

Legal scholarship and systems
- Politou et al. 2018 [Politou] (V): Art. 17 meets backups, logs and derived copies; "deletion" is hard to achieve everywhere and the paper proposes practical compromises (abstract not read).
- Shastri et al. 2019 [Shastri] (A): GDPR forces "metadata explosion" and timely deletion; stock Redis/PostgreSQL needed modification, with a measured slowdown.
- Garg, Goldwasser, Vasudevan 2020 [Garg] (A): a cryptographic definition of deletion; a deletion request must leave the system as if the data had never been stored. An append-only log with the old record is not that unless the record is physically gone (memory on the conclusion).
- Sarkar et al. 2020, Lethe [Lethe] (A): LSM stores delete by tombstone, with no bound on when the data leaves disk; Lethe adds a delete-persistence threshold. Tombstone is not erasure.
- Reardon et al. 2013, SoK secure deletion [ReardonSoK] and CCS paper [ReardonCCS] (V, memory): on flash and log-structured media overwrite does not guarantee removal; encryption plus key destruction (crypto-shredding) is the portable method.
- Cao and Yang 2015 [Cao] (V, memory): remove a datum's influence from a derived model by re-computing only the dependent summations. This is exactly the "re-derive from the dependency closure" step TyLog needs.
- Bourtoule et al. 2021, SISA [Bourtoule] (V): shard and isolate training so removal retrains one shard. Model unlearning; TyLog trains nothing, so it carries over only as the pattern "limit what depends on what".
- Ginart et al. 2019 [Ginart] (V): deletion in ML defined as indistinguishability from retraining; efficient only for some models.
- Morris et al. 2023, Vec2Text [Vec2Text] (V, memory): text can be reconstructed from dense embeddings, so stored vectors count as the content.
- Zhong et al. 2023, MemoryBank [MemoryBank] (V, memory): Ebbinghaus-style decay for LLM memory. Forgetting there is relevance decay, not legal erasure.

Contextual integrity and lifelogging
- Nissenbaum 2004 [Nissenbaum] (U: Washington Law Review 79(1), 119-157; Crossref has no DOI, SSRN page returned 403): a flow is appropriate if it matches the norms of its context (sender, recipient, subject, attribute, transmission principle).
- Barth et al. 2006 [Barth] (V): formalises contextual integrity as temporal logic over flows; usable as a checklist for agent reads.
- Hoyle et al. 2014 [Hoyle] (V): lifeloggers worry about bystanders and about what leaves their device; they delete and withhold selectively.
- Gurrin, Smeaton, Doherty 2014 [Gurrin] (V): survey of lifelogging; privacy of third parties is an open problem there too.
- No peer-reviewed study found on third-party privacy in plaintext PKM tools specifically (search limited to Crossref and arXiv titles).

Nextcloud facts that decide the design (official docs, page text read):
- Versions app keeps weekly versions after 30 days, up to 50% of free space [NCVersions] (V, read).
- Deleted files go to a trash bin and stay until the owner purges them, the retention policy expires them, or the size limit forces them out [NCTrash] (V, read).
- So a rewritten note still exists on the server in older versions and in trash.

Reading for the memo
- The legal duty is weak for the owner. A single user's private vault falls under the household exemption; TyLog the product does not process the data, so it is not a controller. The exemption fails where notes are published or pushed to shared repos (Lindqvist, Ryneš), and a cloud LLM provider is not covered by it.
- The technical duty is real. The user needs secret removal and third-party removal, and the memo's current "tombstone, hard erase later" leaves content in file versions, Nextcloud trash, derived caches, embeddings and backups.

### Recommended erase design

Levels
1. `retract`: tombstone episode plus supersede (as in decision 6). Content stays. Agent-callable.
2. `erase`: human-only; explicit target (episode ids, an entity id, or a subject id); empty target is an error.
3. `seal` (later, optional, for `private` memory): content encrypted per item, key kept outside the versioned vault folder. Erase destroys the key. This is the only method that also covers flash and old server versions [ReardonSoK]. Not recommended first: key distribution to phones is its own project.

`erase` steps
1. Closure: from run records, find every `_system/derived` entry, fact, FTS row and embedding whose inputs include the target. Needs a reverse index source to derived, built from `_system/runs`. A fact whose `source_episodes` are all erased is deleted, not superseded. A fact with other sources loses only that source.
2. Rewrite the source: episode line becomes `{id, erased:true, at}`; a note span becomes `[erased]`. Store no hash of the removed text (a hash of a short string is guessable [EDPB01]).
3. Delete the closure files and write `_system/erasures/<erasure-id>.json`: the derived file names plus the rewritten source ids, no content. This is the tombstone that propagates by sync.
4. Every device applies the erasure record on next sync (delete named files, purge DB rows, rebuild), and writes `<erasure-id>.ack-<device>`. Prune the record when all known devices have acknowledged.
5. Server: purge versions and trash for the touched paths. The app cannot do it over WebDAV in general, so show a checklist; on the user's own server the occ commands for it exist (U, names from memory).
6. Backups under `~/.tylog/backups` age out on a fixed schedule; record the schedule instead of editing archives [Politou].
7. Run record for the erasure: ids, counts, time, no content.

Per-subject erase: add a `subjects` field (who a fact is about) on facts and episodes, written at extraction, so "forget everything about X" is a query, not a text search. This also gives contextual-integrity checks something to key on [Nissenbaum].

## Topic 10: hybrid retrieval on personal data

- Cormack, Clarke, Buettcher 2009 [Cormack] (V): RRF, `sum 1/(k+rank)`, k=60, beats Condorcet and learned rank fusion on TREC and LETOR with no training.
- Thakur et al. 2021, BEIR [BEIR] (A id, memory on results): BM25 is a strong zero-shot baseline across 18 datasets; dense models are weaker out of domain; re-ranking and late interaction score best, at higher cost.
- Chen et al. 2022 [Chen] (A): lexical models are more robust across domains than deep ones; a simple lexical + deep integration beats either.
- Kuzi et al. 2020 [Kuzi] (A): hybrid improves recall; the two retrievers return different relevant documents.
- Bruch, Gai, Ingber 2022 [Bruch] (A): RRF is sensitive to its parameters; convex combination of normalised scores beats RRF in and out of domain and needs only a few labelled queries to tune.
- Reimers and Gurevych 2020 [Reimers] (A): dense retrieval degrades faster than sparse as the index grows; for large indexes sparse can win. Corollary: on a small index dense has less to lose, but all evidence is on large collections.
- Ma et al. 2021 [Ma] (V, memory): DPR + BM25 hybrid beats either alone on open-domain QA.
- Lin 2021 [Lin] (V, memory): argues dense and sparse are two representations of one problem and hybrid is the natural combination.
- Dumais et al. 2003, Stuff I've Seen [Dumais] (V): desktop search works best when it indexes everything the user has seen and offers metadata filters (date, person, type); users re-find more than they discover. Search over text alone was not the winner.
- Teevan et al. 2004 [Teevan04] (V, memory): people navigate in steps ("orienteering") instead of typing one precise query.
- Teevan et al. 2007 [Teevan07] (V, memory): a large share of queries are repeats; re-finding dominates web query logs.
- No study found that measures BM25 vs dense vs fusion on a personal corpus of hundreds to a few thousand notes, or on mixed Russian/English/Portuguese text.

Answer: fusion is cheap insurance, not demonstrated for a small personal corpus. Lexical search protects exact-token needs (identifiers, symbol names, rare names, re-finding by remembered words), dense adds paraphrase recall, and the two fail on different queries [Kuzi, BEIR]. RRF is a safe default without tuning, but convex combination wins when ~dozens of labelled queries exist [Bruch]. Metadata filters (date, kind, person) matter as much as ranking for re-finding [Dumais, Teevan07].

## Topic 11: agent tool-surface size and context

- Patil et al. 2023, Gorilla [Gorilla] (A id, memory on content): LLMs hallucinate API calls; retrieval over API docs reduces it.
- Qin et al. 2023, ToolLLM [ToolLLM] (V id, memory): with 16k+ APIs a trained retriever picks candidates before the model chooses; retrieval is part of the system, not an extra.
- Gan and Sun 2025, RAG-MCP [RAGMCP] (A): tool selection accuracy 13.62% when all tool descriptions are in the prompt vs 43.13% with retrieval; prompt tokens down by over half. The stress test uses far more tools than 10 (count from memory, not re-read).
- Paramanayakam et al. 2024, Less is More [LessMore] (A): selectively reducing the number of tools improves function-calling accuracy, latency and power on edge devices.
- Lumer et al. 2024, Toolshed [Toolshed] (V, memory): RAG over tool knowledge bases at scale.
- Scale MCP 2025 [ScaleMCP] (A): retrieval-based tool selection over synchronised MCP tools.
- Hou et al. 2025, MCP-Zero [MCPZero] (V, memory): the agent requests tools actively instead of seeing all of them.
- Yao et al. 2024, tau-bench [Tau] (A): even strong function-calling agents succeed on under 50% of tasks with domain tools and policy text, and consistency over repeated trials is poor (pass^8 under 25% in retail). Small tool sets do not make agents reliable.
- Liu et al. 2023/2024, Lost in the Middle [Liu] (V, both ids): accuracy is highest for information at the start or end of the context and lowest in the middle, even for long-context models.
- Levy et al. 2024, Same Task, More Tokens [Levy] (A): reasoning degrades well below the technical context limit when padding is added.
- Hsieh et al. 2024, RULER [RULER] (V, memory): nominal context length overstates effective length; real tasks degrade earlier.
- Jiang et al. 2023, LLMLingua [LLMLingua] (V, memory): prompts compress many-fold with small loss; context can be shrunk deliberately.
- Sarthi et al. 2024, RAPTOR [RAPTOR] (V, memory): retrieval over a tree of recursive summaries beats flat chunk retrieval on long documents. Closest published analogue to L0/L1/L2.
- Packer et al. 2023, MemGPT [MemGPT] (V, memory): tiered memory (in-context vs external) managed by the agent.
- Wu et al. 2024, LongMemEval [LongMemEval] (V, memory): chat-memory QA where retrieval design (indexing, query expansion) matters more than reading the whole history.
- Anthropic's own tool-writing guidance: not fetched here, not cited.

Answer: direction supported, number not. Every source shows accuracy falls and cost rises as tools grow; none identifies "10" as a threshold, and all stress tests start in the dozens to thousands. For 9 verbs the count is not the risk; description clarity, overlap between `recall`, `get`, `neighbours`, and argument complexity are. L0/L1/L2 with a budget is consistent with Lost in the Middle, Same Task More Tokens and RAPTOR, but no paper measures this exact tiering; it needs our own test (answer accuracy vs tier and budget).

## Topic 15: local-first sync of a derived cache

- Kleppmann et al. 2019 [Kleppmann] (V): seven ideals (fast, multi-device, offline, collaboration, longevity, privacy, user control); file-sync services give the first ones but no merge semantics; CRDTs give convergence.
- Shapiro et al. 2011 [Shapiro] (V, memory): state-based CRDTs converge when merge is a join; a grow-only set is the simplest.
- Kleppmann and Beresford 2016 [KleppmannJSON] (V id): a JSON CRDT; concurrent edits to the same key converge without a loser being dropped silently.
- Almeida et al. 2016 [Delta] (V id, memory): delta-state CRDTs ship increments, not full state.
- Sanjuan et al. 2020 [Merkle] (V id, memory): CRDTs over Merkle DAGs; content addressing gives immutable entries and cheap diffing.
- Mokhov, Mitchell, Peyton Jones 2018 [Mokhov] (V): build systems store results under a key of inputs ("constructive traces") and can reuse them across machines; wrong results come from a key that omits an input.
- Atil et al. 2024 [Atil] (V): LLMs at temperature 0 and fixed seed still return different outputs across runs.
- Vogels 2009 [Vogels] (V): eventual consistency, session and monotonic-read guarantees; a synced folder gives none of these across files.
- Dropbox help, "What's a conflicted copy?" [Dropbox] (page exists, title V; content is JavaScript-rendered and unread): when two devices change one file Dropbox keeps both; the loser becomes a conflicted copy. Nextcloud's equivalent conflict-file behaviour was not read (U).
- No source tests a content-addressed cache over Dropbox- or Nextcloud-style file sync.

What can go wrong with `_system/derived/<extractor>@<version>/<key>.json`
1. Same key, two values. LLM, OCR and ASR output differs by run [Atil]; the Studio and the Mac derive the same key concurrently; the sync keeps one and spawns a conflict copy, or last-writer-wins. "Same key" no longer means "same bytes", so rebuild determinism fails across devices.
2. Torn or half-synced files. File sync gives no atomicity across files and chunked upload shows partial state; a reader may parse a truncated JSON.
3. Dangling references. A run record can arrive before its output files (no causal order across files [Vogels, Kleppmann]).
4. Missing key component. A key that omits the model or the entity candidates (the known gap, README decision 2) returns a hit that is wrong, silently [Mokhov].
5. Resurrection. A device that has not seen an erasure re-uploads a deleted derived file (this project has had this class of bug for notes, see MEMORY "sync deletion resurrection").
6. File-count and listing cost. One file per key becomes thousands of small files; Android SAF listing is already the slow path on the P30.
7. Garbage. Old extractor versions and unreachable keys accumulate; deleting them races with another device re-reading.
8. Privacy. Derived JSON and vectors contain content [Vec2Text]; they must be inside the erase closure, and their Nextcloud versions linger [NCVersions].
9. Clock fields (`recorded_at`) come from device clocks and can disagree.

Answer: it stays consistent only if entries are immutable and write-once, the key is complete, readers verify and tolerate missing entries, and the producer set is small. Keyed by input hash, a stale or missing entry is only a miss, which is a good property [Mokhov]; the failures above come from same-key divergence and propagation of deletes.

## Effect on the memo

Decision 2 (reproducibility, synced `_system/derived`): **change**.
- File name `<key>.<output-hash>.json`, written to a temp name and renamed, never edited. Two devices that disagree produce two files (a grow-only set), and readers pick the lowest output hash, so there is no conflict copy and the choice is deterministic.
- Sync only non-reproducible outputs (LLM, OCR, ASR). Deterministic extractors (tree-sitter, FTS, community detection with fixed seed) are rebuilt per device and not synced. That removes most files and most failure modes, and the rebuild-determinism gate already checks them. This reverses "phones replay `_system/derived`" for AST output.
- Complete the key (model, prompt, entity candidates) before anything else is synced.
- Readers validate output hash and treat missing referenced files as a miss; one designated device (Studio) compacts and garbage-collects.
- Add an erase closure test: after `erase`, no derived file, vector or FTS row of the target survives on any device.

Decision 6 (memory lifecycle, forgetting): **change**.
- Replace "hard erase = rewrite episode file, re-derive, log" with the seven-step `erase` above: closure from run records, rewrite without hashes, propagate by `_system/erasures` tombstone with per-device ack, server versions and trash checklist, backup schedule.
- Add a `subjects` field (who a fact is about) so per-person erasure is a query.
- Add: `retract` stays agent-callable; `erase` is human-only. Keep.
- Open item "encrypt `private` memory at rest": answer is "not by default; `seal` later", because flash and the Nextcloud version store only yield to key destruction [ReardonSoK] but key distribution to phones is a separate design.
- The visibility-inheritance rule is consistent with contextual integrity [Nissenbaum, Barth] (a flow carries the norms of its source) and stays; contextual integrity gives it a citation, not a proof.

Decision 7 (query verbs, `recall`): **keep, with one change and one add**.
- Keep: fewer than ~10 verbs, tiered answers within a budget. State in the memo that the number is a design choice, not an empirical threshold; the evidence supports "fewer, clearer tools".
- Change: `recall` fusion is RRF as default, but leave a weight so convex combination [Bruch] can replace it once a gold set exists; metadata filters (as in the shared filter) stay first-class [Dumais].
- Add: put L2 source text at the start or end of an answer, not mid-list [Liu]; measure accuracy against tier and budget; run FTS-only, dense-only, RRF, CC ablation on the gold set before claiming fusion helps.

Decision 1 (per-device DB rebuilt from the vault plus derived): **keep**, plus a note that erase must purge the local DB and vectors.

## Still unknown

- Whether fusion beats FTS alone on a small mixed ru/en/pt vault; needs the own gold set.
- Embedding model quality on Russian and Portuguese and on code (not studied here).
- Where tool-selection accuracy starts to fall between 5 and 30 tools; published stress tests start higher.
- Whether L0/L1/L2 tiering improves agent answers at a fixed budget; no direct study.
- Nextcloud conflict behaviour for simultaneous writes to one path (docs not read), and whether chunked upload can expose a partial file to another client.
- Exact Nextcloud occ commands and WebDAV calls to purge versions and trash for named paths.
- Content of EDPB 5/2019, 28/2024, 01/2025 and of the GDPR/CJEU texts (EUR-Lex blocked); whether the EDPB blockchain guidance (append-only ledgers) exists under the name used.
- Whether a Vec2Text-style attack works on the embedding model TyLog will use.
- Third-party privacy in plaintext PKM tools: no literature found.
- Anthropic tool-writing guidance and MCP security analyses: not read.

## References

DOI = Crossref verified; arXiv = arXiv API verified; U = not verified.

- [Cormack] Cormack, Clarke, Buettcher. Reciprocal rank fusion outperforms Condorcet and individual rank learning methods. SIGIR 2009. DOI 10.1145/1571941.1572114
- [BEIR] Thakur et al. BEIR. NeurIPS Datasets 2021. arXiv 2104.08663
- [Chen] Chen et al. Out-of-Domain Semantics to the Rescue! Zero-Shot Hybrid Retrieval Models. arXiv 2201.10582
- [Kuzi] Kuzi et al. Leveraging Semantic and Lexical Matching to Improve the Recall of Document Retrieval Systems. arXiv 2010.01195
- [Bruch] Bruch, Gai, Ingber. An Analysis of Fusion Functions for Hybrid Retrieval. arXiv 2210.11934
- [Reimers] Reimers, Gurevych. The Curse of Dense Low-Dimensional Information Retrieval for Large Index Sizes. arXiv 2012.14210
- [Ma] Ma et al. A Replication Study of Dense Passage Retriever. arXiv 2104.05740
- [Lin] Lin. A Proposed Conceptual Framework for a Representational Approach to Information Retrieval. arXiv 2110.01529
- [Dumais] Dumais et al. Stuff I've seen. SIGIR 2003. DOI 10.1145/860435.860451
- [Teevan04] Teevan et al. The perfect search engine is not enough. CHI 2004. DOI 10.1145/985692.985745
- [Teevan07] Teevan, Adar, Jones, Potts. Information re-retrieval. SIGIR 2007. DOI 10.1145/1277741.1277770
- [Gorilla] Patil et al. Gorilla. arXiv 2305.15334
- [ToolLLM] Qin et al. ToolLLM. arXiv 2307.16789
- [RAGMCP] RAG-MCP: Mitigating Prompt Bloat in LLM Tool Selection via Retrieval-Augmented Generation. arXiv 2505.03275
- [LessMore] Less is More: Optimizing Function Calling for LLM Execution on Edge Devices. arXiv 2411.15399
- [Toolshed] Toolshed. arXiv 2410.14594
- [ScaleMCP] ScaleMCP. arXiv 2505.06416
- [MCPZero] MCP-Zero. arXiv 2506.01056
- [Tau] Yao et al. tau-bench. arXiv 2406.12045
- [Liu] Liu et al. Lost in the Middle. TACL 2024. DOI 10.1162/tacl_a_00638; arXiv 2307.03172
- [Levy] Levy, Jacoby, Goldberg. Same Task, More Tokens. arXiv 2402.14848
- [RULER] Hsieh et al. RULER. arXiv 2404.06654
- [LLMLingua] Jiang et al. LLMLingua. arXiv 2310.05736
- [RAPTOR] Sarthi et al. RAPTOR. arXiv 2401.18059
- [MemGPT] Packer et al. MemGPT. arXiv 2310.08560
- [LongMemEval] Wu et al. LongMemEval. arXiv 2410.10813
- [Kleppmann] Kleppmann, Wiggins, van Hardenberg, McGranaghan. Local-first software. Onward! 2019. DOI 10.1145/3359591.3359737
- [Shapiro] Shapiro, Preguica, Baquero, Zawirski. Conflict-Free Replicated Data Types. SSS 2011. DOI 10.1007/978-3-642-24550-3_29
- [KleppmannJSON] Kleppmann, Beresford. A Conflict-Free Replicated JSON Datatype. arXiv 1608.03960
- [Delta] Almeida, Shoker, Baquero. Delta State Replicated Data Types. arXiv 1603.01529
- [Merkle] Sanjuan et al. Merkle-CRDTs. arXiv 2004.00107
- [Mokhov] Mokhov, Mitchell, Peyton Jones. Build systems a la carte. ICFP 2018. DOI 10.1145/3236774
- [Atil] Atil et al. Non-Determinism of "Deterministic" LLM Settings. arXiv 2408.04667
- [Vogels] Vogels. Eventually consistent. CACM 2009. DOI 10.1145/1435417.1435432
- [Dropbox] Dropbox Help, What's a conflicted copy? https://help.dropbox.com/organize/conflicted-copy (title only)
- [NCVersions] Nextcloud admin manual, File versioning. https://docs.nextcloud.com/server/latest/admin_manual/configuration_files/file_versioning.html (read)
- [NCTrash] Nextcloud admin manual, Trash bin configuration. https://docs.nextcloud.com/server/latest/admin_manual/configuration_files/trashbin_configuration.html (read)
- [GDPR] Regulation (EU) 2016/679, Arts. 2(2)(c), 17, Recital 18. https://eur-lex.europa.eu/eli/reg/2016/679/oj (U)
- [Lindqvist] CJEU C-101/01 (U)
- [Rynes] CJEU C-212/13 (U)
- [GoogleSpain] CJEU C-131/12 (U)
- [EDPB5] EDPB Guidelines 5/2019, right to be forgotten in search engine cases, part 1 (page title V)
- [EDPB28] EDPB Opinion 28/2024 on AI models (page title V)
- [EDPB01] EDPB Guidelines 01/2025 on pseudonymisation (page title V)
- [Politou] Politou, Alepis, Patsakis. Forgetting personal data and revoking consent under the GDPR. J. Cybersecurity 2018. DOI 10.1093/cybsec/tyy001
- [Shastri] Shastri et al. Understanding and Benchmarking the Impact of GDPR on Database Systems. arXiv 1910.00728
- [Garg] Garg, Goldwasser, Vasudevan. Formalizing Data Deletion in the Context of the Right to be Forgotten. arXiv 2002.10635
- [Lethe] Sarkar et al. Lethe. arXiv 2006.04777
- [ReardonSoK] Reardon et al. SoK: Secure Data Deletion. IEEE S&P 2013. DOI 10.1109/SP.2013.28
- [ReardonCCS] Reardon et al. Secure data deletion from persistent media. CCS 2013. DOI 10.1145/2508859.2516699
- [Cao] Cao, Yang. Towards Making Systems Forget with Machine Unlearning. IEEE S&P 2015. DOI 10.1109/SP.2015.35
- [Bourtoule] Bourtoule et al. Machine Unlearning. IEEE S&P 2021. DOI 10.1109/SP40001.2021.00019; arXiv 1912.03817
- [Ginart] Ginart et al. Making AI Forget You. arXiv 1907.05012
- [Vec2Text] Morris et al. Text Embeddings Reveal (Almost) As Much As Text. arXiv 2310.06816
- [MemoryBank] Zhong et al. MemoryBank. arXiv 2305.10250
- [Nissenbaum] Nissenbaum. Privacy as Contextual Integrity. Washington Law Review 79(1), 2004 (U; no DOI in Crossref)
- [Barth] Barth, Datta, Mitchell, Nissenbaum. Privacy and contextual integrity: framework and applications. IEEE S&P 2006. DOI 10.1109/sp.2006.32
- [Hoyle] Hoyle et al. Privacy behaviors of lifeloggers using wearable cameras. UbiComp 2014. DOI 10.1145/2632048.2632079
- [Gurrin] Gurrin, Smeaton, Doherty. LifeLogging: Personal Big Data. Found. Trends IR 2014. DOI 10.1561/1500000033
