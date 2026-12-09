# Blind spots 3, 4, 12: trace recovery, call-graph soundness, community detection

Date: 2026-12-09. Feeds `docs/plans/2026-12-09-tylog-agent-memo/README.md` (decisions 4 and 9, the Topics map) and `docs/research/2026-12-09-code-atlas-tools.md`.

Method: primary papers only (journal, conference, arXiv). Every DOI was checked against the Crossref API (title, year, first author) and every arXiv id against the arXiv API on 2026-12-09. A number appears only where I read it on the abstract page, in a paper PDF, or in a search snippet of the primary page; the tag says which. "Abstract not read" means the paper is listed for the claim in its title and Crossref record only. Items I could not verify are marked UNVERIFIED in the reference list. Reference numbers are in [brackets].

## Topic 3. Note-to-code linking as traceability link recovery (TLR)

Framing: a note sentence that mentions a function, file or module is a trace link from a natural-language artifact to a code artifact. The field has 20+ years of methods and one evaluation protocol: rank candidates per source artifact, then report precision, recall, F1/F2 at a cut-off, plus mean average precision (MAP) over the ranking.

### Classic IR methods
- [1] Antoniol et al. 2002: probabilistic and vector-space IR recover links between code and documentation (manuals, requirements). Founding paper; abstract not read, no numbers taken.
- [2] Marcus and Maletic 2003: latent semantic indexing (LSI) for documentation-to-source links; abstract not read.
- [3] Hayes, Dekhtyar, Sundaram 2006: compares candidate-link generation methods and analyst workflows with precision/recall; abstract not read.
- [4] Oliveto et al. 2010: LSI, LDA, VSM and JS-divergence recover essentially equivalent link sets; title only, abstract not read.
- [5] Gethers et al. 2011: combining orthogonal IR methods improves recovery; abstract not read.
- [6] Borg, Runeson, Ardo 2014: systematic mapping of IR traceability work; abstract not read. Use it for how results are reported across studies.
- [7] Gotel et al. 2012 (grand challenge v1.0), [8] Cleland-Huang et al. 2014 (trends and future directions), [9] Antoniol et al. 2017 (arXiv, "the next ten years"). Only [9] was read: its abstract says breakout groups stressed creating and sharing traceability datasets and benchmarks. [7] and [8] abstracts not read.

### Evaluation protocols and datasets
- CoEST (Center of Excellence for Software and Systems Traceability) gathered the standard sets: SMOS (education, Italian text and identifiers), eTour (tourism), iTrust (healthcare); Dronology (aerospace) is added in [10]. Source: the dataset description in the LiSSA paper [10] (read, PDF). I did not retrieve the CoEST site itself.
- Metrics used in [10]: precision, recall, F1, and F2 (recall-weighted) for semi-automatic use; [11] uses MAP. The F2 choice encodes "analyst vets the list", which is TyLog's Incoming flow.
- [12] Cuddeback, Dekhtyar, Hayes 2010: study of human analysts vetting candidate links (the vetting step is where recall is lost or errors are added); abstract not read.
- [13] Hripcsak and Rothschild 2005: where negatives are not enumerable (true for link candidates), kappa is unsuitable; the average F-measure between two annotators equals their average positive specific agreement, and kappa approaches it as negatives grow. (Read on Europe PMC abstract.)

### Deep-learning and LLM trace recovery, 2017-2026
- [14] Guo, Cheng, Cleland-Huang 2017: RNN (word embeddings) for requirements-to-design links; abstract not read.
- [11] Lin et al. 2021 (T-BERT): pre-trained BERT with a three-step transfer strategy; best model beats a VSM baseline by 60.31% on average MAP over three open-source projects; Siamese variant is nearly as accurate at far lower run time; an RNN baseline failed for lack of training data. (arXiv abstract.)
- [15] Lin et al. 2022 (transfer from open-world data): says IR solutions "have failed to deliver the accuracy needed for full adoption in industrial projects" and that deep models are limited by training-data size. (arXiv abstract.)
- [16] Hey et al. 2021 (FTLR): word-embedding Word Mover's Distance on fine-grained requirement-to-method similarities with a majority vote; per a search snippet of the author's dissertation, F1 up to 55.5% and MAP 59.6%. Number second-hand; abstract itself not read.
- [17] Rodriguez, Dearstyne, Cleland-Huang 2023: prompt engineering for LLM link prediction; improves zero-shot ranking after prompt refinement; no numbers in abstract.
- [10] Fuchss et al. 2025 (LiSSA, retrieval-augmented LLM classification). Read in full. Best-tuned VSM/LSI baselines on requirement-to-code: F1 0.42 SMOS, 0.45-0.48 eTour, 0.22-0.25 iTrust, 0.13-0.16 on Dronology (recall only 0.07-0.11 there). LLM classification (GPT-4o, top-20 retrieval) reaches about 0.29-0.53 F1 on those sets, and the paper states it "outperforms" FTLR/COMET but still "requires further research to be applicable in practice". Retrieval is the ceiling: on the two largest architecture-documentation projects the best retrieval-only top-40 recall is 0.027 (JabRef) and 0.061 (TEAMMATES), and weighted-average F1 falls to 0.081 once they are included.
- [18] Zou et al. 2025: textual similarity is "limited by the semantic gap" for NL-to-code links; adding auxiliary strategies (edge types in a heterogeneous graph; extra inputs to Gemini 2.5 Pro) lifts average F1 by 3.68% and 8.84% over a graph-transformer SOTA on 12 projects. (arXiv abstract; absolute F1 not on the page.)
- [19] Gao et al. 2023 (TRIAD): transitive links through intermediate artifacts help when source and target vocabularies differ; abstract not read for numbers.

### Entity linking: mention to entity
- [20] Mihalcea and Csomai 2007 (Wikify!) and [21] Milne and Witten 2008 (learning to link with Wikipedia): the original Wikification pair. Abstracts not read; no numbers taken.
- [22] Wu et al. 2020 (BLINK): bi-encoder candidate retrieval then cross-encoder re-rank, each entity defined only by a short description; the first stage is fast. State of the art on zero-shot benchmarks by 6 points absolute (arXiv abstract). Same shape as LiSSA's retrieve-then-classify.
- [23] Ayoola et al. 2022 (ReFinED): one pass for mention detection, entity typing and disambiguation; more than 60 times faster than competitors, +3.7 F1 on average over prior SOTA; uses entity types and descriptions. (arXiv abstract.)

### Entity linking to code identifiers (the closest prior art for TyLog)
- [24] Dagenais and Robillard 2012 (RecoDoc): links code-like terms in docs and forum posts to API elements. Average precision and recall both 96% (95%+ per system on four systems, 3,720 manually inspected terms; the worst cell is Hibernate docs at 89% precision). It used the authors' own 90% threshold for fully automatic use, which they call arbitrary. Signals that mattered, from the paper text: (1) is the term code-like (camel case, parentheses, formatting), (2) a cascade of context filters that find the declaring type nearby (same sentence, same section, same document) and stop at the first hit, (3) ranking leftovers by how abstract the declaring type is. Read in full (PDF).
- [25] Bacchelli, Lanza, Robbes 2010: benchmark of e-mails manually annotated with their source-code targets, six systems, comparing regex-lightweight to full IR links; abstract read, numbers not on the page.
- [26] Rigby and Robillard 2013: find essential code elements in informal text; abstract not read.
- [27] Treude and Robillard 2016: augment API docs with Stack Overflow insights; abstract not read.
- [28] Uddin et al. 2017 (ANACE) and [29] Huo et al. 2022 (ARCLIN): resolve API mentions in forum posts; name overloading is the central difficulty; abstract-level only, numbers not taken. A search snippet quoted a wikifier study on 500 Stack Overflow posts with per-tool precision 13-82% across recall thresholds 60-5% and a whitelist filter that raised precision; I could not locate the primary paper, so it is not used.
- [30] Tabassum et al. 2020: NER corpus of 15,372 sentences with 20 entity types for code and software entities in Stack Overflow; in-domain BERT adds +10 F1 over off-the-shelf BERT; SoftNER reaches 79.10 F1 (arXiv abstract). Mention detection alone is a ~0.8 F1 task before linking.

### Answer: what precision and recall, which signals
- Explicit mentions (backticked identifier, path, camel case, with a repo and file in scope): 90-96% precision and recall is demonstrated, on Java API docs [24]. Nothing for notes yet; this is the only regime with that evidence.
- Implicit prose-to-code links on standard sets: F1 about 0.2-0.55 with IR or LLM classifiers [10][16]; recall can fall to 0.07-0.11 [10]. MAP gains of 60% over VSM from fine-tuned BERT [11] are relative, not absolute.
- Ranked by evidence, the signals that matter: (1) code-likeness plus exact identifier match, (2) scope context (declaring type, same file, same module, same repo), (3) lexical IR over split identifiers and comments, (4) embeddings or an LLM re-ranker over a retrieved shortlist [10][22], (5) transitive and structural evidence [18][19]. Retrieval recall bounds everything downstream [10].

## Topic 4. Is graphify a valid reference? Call-graph soundness and ground truth

Finding: a static call graph for a dynamic language is neither sound nor complete, so agreement with graphify is a consistency measure, not accuracy. The AST-derived structural edges (defines, contains, imports) are different: they are syntactic.

### Soundness and precision studies
- [31] Livshits et al. 2015, "In defense of soundiness": real analyses ignore reflection, dynamic loading and similar features and are "soundy" at best; abstract not read, claim from title and the literature using it.
- [32] Reif et al. 2019 (Judge): a toolchain and test suite that profiles which soundness-relevant language features (reflection, dynamic proxies, serialization, etc.) each call-graph builder (Soot, WALA, DOOP, OPAL) supports; those features are frequent in real code and support differs vastly between frameworks, so comparing graphs from different tools can mislead. (Search snippet of the primary page.) Java; no dynamic-language numbers.
- [33] Sui et al. 2020: on 31 real Java programs with test-execution traces as ground truth, median recall 0.884; built-in tests expose dynamic behaviour better than generated ones; extra precision did not help recall. (Search snippet of the ICSE page.) A snippet of a later ISSTA 2024 paper warns that a low-coverage dynamic baseline understates recall; I did not read that paper.
- [34] Salis et al. 2021 (PyCG): static Python call graphs by assignment relations; precision about 99.2%, recall about 69.9% on its micro- and macro-benchmarks, 0.38 s per 1k LOC; micro-benchmark is hand-written. (arXiv abstract.)
- [35] Antal et al. 2018: five JavaScript call-graph builders on 26 SunSpider programs and 6 Node.js modules; ACG found more than 90% of the union of true edges and above 99% precision on a manual evaluation of 348 edges; TAJS 98% precision, ACG plus TAJS cover 99%. Recall here is against the union of all tools' true edges, i.e. relative recall. (Search snippets of the primary page and arXiv; the 2018 figures may differ slightly from the 2024 repost.)
- [36] Nielsen et al. 2021 and [37] Feldthaus et al. 2013: modular and approximate call graphs for JavaScript; abstracts not read.
- [38] Venkatesh et al. 2024: on Python and JavaScript, PyCG and Jelly "consistently outperform" 24 LLMs on call-graph generation; LLMs struggle with completeness and soundness. (arXiv abstract.) Do not use an LLM as a call-graph oracle.
- Tree-sitter and heuristic name resolution accuracy: I found no primary evaluation. Search returned only tool docs (a "tags" tier with no cross-file type resolution that returns ranked candidates, and a scope-tree resolver whose accuracy claim is self-reported). [39] Vogel et al. 2026 (Codebase-Memory) measures end answer quality (83% against 92% for file exploration), not edge accuracy (arXiv abstract). Treat tree-sitter `calls` edges as unmeasured.

### Building a small hand-labelled ground truth
No paper gives a recipe for exactly this; the following combines what the sources above do, and the sample sizes are my arithmetic (normal approximation, use Wilson intervals for cells under ~30).
- Sample, do not label everything. Precision: n = 1.96^2 * p(1-p) / d^2 gives 139 edges for p = 0.9, d = 0.05, per stratum. Recall: 81 gold edges for p = 0.7, d = 0.10. Strata: language x relation x confidence (EXTRACTED vs INFERRED). Cells of ~30 edges give only a wide interval; say so in the report.
- Precision: draw random edges from the tool output (graphify and ours separately) and label correct, wrong or unknowable. Recall: take edges from a source independent of both tools. Options with precedent: observed dynamic edges from running the repo's tests with a tracer [33]; edges in the union of several tools' outputs (pooling, relative recall) [35]; hand-written micro-benchmarks for language features [34][32]. State which one, because each biases recall differently (dynamic coverage understates; pooling overstates).
- Two annotators: the human and either the same human re-labelling a week later or a second reader. Use the F-measure / positive specific agreement between annotators as the main agreement figure because negatives (non-edges) are not enumerable [13]; report Cohen's kappa [40] only on the sampled correct/incorrect decision where both labels exist. Landis and Koch's verbal bands [41] are conventions; Artstein and Poesio [42] explain why kappa thresholds are not universal. (All three read by title and Crossref record; [13] read as abstract.)
- Rankings of systems are usually stable under annotator disagreement in IR evaluation [43] (title and record only); disagreement matters more for absolute numbers than for tool comparisons.
- Agreement of the human with analysts' vetting behaviour: analysts both miss true links and add false ones [12].

## Topic 12. Community detection: stability and meaning

### Algorithms and limits
- [44] Blondel et al. 2008 (Louvain), [45] Traag, Waltman, van Eck 2019 (Leiden). Louvain can return badly connected communities; in the authors' experiments up to 25% of communities were badly connected and up to 16% disconnected. Leiden guarantees connected communities, converges when iterated to a partition whose community subsets are locally optimal, and is faster. (Abstract read.) graphify falls back to Louvain without the `leiden` extra and "switching reshuffles ids" per the atlas report, so the fallback is a quality loss, not a cosmetic one.
- [46] Fortunato and Barthelemy 2007: modularity optimisation can miss modules smaller than a scale that depends on the total network size and inter-module links, even when the modules are unambiguous; a check of the modules obtained is necessary. (Abstract read.)
- [47] Reichardt and Bornholdt 2006: a resolution parameter in a statistical-mechanics formulation of modularity; abstract not read.
- [48] Lancichinetti and Fortunato 2011 (arXiv): multiresolution modularity cannot fix the resolution limit: low resolution merges small subgraphs, high resolution splits large ones, and no setting avoids both on benchmarks with uneven cluster sizes. (arXiv abstract.) A fixed resolution is therefore not a cure for a repo atlas where a big module and a tiny helper coexist.
- [49] Good, de Montjoye, Clauset 2010: modularity has an extremely degenerate landscape of near-optimal partitions; abstract not read.

### Stability and consensus
- [50] Karrer, Levina, Newman 2008: robustness of community structure under perturbation of the network; abstract not read.
- [51] Lancichinetti and Fortunato 2012: consensus clustering over many runs of a stochastic algorithm produces a stable summary partition; abstract not read.
- [52] Lancichinetti and Fortunato 2009: comparative analysis of community-detection algorithms on benchmark graphs; abstract not read.
- [53] Meila 2007: variation of information, a metric for comparing two clusterings; abstract not read.
- Software clustering stability across versions: [54] Tzerpos and Holt 2000 define stability and test it on several algorithms; [55] Wu, Hassan, Holt 2005 compare six algorithms over successive versions of five open-source systems on stability, authoritativeness and cluster-size extremity; [56] Beck and Diehl 2012 study the effect of software evolution on clustering. Numbers not on the pages I read; find them in the papers before setting a gate.

### Evaluation on software graphs
- [57] Mancoridis et al. 1998 and [58] Mitchell and Mancoridis 2006 (Bunch): clustering by maximising a modularity-like quality measure on the module dependency graph; abstracts not read.
- [59] Tzerpos and Holt 1999 (MoJo) and [60] Wen and Tzerpos 2004 (MoJoFM): distance and effectiveness measures between a recovered decomposition and a reference one; abstracts not read.
- [61] Andritsos and Tzerpos 2005 (LIMBO, information-theoretic clustering) and [62] Anquetil and Lethbridge 1999 (clustering experiments for remodularisation); abstracts not read.
- [63] Garcia et al. 2013 (comparative analysis of architecture recovery): against hand-recovered ground-truth architectures, two techniques (ACDC and ARC) beat the rest but even the best had "surprisingly low" accuracy. (Search snippet of the abstract.) [64] Lutellier et al. 2018 extended this with accurate dependencies; per a snippet only ACDC consistently beat k-means; abstract not read.
- [65] Peel, Larremore, Clauset 2017: there is no single ground truth for communities, metadata is not ground truth, and a no-free-lunch theorem says no algorithm is optimal across tasks. (Europe PMC abstract.) So the directory tree is a weak reference, not the answer key.
- [66] Kuhn, Ducasse, Girba 2007: semantic clustering of identifiers and comments to find topics in code; abstract not read.

### Naming clusters with LLMs
- [67] Pham et al. 2024 (TopicGPT): prompt-based topics with natural-language labels and descriptions; harmonic mean purity 0.74 against human-annotated Wikipedia topics versus 0.64 for the strongest baseline. (arXiv abstract.)
- [68] Wang et al. 2023 (GoalEx): clusters with free-form explanations that state which items should and should not belong; the explanation is itself checkable. (arXiv abstract.)
- [69] Viswanathan et al. 2023: LLMs improve clustering before and during clustering; post-correction results are separate; abstract truncated in my read.
- [70] Edge et al. 2024 (GraphRAG): pre-generates LLM summaries for groups of closely related entities; the abstract reports "substantial improvements" in comprehensiveness and diversity without numbers; Leiden is not mentioned on the abstract page.
- No source evaluates LLM names for software-module clusters specifically.

## Effect on the memo

### Decision 4 (extractors), the note-to-symbol edge
- ADD: two resolution regimes with different rules.
  - Explicit mentions (backticked identifier, `path/file.ext`, qualified name) resolve by exact name, then a context cascade (same file, same module, same repo mount) in the order of [24]. Auto-apply only above a measured precision gate; [24] used 90/90 and called it arbitrary. Keep 0.90 precision as the starting target, measured on our gold set, not assumed.
  - Prose mentions ("the sync conflict code") are suggestions in Incoming only, never auto. Literature F1 is 0.2-0.55 and recall can be 0.07-0.11 [10]; set no auto target.
- ADD: resolution is scoped before ranking. LiSSA recall collapses on large repos (0.027 / 0.061 at top-40) [10]; restrict candidates to one mount or community before lexical or LLM ranking, matching "atlas opens scoped to one repo".
- ADD: candidate generation order: exact identifier -> context cascade -> lexical over split identifiers -> embeddings shortlist -> optional LLM classify [10][22][24]. Record which step produced each edge (extends the confidence field with a `signal` value).
- KEEP: edge carries a score and a human Decision. Add that Incoming reads as an analyst vetting step [12]; F2 (recall-weighted) is the right headline for that mode [10].
- KEEP: "extractor score, not probability"; nothing in the literature calibrates these scores.
- CHANGE: Louvain fallback. Pin Leiden; if the Leiden library is missing, fail or mark the run `degraded`, never fall back silently [45].
- CHANGE: record the resolution parameter, seed and library version in the run record, and also a stability summary (below).
- ADD: for communities, label by member content with LLM, but store model, prompt hash and the member list in the name's provenance; a name is a derived value, never an identity. Prefer a name plus a short checkable description over a bare label [68].

### Decision 9 (gates)
- CHANGE: the parity gate is a consistency check, not a correctness gate. Rename it "parity with graphify" and add a correctness gate:
  - hand-labelled precision sample, at least 139 edges per language x relation stratum for +/-0.05 at p = 0.9 (my arithmetic); fewer edges means a wider reported interval, stated in the report;
  - recall against an independent source: test-run traces for Python/Dart/Rust where tests exist [33], hand-written micro-benchmark for language features [34][32], union-of-tools only as a labelled relative recall [35];
  - two-pass annotation with positive specific agreement reported [13], kappa only on the sampled correct/incorrect decision.
- CHANGE: the 0.80 calls/references recall target is unmeasured and may be unreachable for dynamic languages. Evidence: PyCG recall about 0.70 at 0.99 precision on Python [34]; median 0.884 on Java with dynamic ground truth [33]; ACG above 0.90 relative recall on JS [35]. Keep 0.95 recall for defines/imports/contains (syntactic, no resolution needed). For calls in Python/JS, gate on precision first and report recall as a measurement; do not fix a recall target before the first run. Also, a tree-sitter name resolver has no published accuracy; our run is the first number.
- ADD: gate for the note-to-symbol link: gold set of notes with hand-linked targets (protocol: precision, recall, F1, F2, MAP at k, per regime) [10][11].
- ADD: community stability gate: run the pinned algorithm with 20 seeds and compare partitions with VI [53] (and NMI as a sanity check), and compare adjacent commits with the same measure [54][56]. The literature gives no threshold; set it after the first measurement. Optionally publish a consensus partition [51] so names do not flip between runs.
- KEEP: rebuild determinism (same hash twice) as a separate gate; determinism does not imply meaning [65].
- KEEP: first-run check that graphify output is byte-identical across runs on one commit (from "Still open").
- ADD: record `leiden` vs `louvain` as the algorithm in the run record and refuse parity comparison across algorithms.

### Topics map / Views
- ADD: show size and a "weakly connected" flag for communities; the resolution limit means small real modules get absorbed [46][48].
- ADD: communities are labelled "derived grouping", with no claim that they match architecture; against hand-recovered architectures even the best technique is accurate only to a modest degree [63].
- KEEP: opens scoped to one repo or community; no whole-graph hairball.

## Still unknown
- Whether note-to-code linking on personal notes behaves like requirement-to-code or like API-mentions-in-docs; no paper studies notes. Needs our own gold set.
- Accuracy of tree-sitter heuristic name resolution per language: no primary evaluation found.
- Numbers for Antoniol 2002, Marcus 2003, Hayes 2006, Oliveto 2010, Guo 2017, Moran 2020, Garcia 2013, the Tzerpos/Holt, Wu, and Beck/Diehl stability studies, Lancichinetti consensus clustering: abstracts or full texts not read here; fetch before quoting.
- Whether graphify's own Leiden run is seeded and whether graphify output is byte-identical across runs.
- A stability threshold for communities that counts as acceptable: none in the sources.
- Whether LLM-named software clusters are judged correct by developers: no study found.
- Whether an LLM labeller is a valid second annotator for the call-graph gold set: untested; do not assume.
- Wikification and entity-linking accuracy on code-heavy personal text; BLINK and ReFinED were evaluated on encyclopedic corpora only.

## References

Only the first author, title and year were checked; co-author lists beyond the first are given from memory and shortened to "et al." where unsure.

Status: V = DOI or arXiv id checked on 2026-12-09 against Crossref or the arXiv API (title, year, first author agree). U = UNVERIFIED.

1. Antoniol, Canfora, Casazza, De Lucia, Merlo. Recovering traceability links between code and documentation. IEEE TSE 28(10), 2002. doi:10.1109/TSE.2002.1041053. V
2. Marcus, Maletic. Recovering documentation-to-source-code traceability links using latent semantic indexing. ICSE 2003. doi:10.1109/ICSE.2003.1201194. V
3. Hayes, Dekhtyar, Sundaram. Advancing candidate link generation for requirements tracing: the study of methods. IEEE TSE 32(1), 2006. doi:10.1109/TSE.2006.3. V
4. Oliveto, Gethers, Poshyvanyk, De Lucia. On the equivalence of information retrieval methods for automated traceability link recovery. ICPC 2010. doi:10.1109/ICPC.2010.20. V
5. Gethers, Oliveto, Poshyvanyk, De Lucia. On integrating orthogonal information retrieval methods to improve traceability recovery. ICSM 2011. doi:10.1109/ICSM.2011.6080780. V
6. Borg, Runeson, Ardo. Recovering from a decade: a systematic mapping of information retrieval approaches to software traceability. EMSE 2014 (online 2013). doi:10.1007/s10664-013-9255-y. V
7. Gotel et al. The grand challenge of traceability (v1.0). In Software and Systems Traceability, Springer, 2012 (Crossref 2011). doi:10.1007/978-1-4471-2239-5_16. V
8. Cleland-Huang, Gotel, Huffman Hayes, Maeder, Zisman. Software traceability: trends and future directions. FOSE 2014. doi:10.1145/2593882.2593891. V
9. Antoniol, Cleland-Huang, Huffman Hayes, Vierhauser (eds.). Grand challenges of traceability: the next ten years. arXiv:1710.03129, 2017. V
10. Fuchss, Hey, Keim, Liu, Ewald, Thirolf, Koziolek. LiSSA: toward generic traceability link recovery through retrieval-augmented generation. ICSE 2025. Read from the KIT repository PDF (publikationen.bibliothek.kit.edu/1000179816/164563088). DOI and arXiv id not retrieved. U (read, but no identifier verified)
11. Lin, Liu, Chen, Cleland-Huang, et al. Traceability transformed: generating more accurate links with pre-trained BERT models. ICSE 2021. doi:10.1109/ICSE43902.2021.00040; arXiv:2102.04411. V
12. Cuddeback, Dekhtyar, Hayes. Automated requirements traceability: the study of human analysts. RE 2010. doi:10.1109/RE.2010.35. V
13. Hripcsak, Rothschild. Agreement, the F-measure, and reliability in information retrieval. JAMIA 12(3), 2005. doi:10.1197/jamia.M1733. V
14. Guo, Cheng, Cleland-Huang. Semantically enhanced software traceability using deep learning techniques. ICSE 2017. doi:10.1109/ICSE.2017.9. V
15. Lin et al. Enhancing automated software traceability by transfer learning from open-world data. arXiv:2207.01084, 2022. V
16. Hey, Chen, Weigelt, Tichy. Improving traceability link recovery using fine-grained requirements-to-code relations. ICSME 2021. doi:10.1109/ICSME52107.2021.00008. V (the 55.5% / 59.6% figures are second-hand, from a dissertation snippet: U)
17. Rodriguez, Dearstyne, Cleland-Huang. Prompts matter: insights and strategies for prompt engineering in automated software traceability. arXiv:2308.00229, 2023. V
18. Zou et al. Natural language-programming language software traceability link recovery needs more than textual similarity. arXiv:2509.05585, 2025. V
19. Gao et al. TRIAD: automated traceability recovery based on biterm-enhanced deduction of transitive links among artifacts. arXiv:2312.16854, 2023. V
20. Mihalcea, Csomai. Wikify! Linking documents to encyclopedic knowledge. CIKM 2007. doi:10.1145/1321440.1321475. V
21. Milne, Witten. Learning to link with Wikipedia. CIKM 2008. doi:10.1145/1458082.1458150. V
22. Wu et al. Scalable zero-shot entity linking with dense entity retrieval (BLINK). EMNLP 2020. arXiv:1911.03814. V
23. Ayoola et al. ReFinED: an efficient zero-shot-capable approach to end-to-end entity linking. NAACL industry 2022. arXiv:2207.04108. V
24. Dagenais, Robillard. Recovering traceability links between an API and its learning resources. ICSE 2012. doi:10.1109/ICSE.2012.6227207. V (read from the author's PDF, www.cs.mcgill.ca/~martin/papers/icse2012b.pdf)
25. Bacchelli, Lanza, Robbes. Linking e-mails and source code artifacts. ICSE 2010. doi:10.1145/1806799.1806855. V
26. Rigby, Robillard. Discovering essential code elements in informal documentation. ICSE 2013. doi:10.1109/ICSE.2013.6606629. V
27. Treude, Robillard. Augmenting API documentation with insights from Stack Overflow. ICSE 2016. doi:10.1145/2884781.2884800. V
28. Uddin et al. Resolving API mentions in informal documents (ANACE). arXiv:1709.02396, 2017. V
29. Huo et al. ARCLIN: automated API mention resolution for unformatted texts. arXiv:2201.01459, 2022. V
30. Tabassum et al. Code and named entity recognition in StackOverflow. ACL 2020. arXiv:2005.01634. V
31. Livshits et al. In defense of soundiness: a manifesto. CACM 58(2), 2015. doi:10.1145/2644805. V
32. Reif, Kuebler, Eichberg, Helm, Mezini. Judge: identifying, understanding, and evaluating sources of unsoundness in call graphs. ISSTA 2019. doi:10.1145/3293882.3330555. V
33. Sui, Dietrich, Tahir, Fourtounis. On the recall of static call graph construction in practice. ICSE 2020. doi:10.1145/3377811.3380441. V
34. Salis, Sotiropoulos, Louridas, Spinellis, Mitropoulos. PyCG: practical call graph generation in Python. ICSE 2021. doi:10.1109/ICSE43902.2021.00146; arXiv:2103.00587. V
35. Antal, Hegedus, Toth, Ferenc, Gyimothy. Static JavaScript call graphs: a comparative study. SCAM 2018. doi:10.1109/SCAM.2018.00028; arXiv:2405.07206 (2024 repost). V
36. Nielsen, Moller, Tip et al. Modular call graph construction for security scanning of Node.js applications. ISSTA 2021. doi:10.1145/3460319.3464836. V
37. Feldthaus, Schaefer, Sridharan, Dolby, Tip. Efficient construction of approximate call graphs for JavaScript IDE services. ICSE 2013. doi:10.1109/ICSE.2013.6606621. V
38. Venkatesh et al. An empirical study of large language models for type and call graph analysis in Python and JavaScript. arXiv:2410.00603, 2024. V
39. Vogel et al. Codebase-Memory: tree-sitter-based knowledge graphs for LLM code exploration via MCP. arXiv:2603.27277, 2026. V
40. Cohen. A coefficient of agreement for nominal scales. Educ. Psychol. Meas. 20(1), 1960. doi:10.1177/001316446002000104. V
41. Landis, Koch. The measurement of observer agreement for categorical data. Biometrics 33(1), 1977. doi:10.2307/2529310. V
42. Artstein, Poesio. Inter-coder agreement for computational linguistics. Computational Linguistics 34(4), 2008. doi:10.1162/coli.07-034-R2. V
43. Voorhees. Variations in relevance judgments and the measurement of retrieval effectiveness. IP&M 36(5), 2000. doi:10.1016/S0306-4573(00)00010-8. V
44. Blondel, Guillaume, Lambiotte, Lefebvre. Fast unfolding of communities in large networks. J. Stat. Mech. 2008. doi:10.1088/1742-5468/2008/10/P10008. V
45. Traag, Waltman, van Eck. From Louvain to Leiden: guaranteeing well-connected communities. Sci. Rep. 9, 5233, 2019. doi:10.1038/s41598-019-41695-z. V
46. Fortunato, Barthelemy. Resolution limit in community detection. PNAS 104(1), 2007. doi:10.1073/pnas.0605965104. V
47. Reichardt, Bornholdt. Statistical mechanics of community detection. Phys. Rev. E 74, 016110, 2006. doi:10.1103/PhysRevE.74.016110. V
48. Lancichinetti, Fortunato. Limits of modularity maximization in community detection. arXiv:1107.1155, 2011 (journal DOI not retrieved). V (arXiv)
49. Good, de Montjoye, Clauset. Performance of modularity maximization in practical contexts. Phys. Rev. E 81, 046106, 2010. doi:10.1103/PhysRevE.81.046106. V
50. Karrer, Levina, Newman. Robustness of community structure in networks. Phys. Rev. E 77, 046119, 2008. doi:10.1103/PhysRevE.77.046119. V
51. Lancichinetti, Fortunato. Consensus clustering in complex networks. Sci. Rep. 2, 336, 2012. doi:10.1038/srep00336. V
52. Lancichinetti, Fortunato. Community detection algorithms: a comparative analysis. Phys. Rev. E 80, 056117, 2009. doi:10.1103/PhysRevE.80.056117. V
53. Meila. Comparing clusterings: an information based distance. J. Multivariate Anal. 98(5), 2007. doi:10.1016/j.jmva.2006.11.013. V
54. Tzerpos, Holt. On the stability of software clustering algorithms. IWPC 2000. doi:10.1109/WPC.2000.852495. V
55. Wu, Hassan, Holt. Comparison of clustering algorithms in the context of software evolution. ICSM 2005. doi:10.1109/ICSM.2005.31. V
56. Beck, Diehl. On the impact of software evolution on software clustering. EMSE 18, 2013 (Crossref 2012). doi:10.1007/s10664-012-9225-9. V
57. Mancoridis, Mitchell, Rorres, Chen, Gansner. Using automatic clustering to produce high-level system organizations of source code. IWPC 1998. doi:10.1109/WPC.1998.693283. V
58. Mitchell, Mancoridis. On the automatic modularization of software systems using the Bunch tool. IEEE TSE 32(3), 2006. doi:10.1109/TSE.2006.31. V
59. Tzerpos, Holt. MoJo: a distance metric for software clusterings. WCRE 1999. doi:10.1109/WCRE.1999.806959. V
60. Wen, Tzerpos. An effectiveness measure for software clustering algorithms. IWPC 2004. doi:10.1109/WPC.2004.1311061. V
61. Andritsos, Tzerpos. Information-theoretic software clustering. IEEE TSE 31(2), 2005. doi:10.1109/TSE.2005.25. V
62. Anquetil, Lethbridge. Experiments with clustering as a software remodularization method. WCRE 1999. doi:10.1109/WCRE.1999.806964 (my first guessed DOI, ...806969, belongs to a different paper). V
63. Garcia, Ivkovic, Medvidovic. A comparative analysis of software architecture recovery techniques. ASE 2013. doi:10.1109/ASE.2013.6693106. V
64. Lutellier et al. Measuring the impact of code dependencies on software architecture recovery techniques. IEEE TSE 44(2), 2018. doi:10.1109/TSE.2017.2671865. V
65. Peel, Larremore, Clauset. The ground truth about metadata and community detection in networks. Sci. Adv. 3(5), 2017. doi:10.1126/sciadv.1602548. V
66. Kuhn, Ducasse, Girba. Semantic clustering: identifying topics in source code. IST 49(3), 2007. doi:10.1016/j.infsof.2006.10.017. V
67. Pham et al. TopicGPT: a prompt-based topic modeling framework. NAACL 2024. arXiv:2311.01449. V
68. Wang et al. Goal-driven explainable clustering via language descriptions. arXiv:2305.13749, 2023. V
69. Viswanathan et al. Large language models enable few-shot clustering. arXiv:2307.00524, 2023. V
70. Edge et al. From local to global: a graph RAG approach to query-focused summarization. arXiv:2404.16130, 2024. V

Unverified or dropped: the Zenodo DOI 10.5281/zenodo.14714706 for the LiSSA package (from a search snippet, not checked); the wikifier-on-Stack-Overflow study (primary paper not located); the Android call-graph soundness paper arXiv:2407.07804 and the ISSTA 2024 "Total Recall?" paper (surfaced in search, not read); GitHub stack-graphs documentation (not retrieved). Note on ref 62: my first guessed DOI for Anquetil and Lethbridge resolved to a different paper in Crossref, so only the corrected DOI is listed as V.
