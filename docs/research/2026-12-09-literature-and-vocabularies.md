# R3 literature and R4 vocabulary alignment for Tylog-Agent-Memo (2026-12-09)

Input: `docs/plans/2026-12-09-tylog-agent-memo/README.md`, `docs/thesis/conceptual-model.md`, `docs/thesis/literature-2026-11.md`.
Not repeated here: PROV-O, PROV-DM, SKOS reference, Wikidata CACM paper, Hogan 2021, Paulheim 2017, Zaveri 2016, Helland 2015, Sumers 2024 (all already in sections 1, 6, 8 of the literature file). They are reused by reference in the mapping.

Verification legend. Every DOI or arXiv id below was resolved on 2026-12-09 against Crossref or the arXiv API (title, year, first author match). "Venue not checked" means the venue is from memory or the preprint only; check before citing as peer-reviewed. Abstracts only were read, never full texts. Standards status was read from the W3C or project page on the same day.

## R3. Literature

### 3.1 Derivation, provenance, reproducibility
Feature: `derive(source snapshot, extractor@version, config)`, full-input-hash key, run records, `_system/derived`.

- Moreau (2010). The Foundations for Provenance on the Web. Foundations and Trends in Web Science 2(2-3). doi:10.1561/1800000010. Supports: the entity/activity/agent reading of a run record; the PROV background in one source.
- Missier, Belhajjame, Cheney (2013). The W3C PROV family of specifications for modelling provenance metadata. EDBT 2013. doi:10.1145/2452376.2452478. Supports: PROV-O is a mapping target, not a store; names the PROV-N/XML/DM family we do not need.
- Herschel, Diestelkaemper, Ben Lahmar (2017). A survey on provenance: What for? What form? What from? The VLDB Journal 26. doi:10.1007/s00778-017-0486-1. Supports: separates why/how/where provenance and use cases (debugging, trust, reproducibility); our `why` chain is "how-provenance at item granularity".
- Cheney, Chiticariu, Tan (2009). Provenance in Databases: Why, How, and Where. Foundations and Trends in Databases 1(4). doi:10.1561/1900000006. Supports: the why/how/where taxonomy for the `why` verb; challenges: tuple-level provenance is far finer than our file-level derivations.
- Green, Karvounarakis, Tannen (2007). Provenance semirings. PODS 2007. doi:10.1145/1265530.1265535. Supports (theory): provenance composes algebraically over derivations, so a chained `why` is well defined; challenges: only for deterministic queries, not LLM steps.
- Freire, Koop, Santos, Silva (2008). Provenance for Computational Tasks: A Survey. Computing in Science & Engineering 10(3). doi:10.1109/MCSE.2008.79. Supports: capturing runs with versions and parameters.
- Sandve, Nekrutenko, Taylor, Hovig (2013). Ten Simple Rules for Reproducible Computational Research. PLoS Computational Biology 9(10). doi:10.1371/journal.pcbi.1003285. Supports: record every version and parameter, archive intermediate results; matches the key and the run record.
- Mokhov, Mitchell, Peyton Jones (2018 ICFP; extended 2020). Build systems a la carte: Theory and practice. Journal of Functional Programming 30. doi:10.1017/S0956796820000088. Supports: derived cache keyed by input hashes with early cutoff; this is exactly the "re-derive only the changed file" gate. Challenges: assumes pure tasks; an LLM extractor is not pure, so the key must include model and prompt and the cached output is the record of truth, not a recomputation.
- Wilkinson et al. (2016). The FAIR Guiding Principles for scientific data management and stewardship. Scientific Data 3:160018. doi:10.1038/sdata.2016.18 (page resolved, Crossref title search did not return it). Supports: provenance and rich metadata as reuse conditions.

Challenge to carry: none of these treats non-deterministic (LLM) extractors. Gate "same DB hash twice" holds only because outputs are cached; say so in the thesis.

### 3.2 Agent and LLM long-term memory
Feature: memory mode, episodes, nightly consolidation, scopes, promotion through Decisions.

- Packer et al. (2023). MemGPT: Towards LLMs as Operating Systems. arXiv:2310.08560. Preprint (venue not checked). Supports: tiered memory with explicit paging; challenges: the agent edits its own memory, we route promotion through a human Decision.
- Park et al. (2023). Generative Agents: Interactive Simulacra of Human Behavior. arXiv:2304.03442 (UIST 2023, venue not checked). Supports: memory stream of timestamped observations, retrieval by recency, importance and relevance, then reflection; direct model for append-only episodes plus consolidation.
- Chhikara et al. (2025). Mem0: Building Production-Ready AI Agents with Scalable Long-Term Memory. arXiv:2504.19413. Preprint, authors are the vendor. Supports: extract, consolidate, retrieve pipeline; evaluated on LoCoMo. Challenges: results are vendor-run (see 3.6).
- Rasmussen et al. (2025). Zep: A Temporal Knowledge Graph Architecture for Agent Memory. arXiv:2501.13956. Preprint, vendor. Supports: bitemporal graph memory (Graphiti), evaluated on DMR and LongMemEval. Closest published design to decision 6.
- Xu et al. (2025). A-MEM: Agentic Memory for LLM Agents. arXiv:2502.12110. Venue not checked. Supports: Zettelkasten-style notes with LLM-generated keywords, tags and links, and memory evolution; same shape as our notes+links, but writes without a human gate.
- Latimer et al. (2025). Hindsight is 20/20: Building Agent Memory that Retains, Recalls, and Reflects. arXiv:2512.12818. Preprint. Supports: separates world facts, experiences, entity summaries and beliefs, "blurs evidence and inference" as the named defect; matches our Source/Mention/Decision separation.
- Zhong et al. (2023). MemoryBank: Enhancing Large Language Models with Long-Term Memory. arXiv:2305.10250. Venue not checked. Supports: forgetting curve for decay; challenges decision 6 "supersede, never delete".
- Shinn et al. (2023). Reflexion: Language Agents with Verbal Reinforcement Learning. arXiv:2303.11366 (NeurIPS 2023, venue not checked). Supports: stored verbal reflections as episodic memory.
- Gutierrez et al. (2024). HippoRAG: Neurobiologically Inspired Long-Term Memory for Large Language Models. arXiv:2405.14831 (NeurIPS 2024, venue not checked). Supports: KG plus personalised PageRank retrieval over a note graph; relevant to hybrid recall.
- Zhang et al. (2024). A Survey on the Memory Mechanism of Large Language Model based Agents. arXiv:2404.13501. Venue not checked. Survey, 2024.
- Wu et al. (2025). From Human Memory to AI Memory: A Survey on Memory Mechanisms in the Era of LLMs. arXiv:2504.15965. Survey; links to the cognitive sources already in literature section 8.
- Hu et al. (2025). Memory in the Age of AI Agents. arXiv:2512.13564. Survey, Dec 2025, newest; use as the main taxonomy citation.

### 3.3 Bitemporal and temporal knowledge graphs
Feature: valid_from/valid_to plus recorded_at, supersede, as-of recall.

- Snodgrass, Ahn (1985). A taxonomy of time in databases. SIGMOD 1985. doi:10.1145/318898.318921. Supports: separates valid time from transaction time; the origin of "valid_from/valid_to + recorded_at".
- Kulkarni, Michels (2012). Temporal features in SQL:2011. ACM SIGMOD Record 41(3). doi:10.1145/2380776.2380786. Supports: standard SQL system-versioned and application-time periods; a path to as-of queries on plain SQLite-style tables (SQLite itself has no temporal tables; implemented by hand).
- Allen (1983). Maintaining knowledge about temporal intervals. CACM 26(11). doi:10.1145/182.358434. Supports: interval relations if we ever query "overlaps" between facts.
- Gutierrez, Hurtado, Vaisman (2007). Introducing Time into RDF. IEEE TKDE 19(2). doi:10.1109/TKDE.2007.34. Supports: valid-time labels on triples; precedent for putting intervals on edges as we do (Edges.validFrom/validTo).
- Hoffart, Suchanek, Berberich, Weikum (2013). YAGO2: A spatially and temporally enhanced knowledge base from Wikipedia. Artificial Intelligence 194. doi:10.1016/j.artint.2012.06.001. Supports: facts with time spans in a large KG.
- Cai et al. (2022). Temporal Knowledge Graph Completion: A Survey. arXiv:2201.08236 (IJCAI 2023, venue not checked). Challenges: the field predicts missing links over time; it does not address supersession by a human decision.
- Rasmussen et al. (2025), Zep, see 3.2. The only agent-memory paper with both valid and recorded time.

### 3.4 Code knowledge graphs and ontologies
Feature: tree-sitter extractor, `code` pack, repo atlas, graphify parity.

- Atzeni, Atzori (2017). CodeOntology: RDF-ization of Source Code. ISWC 2017, LNCS 10588. doi:10.1007/978-3-319-68204-4_2. Supports: RDF model of declarations and calls; challenges: Java only (the project repo `codeontology/parser` last pushed 2021-10-07 per GitHub).
- Wuersch, Ghezzi, Reif, Gall et al. (2012). SEON: a pyramid of ontologies for software evolution and its applications. Computing 94. doi:10.1007/s00607-012-0204-1. Supports: layered ontology (core, code, history); shape of core + domain packs. Challenges: 2012, no maintained release found.
- Yamaguchi, Golde, Arp, Rieck (2014). Modeling and Discovering Vulnerabilities with Code Property Graphs. IEEE S&P 2014. doi:10.1109/SP.2014.44. Supports: one graph merging AST, control flow and data flow; challenges: we start at AST plus call/import level only.
- Allamanis, Brockschmidt, Khademi (2017). Learning to Represent Programs with Graphs. arXiv:1711.00740 (ICLR 2018, venue not checked). Supports: typed edges (child, next-use, data flow) as the standard code graph for ML.
- Abdelaziz, Dolby, McCusker, Srinivas (2021). A Toolkit for Generating Code Knowledge Graphs. K-CAP 2021. doi:10.1145/3460210.3493578 (arXiv:2002.09440). Supports: GraphGen4Code, RDF code KG with provenance of the source file; the nearest published analogue to our atlas.
- Zhang et al. (2023). RepoCoder: Repository-Level Code Completion Through Iterative Retrieval and Generation. arXiv:2303.12570 (EMNLP 2023, venue not checked). Supports: repository context improves LLM output, evidence for the memo's motive.
- Liu et al. (2024). GraphCoder. arXiv:2406.07003. Venue not checked. Supports: code context graph retrieval beats plain retrieval.
- Ouyang et al. (2024). RepoGraph: Enhancing AI Software Engineering with Repository-level Code Graph. arXiv:2410.14684. Venue not checked. Supports: line-level graph with call/def edges as an agent plug-in; same schema family as graphify.
- Liu et al. (2024). CodexGraph: Bridging Large Language Models and Code Repositories via Code Graph Databases. arXiv:2408.03910. Venue not checked. Supports: graph database queried by LLM-written queries; challenges decision 7 (fixed verbs) and R2.
- Not found as a paper: graphify, GitNexus, GitDiagram, Understand Anything, Archify. They are tools; cite repos, not literature. Not verified.

### 3.5 Mixed-initiative and human-in-the-loop curation
Feature: Incoming proposals, auto for exact restatements, human Decision outranks agent.

- Allen, Guinn, Horvitz (1999). Mixed-initiative interaction. IEEE Intelligent Systems 14(5). doi:10.1109/5254.796083. Supports: same lineage as Horvitz 1999 (already used); the Allen and Guinn framing is about who holds the initiative per subtask.
- Amershi et al. (2019). Guidelines for Human-AI Interaction. CHI 2019. doi:10.1145/3290605.3300233. Supports: "make clear why the system did what it did", "support efficient correction", "learn from user behaviour": direct checklist for Incoming and `why`.
- Heer (2019). Agency plus automation: Designing artificial intelligence into interactive systems. PNAS 116(6). doi:10.1073/pnas.1807184115. Supports: automation proposes, user keeps agency, in a data-curation setting; matches "LLM only proposes".
- Fails, Olsen (2003). Interactive machine learning. IUI 2003. doi:10.1145/604045.604056. Supports: the ledger-feeds-resolver loop as interactive ML.
- Kulesza et al. (2015). Principles of Explanatory Debugging to Personalize Interactive Machine Learning. IUI 2015. doi:10.1145/2678025.2701399. Supports: explain-then-correct loop; the `why` chain is the explanation.
- Mosqueira-Rey et al. (2023). Human-in-the-loop machine learning: a state of the art. Artificial Intelligence Review 56. doi:10.1007/s10462-022-10246-w (Crossref lists 2022 online). Supports: taxonomy of active learning, interactive ML and machine teaching.
- Ratner et al. (2017). Snorkel: Rapid Training Data Creation with Weak Supervision. arXiv:1711.10160 (PVLDB 11, venue not checked). Supports: noisy extractors combined and denoised; LLM extractors as labelling functions. Challenges: needs unlabelled volume; a personal vault is small.
- Wu et al. (2021). A Survey of Human-in-the-loop for Machine Learning. arXiv:2108.00941. Survey, venue not checked.
- Gap: no peer-reviewed study found of a human-promotion gate for agent memory (agent writes, human promotes). That is the novelty claim to state carefully.

### 3.6 Benchmarks and how they measure
Feature: gate "memory benchmarks".

- Wu et al. (2024). LongMemEval: Benchmarking Chat Assistants on Long-Term Interactive Memory. arXiv:2410.10813 (ICLR 2025, venue not checked). 500 questions over scalable chat histories; five abilities: information extraction, multi-session reasoning, temporal reasoning, knowledge updates, abstention; reports a 30% accuracy drop for commercial assistants and long-context LLMs. Supports: knowledge updates and temporal reasoning match supersede and as-of; abstention matches "no fact, say so".
- Maharana et al. (2024). Evaluating Very Long-Term Conversational Memory of LLM Agents (LoCoMo). arXiv:2402.17753 (ACL 2024, venue not checked). 300 turns, ~9K tokens on average, up to 35 sessions; tasks: question answering, event summarisation, multimodal dialogue. Challenges: conversation-only, not notes or code; short by current context standards.
- Hu et al. (2025). Evaluating Memory in LLM Agents via Incremental Multi-Turn Interactions (MemoryAgentBench). arXiv:2507.05257. Four competencies: accurate retrieval, test-time learning, long-range understanding, selective forgetting. Supports: the only one testing selective forgetting; use for the "forget" operation.
- Du et al. (2024). PerLTQA: A Personal Long-Term Memory Dataset. arXiv:2402.16288. Personal, with memory classification, retrieval, synthesis. Closest to a personal vault; venue not checked.
- Zep paper reports on DMR (introduced by MemGPT): 94.8% vs 93.4%. Supports: DMR is saturated and weak as discriminator; do not use it as a gate.
- Caution: published comparisons between Mem0, Zep and others on LoCoMo were produced by the vendors and disputed in public posts; not verified, not cited. Run the benchmarks ourselves with one judge model and report the judge.
- How they measure: all three use LLM-as-judge answer accuracy over QA, with no measure of provenance or decision quality. Our gate adds what they lack: determinism (same facts on rerun), `why` chains resolving to pinned inputs, and recall as of a date. State this as the thesis contribution, not as superior accuracy.

## R4. Vocabulary alignment

Status checked 2026-12-09 from the spec pages or project repositories.

### 4.1 Mapping table (TyLog slot to term)

| TyLog class or slot | PROV-O | schema.org | Dublin Core terms | SKOS | Web Annotation | other |
|---|---|---|---|---|---|---|
| Source | `prov:Entity` (snapshot), `prov:Agent` for the producer | `DataFeed`, `SoftwareSourceCode` (repo mount), `WebSite` | `dcterms:source` | | | DCAT `dcat:Dataset` + `dcat:Distribution` for a file collection or mount; CodeMeta `codeRepository`, `version` for a repo |
| Source snapshot (commit pin, blob sha) | `prov:Entity`, `prov:specializationOf` | `SoftwareSourceCode.version` | `dcterms:hasVersion` | | | DCAT `dcat:version`, `dcat:previousVersion` |
| Item | `prov:Entity` | `CreativeWork`, `Article`, `NoteDigitalDocument`, `DigitalDocument` | `dcterms:identifier`, `created`, `modified`, `title` | | | |
| Item.kind (daily, note, article...) | | `additionalType` | `dcterms:type` | `skos:Concept` in a kind scheme | | |
| Item.tags | | `keywords` | `dcterms:subject` | `skos:Concept`, `skos:ConceptScheme` | `oa:tagging` motivation | |
| Mention | `prov:Entity` generated by an extraction activity | | | | `oa:Annotation` with `oa:hasTarget` + `oa:TextQuoteSelector` / `oa:TextPositionSelector` | |
| Mention.surface | | | | | `oa:exact`, `oa:prefix`, `oa:suffix` | |
| Link | `prov:wasDerivedFrom` (Mention), `prov:wasAttributedTo` (proposer) | `mentions` (CreativeWork to Thing), `about` | `dcterms:references` | | `oa:Annotation` with motivation `oa:linking` | |
| Entity | `prov:Entity` | `Person`, `Organization`, `Place`, `Event`, `Product`, `SoftwareApplication`, `SoftwareSourceCode` | | `skos:Concept` for vocabulary entities | | Wikidata Q-id |
| Entity.aliases | | `alternateName` | `dcterms:alternative` | `skos:altLabel` | | |
| Entity.title | | `name` | `dcterms:title` | `skos:prefLabel` | | |
| Entity.part_of | | `isPartOf`, `hasPart` | `dcterms:isPartOf`, `hasPart` | `skos:broader` only for concept hierarchies, not for physical parts | | |
| External identity (sameAs) | | `sameAs` | | `skos:exactMatch` | | Wikidata `Q…`, `owl:sameAs` avoided (too strong) |
| Decision | `prov:Activity` (the decision), `prov:Agent` (user) | `Action` subtype `AssessAction` | | | `oa:Annotation` motivation `oa:assessing` / `oa:moderating` | |
| Decision.action (accepted/rejected...) | `prov:wasInvalidatedBy`, `prov:used` | `actionStatus` | | | | ADR 0002 states stay TyLog's own |
| Derivation / run record | `prov:Activity`, `prov:used` (inputs), `prov:generated`, `prov:wasAssociatedWith` (extractor), `prov:startedAtTime`, `prov:endedAtTime` | | | | | |
| extractor@version | `prov:SoftwareAgent` + `prov:Plan` | `SoftwareApplication.softwareVersion` | | | | |
| input_sha / output hash | `prov:Entity` identifier | | `dcterms:identifier` | | | |
| proposed_by `llm:<model>` | `prov:wasAttributedTo` a `prov:SoftwareAgent` | | | | | |
| confidence | none in PROV-O | none | | | | keep as own slot |
| valid_from / valid_to | `prov:generatedAtTime`, `prov:invalidatedAtTime` approximate the transaction side | `validFrom`, `validThrough` | `dcterms:valid` | | | OWL-Time `time:Interval` only if exported |
| recorded_at | `prov:generatedAtTime` | | `dcterms:created` | | | |
| Agent episode (memory mode) | `prov:Entity` generated by an activity of an agent | `Conversation`, `Message` | | | | |
| Code symbol (function, class, file) | | `SoftwareSourceCode` | | | | CodeOntology / SEON class names, if used |
| Code edge (calls, imports, defines) | `prov:wasDerivedFrom` is wrong; no PROV term | | | | | own `relations` block; graphify relation names are the reference |

Reading: only the derivation, run record, proposer, snapshot and Decision rows have no good home outside PROV-O. Code relations and confidence have no home anywhere stable.

### 4.2 Vocabulary verdicts

| Vocabulary | Maps | Maturity and status (2026-12-09) | Verdict |
|---|---|---|---|
| PROV-O | Run, derivation, snapshot, proposer, Decision as activity | W3C Recommendation 30 April 2013; frozen, no revision since; stable and widely implemented | Adopt now, as the documented mapping in the ADR and as an export (JSON-LD or TTL). Do not store RDF; keep the columns. Already in literature section 1. |
| schema.org | Entity kinds (Person, Organization, Place, Event, SoftwareSourceCode), `name`, `alternateName`, `sameAs`, `mentions`, `isPartOf`, `validFrom` | Living vocabulary; release 30.1 on 2026-09-16, previous 30.0 on 2026-03-19, 29.4 on 2025-12-08; cadence slowing to about 6 months | Adopt now as a name alignment in the ontology packs (one optional `schema` field per kind and slot). No runtime dependency. |
| Dublin Core terms | `created`, `modified`, `identifier`, `source`, `hasPart`, `isPartOf`, `subject` | DCMI Metadata Terms, ISO 15836 family; stable, conservative, last pages current; no recent breaking change found | Adopt now for about eight terms in the export. Overlaps schema.org; use DC only where schema.org has no equivalent (`source`, `hasVersion`). |
| SKOS | `prefLabel`, `altLabel`, `broader`/`narrower` for tags and kinds, `exactMatch` | W3C Recommendation 18 August 2009; frozen, still the standard thesaurus vocabulary | Adopt now for aliases and tag hierarchy in the export (already named in literature section 1). |
| Wikidata IDs | One optional `wikidata` identifier slot on Entity | Live, CC0 data; the CACM paper is already cited; statement ranks are the lifecycle precedent | Adopt now as an identifier slot only. No sync, no lookups in the indexer (privacy, load). |
| W3C Web Annotation | Mention (selector + target), Link (motivation linking), Decision (assessing) | W3C Recommendation 23 February 2017; stable, used in reading systems | Adopt later, when mentions need to be exported or exchanged with external tools; the selector model (exact/prefix/suffix) is worth copying into our Mention span format now. |
| DCAT 3 | Mounts and file collections as catalogued datasets, versions | W3C Recommendation 22 August 2024; current | Adopt later, with the Phase C manifest per source. Skip for notes. |
| CodeMeta | Repo-level metadata of a mount: `codeRepository`, `version`, `license`, `programmingLanguage` | Project active: GitHub shows 4.0 as latest (tag date 2026-09-29), 3.1 on 2025-10-13, 3.0 on 2023-07-13; built on schema.org | Adopt later, only to read `codemeta.json` when a mount has one. Not a code-graph vocabulary. |
| SEON | Code and history ontology layers | Academic, 2012 paper; no maintained release found (not verified beyond search) | Skip. Cite as design precedent for core + packs. |
| CodeOntology | Java declarations and calls in RDF | Academic, 2017; parser repo last pushed 2021-10-07; Java only | Skip. Our `code` pack follows graphify's schema (Dart, Rust, Python, TS). |
| OWL-Time | Intervals for valid time | Document is a W3C Candidate Recommendation Draft dated 15 November 2022; the page says not to cite it as other than work in progress; no Recommendation after four years | Skip. Store ISO 8601 timestamps; emit `time:Interval` only if an exporter requires it. |
| FOAF | Person Entity | Specification last dated 14 January 2014; superseded in practice by schema.org Person | Skip. |

### 4.3 "Google open knowledge format"

Most likely: the Google Knowledge Graph Search API response, which is JSON-LD using schema.org types (an `ItemList` of `EntitySearchResult`, each with a `result` of schema.org type such as `Person` and a `resultScore`). Verified on developers.google.com/knowledge-graph on 2026-12-09. The same page says the API is read-only, returns entities rather than a graph, is not suitable for production-critical use, and is being migrated to Cloud Enterprise Knowledge Graph.

Second candidate: Data Commons (datacommons.org), an open Google-backed knowledge graph with REST, Python and Pandas APIs and an MCP server. I could not confirm its data model or license from the docs landing page; "schema.org-based" is from memory, not verified.

Neither is a file format. If the phrase came from the supervisor or a source, ask which. For TyLog both reduce to the same action: emit schema.org JSON-LD for Entities. Verdict: skip as a storage or interchange format; adopt only the schema.org alignment above. Google offers no separate open "knowledge format" that I could find.

### 4.4 Recommended set

Now: PROV-O (mapping and export), schema.org (kind and slot names), Dublin Core (about eight terms), SKOS (aliases, tag hierarchy), Wikidata id slot. Later: Web Annotation (mention selectors), DCAT 3 (source manifests), CodeMeta (repo metadata). Skip: SEON, CodeOntology, OWL-Time, FOAF, Google formats.

Consequences for decision 5: the optional `relations` block needs no external ontology; code relation names come from graphify. HermiT gate (Phase E) applies to TyLog's own TTL, not to the aligned vocabularies.

## Reference list

Standards and project pages (read 2026-12-09):
- W3C. PROV-O: The PROV Ontology. Recommendation, 30 April 2013. https://www.w3.org/TR/prov-o/
- W3C. SKOS Simple Knowledge Organization System Reference. Recommendation, 18 August 2009. https://www.w3.org/TR/skos-reference/
- W3C. Web Annotation Data Model. Recommendation, 23 February 2017. https://www.w3.org/TR/annotation-model/
- W3C. Data Catalog Vocabulary (DCAT) Version 3. Recommendation, 22 August 2024. https://www.w3.org/TR/vocab-dcat-3/
- W3C. Time Ontology in OWL. Candidate Recommendation Draft, 15 November 2022. https://www.w3.org/TR/owl-time/
- schema.org. Releases. https://schema.org/docs/releases.html
- DCMI. DCMI Metadata Terms. https://www.dublincore.org/specifications/dublin-core/dcmi-terms/
- CodeMeta. https://codemeta.github.io/ ; releases https://github.com/codemeta/codemeta/releases (year of the 4.0 tag taken from the GitHub API, 2026-09-29)
- Brickley, Miller. FOAF Vocabulary Specification, 14 January 2014. http://xmlns.com/foaf/spec/
- Google. Knowledge Graph Search API. https://developers.google.com/knowledge-graph
- Google. Data Commons documentation. https://docs.datacommons.org/
- CodeOntology parser repository. https://github.com/codeontology/parser
- Guha, Brickley, Macbeth (2016). Schema.org: evolution of structured data on the web. CACM 59(2). doi:10.1145/2844544

Papers (DOI or arXiv, all resolved 2026-12-09):
- Abdelaziz et al. (2021). doi:10.1145/3460210.3493578 ; arXiv:2002.09440
- Allamanis et al. (2017). arXiv:1711.00740
- Allen (1983). doi:10.1145/182.358434
- Allen, Guinn, Horvitz (1999). doi:10.1109/5254.796083
- Amershi et al. (2019). doi:10.1145/3290605.3300233
- Atzeni, Atzori (2017). doi:10.1007/978-3-319-68204-4_2
- Cai et al. (2022). arXiv:2201.08236
- Cheney, Chiticariu, Tan (2009). doi:10.1561/1900000006
- Du et al. (2024). arXiv:2402.16288
- Fails, Olsen (2003). doi:10.1145/604045.604056
- Freire et al. (2008). doi:10.1109/MCSE.2008.79
- Green, Karvounarakis, Tannen (2007). doi:10.1145/1265530.1265535
- Gutierrez, Hurtado, Vaisman (2007). doi:10.1109/TKDE.2007.34
- Gutierrez et al. (2024), HippoRAG. arXiv:2405.14831
- Heer (2019). doi:10.1073/pnas.1807184115
- Herschel et al. (2017). doi:10.1007/s00778-017-0486-1
- Hoffart et al. (2013). doi:10.1016/j.artint.2012.06.001
- Hu et al. (2025), Memory in the Age of AI Agents. arXiv:2512.13564
- Hu et al. (2025), MemoryAgentBench. arXiv:2507.05257
- Kulesza et al. (2015). doi:10.1145/2678025.2701399
- Kulkarni, Michels (2012). doi:10.1145/2380776.2380786
- Latimer et al. (2025). arXiv:2512.12818
- Liu et al. (2024), CodexGraph. arXiv:2408.03910
- Liu et al. (2024), GraphCoder. arXiv:2406.07003
- Maharana et al. (2024), LoCoMo. arXiv:2402.17753
- Missier, Belhajjame, Cheney (2013). doi:10.1145/2452376.2452478
- Mokhov et al. (2020). doi:10.1017/S0956796820000088
- Moreau (2010). doi:10.1561/1800000010
- Mosqueira-Rey et al. (2022/2023). doi:10.1007/s10462-022-10246-w
- Ouyang et al. (2024), RepoGraph. arXiv:2410.14684
- Packer et al. (2023), MemGPT. arXiv:2310.08560
- Park et al. (2023), Generative Agents. arXiv:2304.03442
- Rasmussen et al. (2025), Zep. arXiv:2501.13956
- Ratner et al. (2017), Snorkel. arXiv:1711.10160
- Sandve et al. (2013). doi:10.1371/journal.pcbi.1003285
- Shinn et al. (2023), Reflexion. arXiv:2303.11366
- Snodgrass, Ahn (1985). doi:10.1145/318898.318921
- Wilkinson et al. (2016). doi:10.1038/sdata.2016.18
- Wu et al. (2024), LongMemEval. arXiv:2410.10813
- Wu et al. (2021), HITL survey. arXiv:2108.00941
- Wu et al. (2025), From Human Memory to AI Memory. arXiv:2504.15965
- Wuersch et al. (2012), SEON. doi:10.1007/s00607-012-0204-1
- Xu et al. (2025), A-MEM. arXiv:2502.12110
- Yamaguchi et al. (2014). doi:10.1109/SP.2014.44
- Zhang et al. (2023), RepoCoder. arXiv:2303.12570
- Zhang et al. (2024), Memory mechanism survey. arXiv:2404.13501
- Zhong et al. (2023), MemoryBank. arXiv:2305.10250

## Not verified
- Venues marked "venue not checked" (for example NeurIPS, ICLR, ACL, UIST acceptances) are from memory.
- All entries read at abstract level only; no benchmark numbers beyond those in the abstracts.
- SEON maintenance status, Data Commons data model and license, year of CodeMeta 4.0, the vendor benchmark dispute, and the existence of any other "Google open knowledge format".
- No source found for human-gated promotion of agent memory; gap, not absence.
