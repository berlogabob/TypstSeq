# Literature step, 2026-11

Every entry below was seen in search results (URL or DOI as listed). Abstract-level reading only unless noted; read the full text before quoting numbers. Decisions: D1 OLT movements are the only loan record, TyLog an input channel. D2 one identity = asset tag plus place code. D3 a DB rule refuses double loans. D5 office redesigned around jobs. D6 typed /loan commands parsed without an LLM. D7 no graph server.

## 1. Provenance and fact lifecycle

- W3C Provenance WG (2013). PROV-O: The PROV Ontology. W3C Recommendation. https://www.w3.org/TR/prov-o/ — supports: `proposed_by` and derivation on every fact (ADR 0002); provenance in append-only logs without a graph server (D7), since PROV-O is only a vocabulary.
- W3C Provenance WG (2013). PROV-DM: The PROV Data Model. W3C Recommendation. https://www.w3.org/TR/prov-dm/ — supports: modelling Source, Item and Decision as entity, activity, agent; also names PROV-CONSTRAINTS for validation.
- Knublauch, Kontokostas (eds.) (2017). Shapes Constraint Language (SHACL). W3C Recommendation. https://www.w3.org/TR/shacl/ — challenges: D7 and D3 only if one assumes a graph store; the supervisor's validation layer is SHACL, ours is Postgres constraints plus typed commands.
- Miles, Bechhofer (eds.) (2009). SKOS Simple Knowledge Organization System Reference. W3C Recommendation. https://www.w3.org/TR/skos-reference/ — supports: aliases and broader/narrower for entity vocabulary (alias / part of); can be exported without a triple store.
- Vrandecic, Krötzsch (2014). Wikidata: A Free Collaborative Knowledgebase. Communications of the ACM 57(10). https://doi.org/10.1145/2629489 — supports: statement status with references (preferred, normal, deprecated) as a working precedent for our proposed/accepted/rejected/obsolete lifecycle.
- Paulheim (2017). Knowledge Graph Refinement: A Survey of Approaches and Evaluation Methods. Semantic Web 8(3). https://doi.org/10.3233/SW-160218 — supports: gold-set precision/recall as the standard way to evaluate correction and completion; coverage metric.
- Zaveri, Rula, Maurino, Pietrobon, Lehmann, Auer (2016). Quality Assessment for Linked Open Data: A Survey. Semantic Web 7(1). https://doi.org/10.3233/SW-150175 — supports: quality dimensions (accuracy, completeness, provenance) behind coverage and precision metrics.
- Hogan et al. (2021). Knowledge Graphs. ACM Computing Surveys 54(4). https://doi.org/10.1145/3447772 — supports: identity and context as separate concerns in a graph (D2); also shows graph model is independent of a graph server (D7).

## 2. Human-in-the-loop entity linking and mixed-initiative interaction

- Settles (2009). Active Learning Literature Survey. University of Wisconsin-Madison CS Technical Report 1648. https://research.cs.wisc.edu/techreports/2009/TR1648.pdf — supports: uncertainty sampling to choose which mentions to show the user; learning-curve evaluation.
- Meduri, Popa, Sen, Sarwat (2020). A Comprehensive Benchmark Framework for Active Learning Methods in Entity Matching. SIGMOD 2020. https://arxiv.org/abs/2003.13114 — supports: quality versus number of labels as the evaluation curve; accept-rate-over-time is the personal-scale analogue.
- Koepcke, Rahm (2010). Frameworks for Entity Matching: A Comparison. Data & Knowledge Engineering 69(2). https://doi.org/10.1016/j.datak.2009.10.003 — supports: gold-set design and the warning that evaluations are hard to compare; challenges: our 100-200 mention gold set is small.
- Wang, Kraska, Franklin, Feng (2012). CrowdER: Crowdsourcing Entity Resolution. PVLDB 5(11). https://arxiv.org/abs/1208.1927 — supports: machine filters obvious pairs, human verifies the rest; cost counted in human judgements.
- Shen, Wang, Han (2015). Entity Linking with a Knowledge Base: Issues, Techniques, and Solutions. IEEE TKDE 27(2). https://doi.org/10.1109/TKDE.2014.2327028 — supports: deterministic resolver stage after mention extraction; standard linking evaluation (precision/recall).
- Amershi, Cakmak, Knox, Kulesza (2014). Power to the People: The Role of Humans in Interactive Machine Learning. AI Magazine 35(4). https://doi.org/10.1609/aimag.v35i4.2513 — supports: Decision log as the feedback channel; users' decisions are noisy and non-stationary, so accept rate is not pure accuracy.
- Mudgal et al. (2018). Deep Learning for Entity Matching: A Design Space Exploration. SIGMOD 2018. https://doi.org/10.1145/3183713.3196926 — challenges: a learned matcher needs many labels; supports a rule-based resolver with a feedback ledger at small scale.

## 3. Natural language to structured commands with deterministic validation

- Berant, Chou, Frostig, Liang (2013). Semantic Parsing on Freebase from Question-Answer Pairs. EMNLP 2013. https://aclanthology.org/D13-1160/ — supports: semantic parsing as a baseline framing; background for D6.
- Shin et al. (2021). Constrained Language Models Yield Few-Shot Semantic Parsers. EMNLP 2021. https://aclanthology.org/2021.emnlp-main.608 — supports: restrict output to a controlled sublanguage that maps to a formal meaning; closest to a typed /loan grammar (D6).
- Willard, Louf (2023). Efficient Guided Generation for Large Language Models. arXiv:2307.09702 (Outlines). https://arxiv.org/abs/2307.09702 — supports: grammar or regex constrained decoding if an LLM is later used; challenges: D6 only in that an LLM path exists.
- Patil et al. (2025). The Berkeley Function Calling Leaderboard (BFCL): From Tool Use to Agentic Evaluation of Large Language Models. ICML 2025, PMLR 267. https://proceedings.mlr.press/v267/patil25a.html — supports: argument-level correctness is measured by AST match; single-turn calls are good, multi-turn and memory are not, so an LLM is not the safe write path for loans.
- Tam et al. (2024). Let Me Speak Freely? A Study on the Impact of Format Restrictions on Performance of Large Language Models. EMNLP 2024 Industry Track. https://aclanthology.org/2024.emnlp-industry.91 — supports: format restriction can hurt reasoning, so keep the LLM as a free-text mention extractor and validate outside it.
- Schick et al. (2023). Toolformer: Language Models Can Teach Themselves to Use Tools. NeurIPS 2023. https://arxiv.org/abs/2302.04761 — challenges: D6 (shows tool calls by LLM are feasible); supports keeping calls behind a typed registry with checks.

## 4. Lab and equipment inventory, ledgers and record accuracy

- DeHoratius, Raman (2008). Inventory Record Inaccuracy: An Empirical Analysis. Management Science 54(4). https://doi.org/10.1287/mnsc.1070.0789 — supports: counted-share of places and audits as the lever against record error; a reported 65% of records inaccurate at one retailer (secondary report, verify).
- Kang, Gershwin (2005). Information Inaccuracy in Inventory Systems: Stock Loss and Stockout. IIE Transactions 37. https://dspace.mit.edu/handle/1721.1/36193 — supports: unrecorded loss (not logged movements) causes inaccuracy; argues for D1 and one identity (D2). Year differs by source (2003 or 2005).
- Panko (1998, rev. 2008). What We Know About Spreadsheet Errors. Journal of End User Computing 10(2). https://doi.org/10.4018/joeuc.1998040102 — supports: spreadsheet loan lists carry high error rates; baseline for the per-source silo.
- Helland (2015). Immutability Changes Everything. CIDR 2015 (also CACM 59(1), 2016). https://ceres.cs.umd.edu/818/papers/immutability.pdf — supports: append-only log as the truth and derived views on top (D1, append-only movements).
- Overeem, Spoor, Jansen, Brinkkemper (2021). An Empirical Characterization of Event Sourced Systems and Their Schema Evolution: Lessons from Industry. Journal of Systems and Software 178. https://doi.org/10.1016/j.jss.2021.110970 — challenges: append-only ledgers; reports schema evolution, learning curve and projection rebuilds as costs.
- Kotecha et al. (2025). Digital Twins in Engineering and Design Education: A Systematized Review. ASEE Annual Conference. https://peer.asee.org/digital-twins-in-engineering-and-design-education-a-systematized-review — supports: OpenLabTwin framing; the review says larger-scale evaluations are still needed, so a single-lab study is a small addition. (Page returned 403 on 2026-11-17: authors and venue unverified, check before citing.)

## 5. Attention, interruption, triage and PIM

- Whittaker, Sidner (1996). Email Overload: Exploring Personal Information Management of Email. CHI 1996. https://doi.org/10.1145/238386.238530 — supports: inbox as to-do list; triage cost and lost items; ignore rate and decision latency.
- Mark, Gudith, Klocke (2008). The Cost of Interrupted Work: More Speed and Stress. CHI 2008. https://www.ics.uci.edu/~gmark/chi08-mark.pdf — supports: interruptions have a stress cost, justifying attention as the scarce resource and a low taps/seconds-per-job target (D5).
- Iqbal, Horvitz (2010). Notifications and Awareness: A Field Study of Alert Usage and Preferences. CSCW 2010. https://www.erichorvitz.com/shamsi_iqbal-eric_horvitz_cscw_2010.pdf — supports: users value awareness but find alerts distracting; ignoring is informative (ignore rate).
- Pielot, Church, de Oliveira (2014). An In-Situ Study of Mobile Phone Notifications. MobileHCI 2014. https://doi.org/10.1145/2628363.2628364 — supports: notification volume measured in the field; baseline for counting shown versus acted.
- Mehrotra, Hendley, Musolesi (2016). PrefMiner: Mining User's Preferences for Intelligent Mobile Notification Management. UbiComp 2016. https://doi.org/10.1145/2971648.2971747 — supports: learn from dismiss/accept behaviour; reported dismissal prediction precision above 91% with title and location features; precedent for improvement from the Decision log.
- Bergman, Beyth-Marom, Nachmias (2006). The Project Fragmentation Problem in Personal Information Management. CHI 2006. https://doi.org/10.1145/1124772.1124813 — supports: per-format silos fragment one project; the core claim for one Item model across sources.
- Jones (2008). Keeping Found Things Found: The Study and Practice of Personal Information Management. Morgan Kaufmann. https://www.elsevier.com/books/catalog/isbn/9780123708663 — supports: finding, re-finding and keeping as PIM activities; framework for coverage and re-finding.
- Bergman, Whittaker (2016). The Science of Managing Our Digital Stuff. MIT Press. https://academic.oup.com/mit-press-scholarship-online/book/22884 — supports: integrated versus separated personal collections; design for how people actually organize.

## 6. Small-scale evidence: graph, RDF, relational

- Angles, Gutierrez (2008). Survey of Graph Database Models. ACM Computing Surveys 40(1). https://doi.org/10.1145/1322432.1322433 — supports: graph is a data model, not a product; a file index can hold one (D7).
- Sahu, Mhedhbi, Salihoglu, Lin, Özsu (2020). The Ubiquity of Large Graphs and Surprising Challenges of Graph Processing: Extended Survey. The VLDB Journal 29. https://doi.org/10.1007/s00778-019-00548-x — supports: relational databases still play an important role in managing graphs in practice (D7); but the study stresses large graphs, so it is weak evidence for a small single lab.
- Hartig (2017). RDF* and SPARQL*: An Alternative Approach to Annotate Statements in RDF. ISWC 2017 Posters. https://ceur-ws.org/Vol-1963/paper593.pdf — challenges: D7 on one point; plain RDF needs four triples to reify a statement, so per-fact provenance is costly in RDF, easier in property graph or row form.
- Hartig, Thompson (2014). Foundations of an Alternative Approach to Reification in RDF. arXiv:1406.3399. https://arxiv.org/abs/1406.3399 — challenges: RDF for statement-level provenance; supports choosing rows with status columns for fact status.

## 7. Conceptual modelling and graph visualisation (added 2026-11-28)

Not from the search step. Named from memory for the [graph atlas note](2026-11-28-graph-atlas.typ). On 2026-11-28 every reference with a DOI was checked against Crossref (title, year, venue match); content not read yet.

- Chen (1976). The Entity-Relationship Model: Toward a Unified View of Data. ACM TODS 1(1). https://doi.org/10.1145/320434.320440 — supports: entities, relationships and attributes as the conceptual level.
- Tsichritzis, Klug (eds.) (1978). The ANSI/X3/SPARC DBMS Framework. Information Systems 3(3). https://doi.org/10.1016/0306-4379(78)90001-7 — supports: a conceptual schema independent of storage; one model, several views.
- Shneiderman (1996). The Eyes Have It: A Task by Data Type Taxonomy for Information Visualizations. IEEE Symposium on Visual Languages. https://doi.org/10.1109/VL.1996.545307 — supports: overview, zoom and filter, detail as the order of the maps.
- Munzner (2014). Visualization Analysis and Design. CRC Press. https://doi.org/10.1201/b17511 — supports: separate data, task and encoding; basis for map, lens and filter.
- Fruchterman, Reingold (1991). Graph Drawing by Force-directed Placement. Software: Practice and Experience 21(11). https://doi.org/10.1002/spe.4380211102 — supports: the layout used by Network, Topics and Neighbourhood.
- Balzer, Deussen (2005). Voronoi Treemaps. IEEE InfoVis. https://doi.org/10.1109/INFVIS.2005.1532128 — supports: the Territory map.
- Raghavan, Albert, Kumara (2007). Near Linear Time Algorithm to Detect Community Structures in Large-scale Networks. Physical Review E 76. https://doi.org/10.1103/PhysRevE.76.036106 — supports: label propagation for topics.
- von Landesberger et al. (2011). Visual Analysis of Large Graphs: State-of-the-Art and Future Research Challenges. Computer Graphics Forum 30(6). https://doi.org/10.1111/j.1467-8659.2011.01898.x — supports: limits of node-link drawings; why Network is capped.
- CCSDS (2012). Reference Model for an Open Archival Information System (OAIS). CCSDS 650.0-M-2, ISO 14721 — supports: archive as ingest, keep, record provenance.
- Bush (1945). As We May Think. The Atlantic Monthly — supports: a named trail through one's own material; the anthology.

## 8. Memory (added 2026-11-28)

Same status as section 7: references checked on 2026-11-28 (Crossref; Sumers on arXiv; Tulving's 1972 chapter has no DOI), content not read yet.

- Tulving (1972). Episodic and Semantic Memory. In Tulving, Donaldson (eds.), Organization of Memory, pp. 381-403. Academic Press (no DOI) — supports: Items and decisions as episodes; entities and links as knowledge.
- Baddeley, Hitch (1974). Working Memory. Psychology of Learning and Motivation 8. https://doi.org/10.1016/S0079-7421(08)60452-1 — supports: Today and Neighbourhood as what is in view.
- McClelland, McNaughton, O'Reilly (1995). Why There Are Complementary Learning Systems in the Hippocampus and Neocortex. Psychological Review 102(3). https://doi.org/10.1037/0033-295X.102.3.419 — supports: consolidation; the daily cluster step and ledger learning.
- Squire (2004). Memory Systems of the Brain: A Brief History and Current Perspective. Neurobiology of Learning and Memory 82(3). https://doi.org/10.1016/j.nlm.2004.06.005 — supports: procedural memory; the auto rule and typed commands.
- Sumers, Yao, Narasimhan, Griffiths (2024). Cognitive Architectures for Language Agents. TMLR (arXiv 2023-09-05, venue not checked). https://arxiv.org/abs/2309.02427 — supports: the same four stores in language agents; ours differ in that the human approves each consolidation.

## 9. Knowledge graph as an atlas: supervisor links (added 2026-11-28)

Sent by the supervisor on 2026-11-26. PDFs are in the thesis folder (`articles/`). Read on 2026-11-28: abstract, introduction and the usage or conclusion sections; not the full methods. Check the passage again before quoting.

- Bueckle, Herr, Hardi, Quardokus, Musen, Börner (2025). Construction, Deployment, and Usage of the Human Reference Atlas Knowledge Graph. Scientific Data 12:1100. https://doi.org/10.1038/s41597-025-05183-6 — supports: an atlas is a knowledge graph that integrates data from many sources under one ontology (the Common Coordinate Framework) so it can be explored across scales; the ontology "is not an atlas itself", only the framework for building one; applications and an Exploration User Interface read the graph as their backend. Challenges: scale and stack (10 million nodes, RDF, SPARQL), where ours is a file index for one person.
- Venkataramanan, Tripathy, Kumar, Serebryakov, Justine, Shah, Bhattacharya, Foltin, Faraboschi, Roy, Sheth (2025). Constructing a metadata knowledge graph as an atlas for demystifying AI pipeline optimization. Frontiers in Big Data 7:1476506. https://doi.org/10.3389/fdata.2024.1476506 — supports: a Common Metadata Ontology unifies the terms and formats of several sources into one graph that "serves as an atlas for navigating" a field; search and recommendation are evaluated on the graph (R@1), a precedent for measuring a graph by a downstream task; recommendations keep the source of each pipeline.
- Giacomini, Bardi, Buzzoni, Daquino, Del Gratta, Del Grosso, Fischer, Martignano, Rosselli Del Turco, Rubin, Tomasi (2025). ATLAS: Towards a Knowledge Graph of International Scholarly Research on the Italian Digital Cultural Heritage. IRCDL 2025, CEUR-WS Vol-3937. https://ceur-ws.org/Vol-3937/paper4.pdf — supports: one ontology plus a knowledge graph as a unified framework for aggregating heterogeneous outputs; the graph is filled semi-automatically from unstructured and semi-structured sources through a data-entry platform, with people curating. ATLAS is a project name here, not a defined term.
- Background only, not for citing as evidence: Idehen (2020), Linked Data, Ontology, and Knowledge Graph Explainer, OpenLink community post; Winks (2026), Knowledge Graph vs Graph Database, Atlan vendor blog (a graph database is storage, a knowledge graph adds a semantic layer; agrees with D7).

## Gaps

- Graph visualisation and memory (sections 7 and 8): nothing read yet. "Atlas" is covered by section 9. "Anthology", "memory layer" and "conceptual data model" are the supervisor's terms; none of his five links uses them, so ask him which source he means. No source found on an "anthology" reading of a personal knowledge graph. The ScienceDirect topic page on conceptual data models returned 403 on 2026-11-28.

- Small-scale performance of Postgres versus Neo4j versus an RDF store for a single lab: I found only blog, student and conference-paper benchmarks whose titles or authors I could not confirm, so none are listed. Needs a targeted ACM or IEEE search.
- Lab and makerspace equipment loan systems: no peer-reviewed comparison of loan-tracking systems. A Tufts dissertation on an IoT makerspace equipment system and an MDPI chemical-warehouse paper exist, but I could not confirm author, title or venue details, so they are left out.
- Event sourcing versus CRUD for inventory accuracy: no direct empirical comparison; only Overeem et al. on practice, plus practitioner blogs (excluded).
- Digital twins in laboratory (not classroom) settings: the evidence base is small and recent; only one review is listed.
- Fact status workflow in knowledge-graph curation (extracted, pending, validated, contested, rejected): Wikidata ranks are the only solid precedent found; no peer-reviewed study of a contested status.
- Accept-rate-over-time as a metric for a personal assistant: PrefMiner is the closest; no paper found that reports it for linking.
- Integrated versus siloed PIM with a measured effect size: Bergman et al. 2006 is qualitative; no controlled comparison found.
- Not read in full: all entries were read at abstract or search-snippet level.
