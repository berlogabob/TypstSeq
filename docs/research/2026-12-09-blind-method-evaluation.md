# Blind spots 6, 7, 9: method, benchmark design, extractor reproducibility (2026-12-09)

Verification status: every DOI was resolved on Crossref and every arXiv id on the arXiv API on 2026-12-09, checking title, year and first author. Only metadata was checked. The "finding" lines come from the papers' abstracts and the author's prior knowledge and were not re-read here; read the passage before quoting any number. Items marked [unverified] have no checked identifier.

## Topic 6. Method for a single-user system on the author's own vault

**Design science (frame the thesis as an artifact study)**
- Hevner, March, Park, Ram (2004): seven guidelines; the artifact is evaluated for utility, and rigor comes from the knowledge base used and the contribution made. Supports DSR as the frame; challenges nothing.
- Peffers et al. (2007): six-step process (problem, objectives, design, demonstration, evaluation, communication). Gives the chapter skeleton.
- Gregor, Hevner (2013): contribution types (invention, improvement, exaptation, routine design) and a publication schema. TyLog is an improvement/invention hybrid; say which.
- Venable, Pries-Heje, Baskerville (2016): FEDS, picks evaluation episodes (formative vs summative, artificial vs naturalistic). Fits "gates in CI" (artificial) plus "own vault for months" (naturalistic).
- Baskerville, Baiyere, Gregor, Hevner, Rossi (2018): artifact vs theory balance; a DSR thesis still needs a transferable design principle, not only a working system.

**Single-case and autobiographical evaluation**
- Neustaedter, Sengers (2012): autobiographical design, the designer is the user; honest about bias, valid for deep use of a prototype.
- Desjardins, Ball (2018): tensions in autobiographical design (self-report bias, generalisation, ethics of exposing one's own data). Source for the limitations section.
- Lucero (2018) and Rapp (2018): worked autoethnography and a theory/practice chapter in HCI; both use dated, first-person records as data.
- Flyvbjerg (2006): a single case can falsify a universal claim and supports "force of example"; rebuts the "cannot generalise" misreading. Supports case selection stated as critical or extreme.
- Lee, Baskerville (2003): generalising from a case is generalising to theory or to concepts (types ET, EP, ET-style), not statistical generalisation. This is the core external-validity argument for n = 1.
- Runeson, Höst (2009): case-study protocol for software engineering: research questions, propositions, units of analysis, data sources, triangulation, validity threats. Gives the checklist for the method chapter.
- Olsen (2007): systems research is judged on importance, problem not previously solved, generality, expressive leverage, not on user studies. Supports gates over a user study.
- Greenberg, Buxton (2008): evaluation method must match the research question; a usability study is the wrong tool for some claims.
- Ledo et al. (2018): evaluation strategies for HCI toolkits (demonstration, usage, technical benchmark, heuristics); TyLog is a toolkit-like system, so demonstration + technical benchmark is an accepted pair.
- Caine (2016): sample sizes at CHI vary by method; supports reporting n and the method honestly, not claiming statistical power.

**Longitudinal and diary evidence in PIM**
- Shneiderman, Plaisant (2006): MILCs, multi-dimensional in-depth long-term case studies as a standard for visual tools; models the "months on one vault" episode.
- Carter, Mankoff (2005): diary-study capture fidelity depends on the medium; here the vault and the Decision log are the diary, captured as a by-product, not self-report.
- Sellen, Whittaker (2010): lifelogging should support recollection, not total capture; frames as-of recall and the reading side as the real outcome.
- Elsweiler, Ruthven (2007): PIM evaluation should be task-based, with tasks drawn from the user's own collection; direct precedent for a gold set built from one person's vault.
- Bergman, Whittaker (already in literature-2026-11) cover the PIM field; no new entry.

**External validity with n = 1 plus public benchmarks**: Lee and Baskerville plus Flyvbjerg justify analytic generalisation; public benchmarks (LongMemEval, LoCoMo, a public repo set for parity) show the mechanism works off the author's data; neither one alone proves the thesis claim.

**Recommended method chapter**
1. Research question and design-science frame (Peffers six steps as the headings; Gregor-Hevner contribution type).
2. Artifact and design principles (what is claimed to transfer: one Item model, one Decision log, provenance to pinned inputs).
3. Evaluation plan by FEDS episode: A. artificial (CI gates, fixtures, public benchmarks), B. naturalistic (author's vault, dated log).
4. Case description: the vault (size, age, kinds, languages ru/en/pt), the author as designer and user, what is private.
5. Data and measures: gate metrics, Decision-log metrics (accept rate, ignore rate, decision latency), gold set (Topic 7), run records.
6. Procedure: pre-registered gates (thresholds written before the run, with dates in git), frozen model versions, record of every deviation.
7. Results per claim, each with its interval, not a single score.
8. Threats to validity: designer-as-user bias, single vault, single language mix, single annotator, vendor model drift, selection of the three parity commits.
9. Generalisation argument: analytic (Lee and Baskerville), the public-benchmark bridge, and an explicit list of claims NOT made.
10. Ethics and data: private data stays under `~/.tylog`, only synthetic or derived figures published.

## Topic 7. Benchmark design for provenance, decisions, as-of recall, determinism

**Test-collection construction**
- Voorhees (2002, CLEF chapter; also her 2000 IP&M paper): relevance judgments vary between assessors but system rankings are stable; so a single judge is tolerable for comparing systems, less so for absolute scores.
- Sanderson (2010): survey of test-collection evaluation: documents, topics, judgments, measures, significance testing; use as the template.
- Zobel (1998), Buckley, Voorhees (2000): effect of topic count and error rates on conclusions; use to size the set and to report error of a comparison.
- Webber, Moffat, Zobel (2008) and Sakai (2015, topic set size design): power from topic count; gives a way to compute n instead of guessing.
- Smucker, Allan, Carterette (2007): paired tests (permutation or t-test) over bootstrap for system comparison; use paired per-query differences.
- Büttcher et al. (2007): pooled judgments bias against systems not in the pool; relevant because TyLog's own extractor will shape the candidate pool.
- Bailey et al. (2008): judge expertise changes judgments; the owner of the vault is the expert judge.
- Brown, Cai, DasGupta (2001): Wilson interval for a binomial proportion; report it on every precision/recall figure at small n.
- Card et al. (2020), Bowman, Dahl (2021): NLP test sets are often underpowered; supports stating minimum detectable difference.
- Cohen (1960), Artstein, Poesio (2008): kappa and its caveats (prevalence, marginals).

**LLM-as-judge**
- Zheng et al. (2023): MT-Bench; strong judge agrees ~80% with humans, but shows position, verbosity and self-enhancement bias.
- Wang et al. (2023): answer order shifts verdicts; calibrate by swapping order.
- Panickssery et al. (2024): judges prefer their own outputs; never judge with the extractor's own model.
- Shi et al. (2024): systematic position bias study across judges; swap-and-agree protocol.
- Thakur et al. (2024): judge alignment with humans is lower than percent agreement suggests and is sensitive to prompt; report Cohen's kappa, not agreement.
- Bavaresco et al. (2024): across 20 tasks judge quality varies widely; cannot assume transfer.
- Gu et al. (2024): survey of judge biases and mitigation.
- Dubois et al. (2024): length bias and its regression correction.
- Thomas et al. (2024), Faggioli et al. (2023): LLM relevance labels agree with assessors on the aggregate; Soboroff (2024) and Clarke, Dietz (2024) argue they cannot replace human judgments and circularity inflates scores when the system and the judge share a model.
- Consequence: for TyLog, claims on provenance, decisions and as-of are checkable by rule (set equality, date comparison, hash), so no LLM judge is needed for the headline numbers; use a judge only for free-text answer quality, with swap, a different model family and a human-checked sample.

**Temporal QA**
- Chen et al. (2021) TimeQA: time-sensitive facts with an evolving answer; reasoning over the time anchor is hard even for strong models.
- Dhingra et al. (2022) TempLAMA: facts with validity intervals from Wikidata; frames "as-of" as a cloze against a dated snapshot.
- Zhang, Choi (2021) SituatedQA: answers depend on question date and place.
- Kasai et al. (2022) RealTime QA: answers change with the news; shows that static gold ages.
- Saxena et al. (2021) CronQuestions: QA over a temporal knowledge graph, closest in structure to bitemporal facts.
- Tan et al. (2023) TempReason, Wang, Zhao (2023) TRAM, Chu et al. (2024) TimeBench, Fatemi et al. (2024) Test of Time: temporal reasoning suites; the levels (time-time, time-event, event-event) can name TyLog's question types.
- Wu et al. (2024) LongMemEval: has knowledge-update and temporal categories; Maharana et al. (2024) LoCoMo: temporal questions in long chats; Hu et al. (2025) MemoryAgentBench: separates retrieval, test-time learning, long-range understanding and conflict resolution. All are chat QA, so none grades provenance or the human decision; they show the question types, not the claim.
- Kulkarni, Michels (2012): SQL:2011 system-time versus application-time; vocabulary and semantics for "as-of valid" versus "as-of recorded".

**Provenance and attribution**
- Rashkin et al. (2023): AIS, human rating of "is the claim attributable to the source", with an explicit two-step protocol (interpretable, then attributable). Use as the annotation protocol.
- Bohnet et al. (2022): attributed QA; automatic attribution metrics correlate with AIS.
- Gao et al. (2023) ALCE: citation recall and precision via NLI, plus correctness; direct template for "every fact has a source that entails it".
- Liu, Zhang, Liang (2023): audit of generative search engines found low citation precision and recall; shows citations can look right and be wrong.
- Yue et al. (2023), Honovich et al. (2022) TRUE: automatic attribution/entailment checkers; usable only as a screening step, validate against hand labels.
- Min et al. (2023) FActScore: atomic-fact decomposition; supports checking one fact at a time.
- Wallat et al. (2024): correct answers can be unfaithful to the cited source; so score "correct" and "attributable" separately.
- Song et al. (2024): Trust-Score for RAG grounding; alternative metric.

**Proposed gold-set design (single annotator)**
- Unit: a (question, as-of date, expected fact ids, expected source spans or hashes) tuple, plus a small block of Decision-replay items (given a Decision log prefix, the state must equal a given set).
- Four strata, each its own report: (a) provenance: fact to source span; (b) decisions: what a rejection, supersede or retract does to later answers; (c) as-of: answer at a date in the past, both valid-time and recorded-time; (d) determinism: rebuild and replay checks (no labels).
- Size: start at 120 labelled items (about 30 per labelled stratum), enough for a Wilson interval of roughly plus or minus 9 points at p = 0.8; report intervals and say a difference smaller than that is not detected. Grow to 200 only if a comparison needs it (Sakai, Webber for the calculation).
- Construction: sample by stratum from the real vault with a fixed seed written down before labelling; include hard negatives (look-alike entities, superseded facts, retracted facts); keep a frozen dev split (30%) and a sealed test split (70%); never tune on the test split.
- Labels are mostly rule-checkable (ids, hashes, dates). Free-text items use a two-step AIS-style label (understandable, attributable) done by the owner.
- Single annotator agreement: no inter-annotator kappa is possible; replace it with intra-annotator test-retest. Re-label a random 25% blind after at least 14 days, with the item order shuffled, and report Cohen's kappa and raw agreement with a bootstrap interval. Add one cheap external check: a second person (the supervisor or a peer) labels 20 items, reported as a spot check, not as kappa on n = 20. Optionally add an LLM-assisted second label from a different model family, reported as agreement and disagreements read by hand.
- Pooling: build candidates from at least two independent retrievers (lexical and the new hybrid) so the gold is not shaped by the system under test (Büttcher).
- Publication: private text stays private; release synthetic or redacted versions with the same strata and the scoring script.

## Topic 9. Reproducibility with LLM extractors

**Nondeterminism studies**
- Atil et al. (2024): even at temperature 0 with a fixed seed, API models return different outputs and different accuracy across repeated runs; they propose separate metrics for raw-output and parsed-answer stability.
- Ouyang et al. (2023): ChatGPT code generation is non-deterministic at temperature 0 across 829 tasks; threat-to-validity framing for tools built on these APIs.
- Song et al. (2024): greedy decoding is not a guarantee of a single result and sampled variance matters for conclusions; report variance over repeats.
- Yuan et al. (2025): at reduced precision, batch size, GPU count and GPU type change reasoning outputs even under greedy decoding; FP32 or a fixed layout reduces it at a cost.
- He et al. (Thinking Machines, 2025, blog, primary technical write-up, no DOI): the main cause is lack of batch invariance in kernels (RMSNorm, matmul, attention), so output depends on server load; batch-invariant kernels give bit-identical results at a speed cost. Not peer-reviewed.
- Shanmugavelu et al. (2024): floating-point non-associativity changes results with execution order; the mechanism behind the above.
- Blackwell, Barry, Cohn (2024) and Biderman et al. (2024): report uncertainty on benchmark scores, version of harness and prompts; gives a reporting checklist.
- Sallou, Durieux, Panichella (2024): lists threats of LLM use in software engineering research (closed models, drift, leakage) and mitigations (open models, archived outputs).
- Pham et al. (2020): variance from training nondeterminism is large and often unreported; precedent for reporting run-to-run spread.

**Drift across versions**
- Chen, Zaharia, Zou (2023/2024): same named API model changed behaviour within months, on several tasks; so a pinned name is not a pinned model.
- Palmer, Smith, Spirling (2023): proprietary models should be justified in research; recommend open or archived models for replication.

**Reproducibility vocabulary and practice**
- Gundersen, Kjensmo (2018) and Pineau et al. (2021): reproducibility means documented data, method, code and environment; most AI papers do not meet it; gives the checklist.
- Peng (2011): a spectrum from publication only to full replication; caching intermediate results is a point on it.
- Lin, Zhang (2020): reproducibility is a process, with levels from exact to approximate.
- Kapoor, Narayanan (2023): data leakage inflates reported results; also relevant to benchmark choice.
- Lamb, Zacchiroli (2022): reproducible builds, bitwise-identical output from a declared input set; the model for "same inputs, same hash" once nondeterministic steps are pinned.
- O'Callahan et al. (2017): record and replay engineering (rr); record the nondeterministic inputs once and replay them. The same idea applies to LLM calls: the recorded output is the input to the deterministic stage.

**Caching or record-replay as a strategy**: the working design is a content-addressed cache keyed on (input hash, model id and revision, prompt hash, decoding parameters, extractor version); downstream stages are pure functions of the cache. This gives replay determinism, not extractor determinism, and it holds only while cache entries are never silently regenerated. No peer-reviewed study of caching specifically as an LLM reproducibility strategy was found; the support is indirect (record-replay, reproducible builds, Palmer et al. recommending archived outputs).

**How to word "same DB hash"**
- Claim A (gate): "Rebuilding the derived database from the same vault snapshot and the same recorded extractor outputs yields the same DB hash." True by construction on a given platform; say that platform and library versions are pinned and that the hash covers stated tables only.
- Not claimed: "Re-running the LLM extractor gives the same output." Report that separately as measured agreement: run the extractor N times (for example 5) on a fixed sample and report the fraction of notes with identical mention sets and the mean Jaccard overlap with a bootstrap interval; add a second figure under a different batch size or machine if available.
- Say that a cache hit is assumed identical by key, that a cache miss is a new, recorded observation, and that changing model, prompt or extractor version creates a new generation with its own hash, never an edit of the old one.
- Record per extraction: model id and revision or gguf hash, `system_fingerprint` or server build if exposed, prompt hash, decoding parameters, seed, UTC time. State that API model revisions may change without notice and that, for local models, hardware and batch size are recorded.
- Prefer a local pinned model for the gold-set runs (Palmer et al.); the vendor-model results are labelled as observations, not repeatable measurements.

## Effect on the memo

- Decision 2 (reproducibility, synced `_system/derived/`): change. Reword the claim as replay determinism over a recorded extractor cache, as in Claim A above. Add a separate extractor-stability measurement. Add model revision, prompt hash, decoding parameters and seed to the key or the record. Add a rule that a cache entry is never silently regenerated.
- Decision 4 (extractors): keep; add that LLM-derived nodes record the generation id and are excluded from the parity gold (already so), and that any extractor stability figure is reported separately.
- Decision 6 (memory lifecycle): add a bitemporal wording check against SQL:2011 terms (valid time versus recorded time) so "as-of" has one defined meaning, and test both.
- Decision 9, gate "Rebuild determinism": change the wording to Claim A. Add platform pin (Mac and P30 each get their own hash, plus a cross-platform comparison only if the hash covers canonical, sorted output).
- Decision 9, gate "Extractor parity vs graphify": keep. Add Wilson intervals to the per-language figures, and say the three commits are a purposive, not random, sample (Flyvbjerg, Lee and Baskerville).
- Decision 9, gate "Memory benchmarks": change. LongMemEval and LoCoMo are kept as a bridge to public work only; they do not measure provenance, decisions or as-of. Add our own gold set with four strata and sizes above; report with intervals. If the standard LLM judge is used on them, use a different model family from the extractor, swap order, and check a sample by hand. Prefer rule-checkable labels so no judge is needed for the headline numbers.
- Decision 9, gate "Scale and speed": keep.
- Phase G gate ("same episodes give the same facts on rerun"): change. That sentence is only true with a recorded consolidation output; word it as replay determinism and add measured rerun agreement without the cache.
- Phase I (eval ratchet): add run records that carry the model id, prompt hash, seed, hardware, and the gold-set split used. Add a sealed test split touched only at gate time.
- Thesis structure (blind spot 6): add. Adopt the ten-section method chapter above, with Peffers steps as headings, FEDS episodes (artificial in CI, naturalistic on the vault), and the analytic-generalisation argument; pre-register gate thresholds in git before each run.
- Gold-set construction: add. 120 items, four strata, sealed 70% test split, test-retest labelling with a 14-day gap on 25% of items, a 20-item external spot check.
- RQ ("attention measurable", Decision log): keep; add that accept rate is not accuracy (already said in the literature file) and that the designer-as-user bias must be named in the limitations.

## Still unknown

- Whether an LLM can serve as a trustworthy judge for TyLog's free-text answers at all; no study covers personal-vault answers or Russian/Portuguese mixed text. Needs a calibration run against the owner's labels.
- Size of extractor nondeterminism on the actual local models (Ornith on the Studio) and runtimes; the literature gives mechanisms, not numbers for these. Measure, do not assume.
- Whether the Mac and the P30 produce the same DB hash from the same cache; depends on float handling in any vector step and on sort order. Test before claiming it.
- How much of a single annotator's test-retest agreement carries to a second person; the 20-item spot check is too small to estimate it.
- No peer-reviewed work on caching as an LLM reproducibility strategy or on the "replay determinism" wording; the claim is an engineering argument.
- Whether a pre-registration of gate thresholds is accepted by the thesis committee; ask the supervisor.
- Not found: a benchmark that scores human-gated promotion (accept, reject, supersede) of agent memory; this is also the gap named in the main memo.
- Not read in full: all entries above were read at abstract level or recalled; the specific figures (for example "about 80% agreement", "829 tasks") must be checked before quoting.
- Not resolved: Kelly (2006) CACM on evaluating PIM behaviours and tools (DOI did not resolve), Ellis, Adams, Bochner (2011) autoethnography overview (FQS DOI did not resolve). Left out.

## References

All verified against Crossref (DOI) or arXiv (id) on 2026-12-09 unless marked.

Topic 6
- Hevner, March, Park, Ram (2004). Design Science in Information Systems Research. MIS Quarterly 28(1). https://doi.org/10.2307/25148625
- Peffers, Tuunanen, Rothenberger, Chatterjee (2007). A Design Science Research Methodology for Information Systems Research. JMIS 24(3). https://doi.org/10.2753/MIS0742-1222240302
- Gregor, Hevner (2013). Positioning and Presenting Design Science Research for Maximum Impact. MIS Quarterly 37(2). https://doi.org/10.25300/MISQ/2013/37.2.01
- Venable, Pries-Heje, Baskerville (2016). FEDS: a Framework for Evaluation in Design Science Research. EJIS 25. https://doi.org/10.1057/ejis.2014.36
- Baskerville, Baiyere, Gregor, Hevner, Rossi (2018). Design Science Research Contributions: Finding a Balance between Artifact and Theory. JAIS 19(5). https://doi.org/10.17705/1jais.00495 (Crossref returned no first author; author list from memory, unverified)
- Neustaedter, Sengers (2012). Autobiographical design in HCI research. DIS 2012. https://doi.org/10.1145/2317956.2318034
- Desjardins, Ball (2018). Revealing Tensions in Autobiographical Design in HCI. DIS 2018. https://doi.org/10.1145/3196709.3196781
- Lucero (2018). Living Without a Mobile Phone: An Autoethnography. DIS 2018. https://doi.org/10.1145/3196709.3196731
- Rapp (2018). Autoethnography in Human-Computer Interaction: Theory and Practice. In New Directions in Third Wave HCI. https://doi.org/10.1007/978-3-319-73374-6_3
- Flyvbjerg (2006). Five Misunderstandings About Case-Study Research. Qualitative Inquiry 12(2). https://doi.org/10.1177/1077800405284363
- Lee, Baskerville (2003). Generalizing Generalizability in Information Systems Research. Information Systems Research 14(3). https://doi.org/10.1287/isre.14.3.221.16560
- Runeson, Höst (2009). Guidelines for conducting and reporting case study research in software engineering. Empirical Software Engineering 14. https://doi.org/10.1007/s10664-008-9102-8
- Olsen (2007). Evaluating user interface systems research. UIST 2007. https://doi.org/10.1145/1294211.1294256
- Greenberg, Buxton (2008). Usability evaluation considered harmful (some of the time). CHI 2008. https://doi.org/10.1145/1357054.1357074
- Ledo, Houben, Vermeulen, Marquardt, Oehlberg, Greenberg (2018). Evaluation Strategies for HCI Toolkit Research. CHI 2018. https://doi.org/10.1145/3173574.3173610
- Caine (2016). Local Standards for Sample Size at CHI. CHI 2016. https://doi.org/10.1145/2858036.2858498
- Shneiderman, Plaisant (2006). Strategies for evaluating information visualization tools: multi-dimensional in-depth long-term case studies. BELIV 2006. https://doi.org/10.1145/1168149.1168158
- Carter, Mankoff (2005). When participants do the capturing: the role of media in diary studies. CHI 2005. https://doi.org/10.1145/1054972.1055098
- Sellen, Whittaker (2010). Beyond total capture: a constructive critique of lifelogging. CACM 53(5). https://doi.org/10.1145/1735223.1735243
- Elsweiler, Ruthven (2007). Towards task-based personal information management evaluations. SIGIR 2007. https://doi.org/10.1145/1277741.1277748 (found by Crossref bibliographic search; first author and title match)

Topic 7
- Voorhees (2002). The Philosophy of Information Retrieval Evaluation. CLEF 2001, LNCS 2406. https://doi.org/10.1007/3-540-45691-0_34
- Voorhees (2000). Variations in relevance judgments and the measurement of retrieval effectiveness. IP&M 36(5). https://doi.org/10.1016/S0306-4573(00)00010-8
- Sanderson (2010). Test Collection Based Evaluation of Information Retrieval Systems. FnTIR 4(4). https://doi.org/10.1561/1500000009
- Zobel (1998). How reliable are the results of large-scale information retrieval experiments? SIGIR 1998. https://doi.org/10.1145/290941.291014
- Buckley, Voorhees (2000). Evaluating evaluation measure stability. SIGIR 2000. https://doi.org/10.1145/345508.345543
- Webber, Moffat, Zobel (2008). Statistical power in retrieval experimentation. CIKM 2008. https://doi.org/10.1145/1458082.1458158
- Sakai (2015). Topic set size design. Information Retrieval Journal. https://doi.org/10.1007/s10791-015-9273-z
- Smucker, Allan, Carterette (2007). A comparison of statistical significance tests for information retrieval evaluation. CIKM 2007. https://doi.org/10.1145/1321440.1321528
- Büttcher, Clarke, Yeung, Soboroff (2007). Reliable information retrieval evaluation with incomplete and biased judgements. SIGIR 2007. https://doi.org/10.1145/1277741.1277755
- Bailey, Craswell, Soboroff, Thomas, de Vries, Yilmaz (2008). Relevance assessment: are judges exchangeable and does it matter. SIGIR 2008. https://doi.org/10.1145/1390334.1390447
- Brown, Cai, DasGupta (2001). Interval Estimation for a Binomial Proportion. Statistical Science 16(2). https://doi.org/10.1214/ss/1009213286
- Card, Henderson, Khandelwal, Jia, Mahowald, Jurafsky (2020). With Little Power Comes Great Responsibility. EMNLP 2020. arXiv:2010.06595
- Bowman, Dahl (2021). What Will it Take to Fix Benchmarking in Natural Language Understanding? NAACL 2021. arXiv:2104.02145
- Cohen (1960). A Coefficient of Agreement for Nominal Scales. Educational and Psychological Measurement 20(1). https://doi.org/10.1177/001316446002000104
- Artstein, Poesio (2008). Inter-Coder Agreement for Computational Linguistics. Computational Linguistics 34(4). https://doi.org/10.1162/coli.07-034-R2
- Zheng et al. (2023). Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena. NeurIPS 2023. arXiv:2306.05685
- Wang et al. (2023). Large Language Models are not Fair Evaluators. arXiv:2305.17926
- Panickssery, Bowman, Feng (2024). LLM Evaluators Recognize and Favor Their Own Generations. arXiv:2404.13076
- Shi et al. (2024). Judging the Judges: A Systematic Study of Position Bias in LLM-as-a-Judge. arXiv:2406.07791
- Thakur et al. (2024). Judging the Judges: Evaluating Alignment and Vulnerabilities in LLMs-as-Judges. arXiv:2406.12624
- Bavaresco et al. (2024). LLMs instead of Human Judges? A Large Scale Empirical Study across 20 NLP Evaluation Tasks. arXiv:2406.18403
- Gu et al. (2024). A Survey on LLM-as-a-Judge. arXiv:2411.15594
- Dubois, Galambosi, Liang, Hashimoto (2024). Length-Controlled AlpacaEval. arXiv:2404.04475
- Thomas, Spielman, Craswell, Mitra (2024). Large language models can accurately predict searcher preferences. SIGIR 2024. https://doi.org/10.1145/3626772.3657707 ; arXiv:2309.10621
- Faggioli et al. (2023). Perspectives on Large Language Models for Relevance Judgment. ICTIR 2023. https://doi.org/10.1145/3578337.3605136
- Soboroff (2024). Don't Use LLMs to Make Relevance Judgments. arXiv:2409.15133
- Clarke, Dietz (2024). LLM-based relevance assessment still can't replace human relevance assessment. arXiv:2412.17156
- Chen, Wang, Wang (2021). A Dataset for Answering Time-Sensitive Questions (TimeQA). arXiv:2108.06314 (first author Wenhu Chen verified; co-authors from memory)
- Dhingra et al. (2022). Time-Aware Language Models as Temporal Knowledge Bases. TACL. arXiv:2106.15110
- Zhang, Choi (2021). SituatedQA: Incorporating Extra-Linguistic Contexts into QA. EMNLP 2021. arXiv:2109.06157
- Kasai et al. (2022). RealTime QA: What's the Answer Right Now? arXiv:2207.13332
- Saxena, Tripathi, Talukdar (2021). Question Answering Over Temporal Knowledge Graphs. ACL 2021. arXiv:2106.01515
- Tan, Ng, Bing (2023). Towards Benchmarking and Improving the Temporal Reasoning Capability of Large Language Models. ACL 2023. arXiv:2306.08952
- Wang, Zhao (2023). TRAM: Benchmarking Temporal Reasoning for Large Language Models. arXiv:2310.00835
- Chu et al. (2023). TimeBench: A Comprehensive Evaluation of Temporal Reasoning Abilities in Large Language Models. arXiv:2311.17667
- Fatemi et al. (2024). Test of Time: A Benchmark for Evaluating LLMs on Temporal Reasoning. arXiv:2406.09170
- Wu et al. (2024). LongMemEval. arXiv:2410.10813
- Maharana et al. (2024). Evaluating Very Long-Term Conversational Memory of LLM Agents (LoCoMo). arXiv:2402.17753
- Hu et al. (2025). Evaluating Memory in LLM Agents via Incremental Multi-Turn Interactions (MemoryAgentBench). arXiv:2507.05257
- Kulkarni, Michels (2012). Temporal features in SQL:2011. SIGMOD Record 41(3). https://doi.org/10.1145/2380776.2380786
- Rashkin et al. (2023). Measuring Attribution in Natural Language Generation Models. Computational Linguistics. arXiv:2112.12870
- Bohnet et al. (2022). Attributed Question Answering: Evaluation and Modeling for Attributed Large Language Models. arXiv:2212.08037
- Gao, Yen, Yu, Chen (2023). Enabling Large Language Models to Generate Text with Citations (ALCE). EMNLP 2023. arXiv:2305.14627
- Liu, Zhang, Liang (2023). Evaluating Verifiability in Generative Search Engines. Findings of EMNLP 2023. arXiv:2304.09848
- Yue et al. (2023). Automatic Evaluation of Attribution by Large Language Models. arXiv:2305.06311
- Honovich et al. (2022). TRUE: Re-evaluating Factual Consistency Evaluation. NAACL 2022. arXiv:2204.04991
- Min et al. (2023). FActScore. EMNLP 2023. arXiv:2305.14251
- Wallat et al. (2024). Correctness is not Faithfulness in RAG Attributions. arXiv:2412.18004
- Song et al. (2024). Measuring and Enhancing Trustworthiness of LLMs in RAG through Grounded Attributions and Learning to Refuse. arXiv:2409.11242

Topic 9
- Atil et al. (2024). Non-Determinism of "Deterministic" LLM Settings. arXiv:2408.04667
- Ouyang, Zhang, Harman, Wang (2023). An Empirical Study of the Non-determinism of ChatGPT in Code Generation. arXiv:2308.02828
- Song, Cai, Wang et al. (2024). The Good, The Bad, and The Greedy: Evaluation of LLMs Should Not Ignore Non-Determinism. arXiv:2407.10457
- Yuan et al. (2025). Understanding and Mitigating Numerical Sources of Nondeterminism in LLM Inference (arXiv v1 title: "Give Me FP32 or Give Me Death?"; the memo should cite the current title). arXiv:2506.09501
- He, Thinking Machines Lab (2025). Defeating Nondeterminism in LLM Inference. Blog, https://thinkingmachines.ai/blog/defeating-nondeterminism-in-llm-inference/ (page fetched 2026-12-09, author and title match; not peer-reviewed; full author list not checked)
- Shanmugavelu et al. (2024). Impacts of floating-point non-associativity on reproducibility for HPC and deep learning applications. arXiv:2408.05148
- Blackwell, Barry, Cohn (2024). Towards Reproducible LLM Evaluation: Quantifying Uncertainty in LLM Benchmark Scores. arXiv:2410.03492
- Biderman et al. (2024). Lessons from the Trenches on Reproducible Evaluation of Language Models. arXiv:2405.14782
- Sallou, Durieux, Panichella (2024). Breaking the Silence: the Threats of Using LLMs in Software Engineering. ICSE-NIER 2024. arXiv:2312.08055
- Pham, Qian, Wang, Kuhn, Nagarajan, Hebert (2020). Problems and opportunities in training deep learning software systems: an analysis of variance. ASE 2020. https://doi.org/10.1145/3324884.3416545
- Chen, Zaharia, Zou (2024). How Is ChatGPT's Behavior Changing Over Time? Harvard Data Science Review 6(2). https://doi.org/10.1162/99608f92.5317da47
- Palmer, Smith, Spirling (2023). Using proprietary language models in academic research requires explicit justification. Nature Computational Science. https://doi.org/10.1038/s43588-023-00585-1
- Gundersen, Kjensmo (2018). State of the Art: Reproducibility in Artificial Intelligence. AAAI 2018. https://doi.org/10.1609/aaai.v32i1.11503
- Pineau et al. (2021). Improving Reproducibility in Machine Learning Research. JMLR 22. arXiv:2003.12206
- Peng (2011). Reproducible Research in Computational Science. Science 334. https://doi.org/10.1126/science.1213847
- Lin, Zhang (2020). Reproducibility is a Process, Not an Achievement: The Replicability of IR Reproducibility Experiments. ECIR 2020. https://doi.org/10.1007/978-3-030-45442-5_6 (found by Crossref bibliographic search)
- Kapoor, Narayanan (2023). Leakage and the reproducibility crisis in machine-learning-based science. Patterns 4(9). https://doi.org/10.1016/j.patter.2023.100804
- Lamb, Zacchiroli (2022). Reproducible Builds: Increasing the Integrity of Software Supply Chains. IEEE Software 39(2). https://doi.org/10.1109/MS.2021.3073045
- O'Callahan et al. (2017). Engineering Record And Replay For Deployability. USENIX ATC 2017. arXiv:1705.05937
