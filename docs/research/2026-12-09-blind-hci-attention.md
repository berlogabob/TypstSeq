# Blind spots 2, 13, 14: review fatigue, graph usefulness, ontology cost (2026-12-09)

Scope: Blind spots 2, 13 and 14 of `docs/plans/2026-12-09-tylog-agent-memo/README.md`; decisions 5, 6, 8. Sources already in `docs/thesis/literature-2026-11.md` are not repeated (Whittaker & Sidner 1996, Mark 2008, Iqbal & Horvitz 2010, Pielot 2014, Mehrotra 2016, Bergman 2006, Amershi 2014, Shneiderman 1996, von Landesberger 2011, Munzner 2014 and others).

Verification status. "V-CR" = DOI resolved on Crossref and title, year, first author match (checked 2026-12-09). "V-AX" = arXiv API id, title, year, first author match. "V-WEB" = page fetched, quote checked, no DOI/arXiv. "UNVERIFIED" = not resolved against a registry. Content read level: for every entry I read the abstract or a search snippet at most. Findings marked (recall) come from my memory of the paper and need a re-read before any quote or number is used.

## Topic 2: review fatigue

Alert fatigue and notification load
- Ancker et al. 2017, BMC Med Inform Decis Mak 17:36 [V-CR]. In a clinical decision-support system, the more alerts repeated and the higher the workload, the lower the acceptance rate (recall). Supports: acceptance rate falls with repeats, so an Incoming that re-shows rejected proposals will decay. Backs "a rejection stops the same proposal returning".
- Cvach 2012, Biomed Instrum Technol 46(4) [V-CR]. Integrative review of alarm fatigue: most alarms are non-actionable, staff desensitise. Supports: precision of the queue matters more than recall.
- Fitz et al. 2019, Computers in Human Behavior [V-CR]. Batching smartphone notifications (3 per day) improved well-being in a field experiment (recall). Supports batching by run.
- Okoshi et al. 2015, UbiComp [V-CR]. Delivering notifications at activity breakpoints reduced perceived mental effort (recall). Supports: surface the count passively (dock), pull not push.
- Kushlev, Proulx, Dunn 2016, CHI [V-CR]. Notification-on conditions raised inattention and hyperactivity symptoms. Supports: no toasts for proposals.
- Horvitz 1999, CHI [V-CR]. Mixed-initiative principles: weigh the expected utility of acting against the cost of bothering. Supports: a proposal is shown only when its expected value beats its interruption cost; challenges any "show everything above a fixed score" rule.
- Amershi et al. 2019, CHI [V-CR]. Guidelines G9-G11 (easy dismiss, easy correction, scope services when in doubt). Supports: one-tap accept/hide, restorable hides.

Automation bias and calibrated trust
- Parasuraman & Manzey 2010, Human Factors 52(3) [V-CR]. Complacency and automation bias occur in experts and novices, are not removed by practice or by instructing people to be careful, and rise under multitask load. Challenges: "the human reviews every fact" as a safety property; supports a safety design that does not depend on diligence.
- Lee & See 2004, Human Factors 46(1) [V-CR]. Trust should be calibrated: reliance matched to the automation's true reliability, shown through its process and purpose. Supports: show extractor@version and a track record, not a bare score. Challenges nothing.
- Parasuraman & Riley 1997, Human Factors 39(2) [V-CR]. Names misuse (overreliance) and disuse (ignoring). Supports measuring both: accept-all rate and ignore rate.
- Skitka, Mosier, Burdick 1999, IJHCS 51(5) [V-CR]. Omission and commission errors when an automated aid is mostly right. Supports: a high-precision queue breeds omission errors on the rare bad item.
- Mosier et al. 1998, Int J Aviation Psychology 8(1) [V-CR]. Automation bias in professional pilots. Same point, professional population.
- Bainbridge 1983, Automatica 19(6) [V-CR]. Monitoring a mostly-correct system is a task people do badly. Supports: do not rely on monitoring.

Human-AI decision studies (decision cost, reliance)
- Buçinca, Malaya, Gajos 2021, CSCW [V-CR]. Cognitive forcing (for example, deciding before seeing the AI answer) cut overreliance but was liked less and helped high-need-for-cognition users most (recall). Supports an optional "decide first" mode in Decision-log training; challenges making it default.
- Bansal et al. 2021, CHI [V-CR]. Explanations raised acceptance whether the AI was right or wrong; team accuracy stayed below the AI alone (recall). Challenges: inline provenance alone does not make review better; it may only make accepts faster.
- Vasconcelos et al. 2023, CSCW [V-CR]. People use explanations when verifying is cheap relative to the task; overreliance falls then (recall). Supports: provenance helps only if the source span is one tap away.
- Green & Chen 2019, CSCW [V-CR]. Humans in the loop were poor at judging algorithm accuracy and were biased toward it (recall). Challenges "human approval makes it safe".
- Kocielnik, Amershi, Bennett 2019, CHI [V-CR]. Users tolerated an imperfect classifier better when the system was tuned to favour precision or recall in line with how they described the cost of each error (recall). Supports: a user-set precision/recall preference for the queue.
- Yin, Vaughan, Wallach 2019, CHI [V-CR]. Stated accuracy and observed accuracy both move trust. Supports: show a running accept rate per extractor.
- Zhang, Liao, Bellamy 2020, FAT* [V-CR]. Confidence scores helped calibrate trust only a little; local explanations did not (recall). Challenges: a displayed score is weak. Supports labelling "extractor score" until calibrated.
- Green 2022, Computer Law & Security Review [V-CR]. Policies requiring human oversight of government algorithms assume a capacity people lack. Supports: the oversight claim must be measured, not asserted.
- Mozannar et al. 2022, arXiv:2210.14306 (CHI 2024) [V-AX]. Programmers spent a large share of time verifying code suggestions (recall). Supports: review cost is a first-class measure.

Oversight of LLM agents (2026)
- Anthropic (Mar 25, 2026), "Claude Code auto mode" engineering post [V-WEB]. Quote: "in practice users accept 93% of them anyway"; "approval fatigue, where people stop paying close attention". A later vendor post gives 97% [UNVERIFIED, not fetched]. Vendor evidence, not peer-reviewed. Supports: a queue with a >90% accept rate is rubber-stamped.
- Salerno et al. 2026, arXiv:2610.06047 [V-AX]. Interviews (18) and survey (115) of practitioners on agent permissions. Scrutiny depends on scope, risk, familiarity and time pressure; repeated approvals should not be treated as stable preferences. Supports: do not learn auto-accept rules from accept history alone.
- Turan 2026, arXiv:2606.08919 [V-AX]. Modelling paper: with a fatiguing reviewer, safety is an inverted U in escalation rate; flooding can slip a bad action past a tired reviewer. Reviewer agreement on risk only moderate (kappa 0.52, 125 items). The author says the fatigue part is a model, not a human study. Supports: a cap on queue volume per day; challenges "send everything uncertain to the human".
- Mitchell et al. 2026, arXiv:2608.23642 [V-AX]. Position paper: current agent designs make meaningful oversight hard and erode overseer skill. Supports treating overseer needs as a requirement.
- Michael et al. 2026, arXiv:2607.13718 [V-AX]; Zhong et al. 2026, arXiv:2604.13536 [V-AX]; Wang et al. 2026, arXiv:2605.24309 [V-AX]. Permission-prompt design (YOLO mode driven by prompt volume, uninformative prompts). I read search summaries only. Supports: informative, low-volume prompts.

PIM triage and decision cost
- Whittaker & Sidner 1996 is already cited. Added:
- Fisher et al. 2006, CSCW [V-CR]. Ten years on, inboxes were no larger in message count growth terms than predicted but people filed less (recall). Supports: filing is deferred when it costs a decision.
- Dabbish & Kraut 2006, CSCW [V-CR]. Email overload tracks volume and the person's own workload. Supports a volume cap.
- Bellotti et al. 2003, CHI [V-CR]. Email functions as a task manager, and items needing a decision get lost in it. Supports: an Incoming list is the same failure class.
- Boardman & Sasse 2004, CHI [V-CR]. People often do not file at all; filing takes effort that returns later. Supports: expect most queue items to be left untouched, plan for that.
- Malone 1983, TOIS 1(1) [V-CR]. Piling vs filing; filing has a cognitive cost. Classic baseline.
- Barreau & Nardi 1995, SIGCHI Bulletin 27(3), doi 10.1145/221296.221307 [V-CR]. Users prefer location-based, low-effort organising and reminding. Same direction.

Queue designs that reduce fatigue (what the sources support)
1. Batch by source and run, deliver on a schedule or breakpoint, count passively (Fitz 2019, Okoshi 2015, Kushlev 2016). Matches decision 8's "batched by source and run" and dock count.
2. Precision first, and let the user set the precision/recall trade (Kocielnik 2019, Cvach 2012). A reject-and-never-return rule (Ancker 2017).
3. Confidence threshold with an auto-accept band is supported only for exact restatements. For model-scored items the scores are uncalibrated (Zhang 2020) and an accept rate over 90% means the human step is decorative (Anthropic 2026). The safe form: auto-apply low-risk, reversible items; queue the rest; sample-audit the auto band.
4. Cap volume per day (Turan 2026 model; Dabbish & Kraut 2006).
5. Do not train auto-accept rules on plain accept history (Salerno 2026).
6. Optional cognitive forcing for the rare high-value item (Buçinca 2021).

## Topic 13: are graph and atlas views useful?

- Pirolli & Card 2005, Proc. International Conference on Intelligence Analysis [UNVERIFIED, no DOI; bibliographic records agree on title, authors, year; a search page confirmed the abstract: foraging loop and sense-making loop from a cognitive task analysis]. Supports: the unit of work is a foraging loop (search, filter, read) before the schema step. A map helps at "schematise" and "present", not at "search".
- Russell et al. 1993, INTERCHI [V-CR]. Cost structure of sensemaking: the cost is in encoding into a representation, so a representation that is built automatically moves cost to the user's reading. Supports: auto maps need a cheap read path.
- Klein, Moon, Hoffman 2006, IEEE Intelligent Systems 21(4) [V-CR]. Sensemaking is data-frame matching; frames drive what is seen. Supports: a map imposes a frame, so name the frame (community label, origin colour).
- Ghoniem, Fekete, Castagliola 2005, Information Visualization 4(2) [V-CR]. Controlled experiment: node-link beats matrices on small graphs and on path tasks; matrices win on larger or denser graphs for most other tasks (recall, around 50 nodes and up). Supports the cap and a matrix or list fallback for large communities.
- Huang, Eades, Hong 2009, Information Visualization 8(3) [V-CR]. Cognitive load, measured by task time and error, rises with layout clutter (recall). Supports caps.
- Purchase 2002, JVLC 13(5) [V-CR]. Edge crossings hurt performance most; other aesthetics matter less (recall). Supports: reduce crossings before polishing layout.
- Herman, Melançon, Marshall 2000, TVCG 6(1) [V-CR]. Survey: interaction (zoom, focus, hide) matters as much as layout.
- Furnas 1986, CHI [V-CR]. Degree-of-interest fisheye. van Ham & Perer 2009, TVCG [V-CR]: "search, show context, expand on demand" on large graphs, with a degree-of-interest function. Supports scoping a map to one repo or community with expand on demand, not a whole-graph draw. They report case studies, not a controlled comparison.
- Cockburn, Karlson, Bederson 2009, ACM Computing Surveys 41(1) [V-CR]. Review of overview+detail, zoom and focus+context studies: no form wins everywhere; focus+context can cost precision and time. Challenges: do not assume focus+context beats a plain two-pane overview + detail.
- Elmqvist & Fekete 2010, TVCG 16(3) [V-CR]. Hierarchical aggregation guidelines (preserve identity, show the aggregate's content). Supports community nodes with "n hidden" counters.
- Holten 2006, TVCG 12(5) [V-CR]; Holten & van Wijk 2009, Computer Graphics Forum 28(3) [V-CR]. Edge bundling reduces clutter for hierarchical or clustered edges; later user studies show it can reduce readability of individual edges (recall, not verified). Supports using bundling only on the aggregated view.
- Nocaj, Ortmann, Brandes 2015, JGAA 19(2) [V-CR]. Untangling hairballs by backbone extraction: keep a sparse subgraph that preserves structure. Supports an edge-confidence filter as the default hairball reducer.
- Nesbit & Adesope 2006, Review of Educational Research 76(3) [V-CR]. Meta-analysis: studying concept or knowledge maps beat reading text, with larger gains for learners who build them (recall). Schroeder et al. 2018, Educational Psychology Review 30 [V-CR]: constructing beats studying (recall). Both measure learning in school settings. Challenge: transfer to a map the user did not build is weakest; supports letting the user pin or edit.
- Eppler 2006, Information Visualization 5(3) [V-CR]. Comparison of concept maps, mind maps, diagrams, visual metaphors: each suits different tasks. Supports offering more than one view.
- Conklin 1987, IEEE Computer 20(9) [V-CR]. Disorientation and cognitive overhead are hypertext's two named problems. The nearest precedent for "lost in the graph".
- Shipman & Marshall 1999, CSCW 8 [V-CR]. Formality is a cost; users resist structuring early. Also feeds Topic 14.
- Balog & Kenter 2019, ICTIR [V-CR]. Personal knowledge graphs as a research agenda; states the evaluation problem is open. Supports: no benchmark for usefulness exists.
- Ferreira et al. 2025, arXiv:2509.20187 [V-AX]. Interviews with seven researchers using Obsidian. Graph view is one of four retrieval routes (search, tags, links, graph). The snippet does not say how often or how useful it was; not read further. This is the only PKM-tool study found.

Result for topic 13: no controlled study shows that a graph view of a personal note collection improves retrieval or understanding. The general graph-readability work supports caps, aggregation, edge filtering and expand-on-demand; it does not support a whole-vault node-link view.

## Topic 14: ontology cost for end users

Folksonomy and tagging
- Golder & Huberman 2006, J Information Science 32(2) [V-CR]. Tagging stabilised into a shared vocabulary without central control; users tag with low effort; tag frequencies converge (recall). Supports free tags and aliases as the entry path; challenges forcing a kind taxonomy at capture.
- Bergman et al. 2013, JASIST 64(10) [V-CR]. Folder versus tag preference: folders were preferred and gave better retrieval in the study (recall). Challenges "tags alone are enough".
- Civan et al. 2008 (ASIST) not verified; dropped.

Ontology engineering cost
- Simperl & Tempich 2006, OTM, "Ontology Engineering: A Reality Check" [V-CR, doi 10.1007/11914853_51]. Survey of case studies: cost is dominated by knowledge acquisition and conceptualisation; tool support is thin (recall).
- Paslaru Bontas Simperl, Tempich, Sure 2006, ISWC, ONTOCOM [V-CR, doi 10.1007/11926078_45]. A parametric cost model: cost grows with size, complexity and domain-analysis effort (recall). Supports counting minutes per accepted pack entry.
- Simperl & Luczak-Rösch 2014 (Crossref year 2013), Knowledge Eng Review 29(1) [V-CR, doi 10.1017/S0269888913000192]. Survey of collaborative ontology engineering; the main open problems are consensus and tooling. Supports a single-user, single-owner pack.
- Hendler 2001, IEEE Intelligent Systems 16(2) [V-CR]. "A little semantics goes a long way". Supports small packs with `relations` optional.
- Dimitrova et al. 2008, ISWC [V-CR]. A controlled-language tool (ROO) let domain experts author OWL ontologies with modest training (recall). Supports authoring packs in a plain format rather than OWL.
- Uschold & Grüninger 1996 [V-CR], Gruber 1993 [V-CR]. Definitions only.

Semantic desktop precedents
- Quan, Huynh, Karger 2003, ISWC, Haystack [V-CR, doi 10.1007/978-3-540-39718-2_47]. End users author semantic-web applications over one RDF store. Precedent for "unify everything in one model". No usage data (recall).
- Sauermann et al. 2006, ISWC, "Semantic Desktop 2.0: The Gnowsis Experience" [V-CR, doi 10.1007/11926078_64]. Lessons from building the system; an integration-heavy architecture (recall).
- Sauermann & Heim 2008, ISWC, "Evaluating Long-Term Use of the Gnowsis Semantic Desktop for PIM" [V-CR, doi 10.1007/978-3-540-88564-1_30]. Two-month case study, 8 participants; 2 still using after two years. Simple has-Part and is-related relations sufficed for filing and re-finding; interviews gave insight while questionnaires and logs did not (from search summary). Supports: a very small relation set is enough; challenges any measure of a pack richer than that. Closest published evidence to TyLog and it is n = 8.
- Cheyer, Park, Giuli 2005, "IRIS: Integrate. Relate. Infer. Share.", Semantic Desktop Workshop, CEUR-WS Vol-175 [V-WEB via search; proceedings page not fetched]. A personal map built from email, calendar, browser inside SRI's CALO project; sharing across users was future work.
- Groza et al. 2007, "The NEPOMUK Project - On the way to the Social Semantic Desktop", I-Semantics 2007 [UNVERIFIED: page range and author order differ across records]. Project aim and architecture, no adoption data.
- Handa 2015-03-13, blog "KDE and the Semantic Desktop", vhanda.in [V-WEB, fetched]. The post-mortem from the KDE side: "Due the complexity and high costs very few applications actually embraced this idea"; "Having a huge central store was limiting, and using RDF just made it harder"; "Nepomuk was almost always optional, and not part of the core feature set"; "The Semantic Desktop as it was envisioned is no more." Baloo replaced it; tags, ratings and comments moved to filesystem extended attributes. First-hand, but one developer's account. LWN (Articles 817365/817367) also discusses funding and staffing [seen in search only, not fetched].
- Jilek et al. 2023, arXiv:2308.01732 [V-AX]. DFKI retrospective of a decade of personal knowledge assistants, including the Gnowsis lineage. Abstract only; not read for lessons.
- Karger and colleagues' later Haystack lessons: no primary source found.

Why the precedents did not reach mainstream use (what the sources support): cost of the shared store and index (Handa), applications treating it as optional (Handa), the user paying the structuring cost before seeing value (Shipman & Marshall 1999; Golder & Huberman by contrast), and small evaluations (n = 8). No source I found is a formal post-mortem study.

## Effect on the memo

Decision 5, Ontology: KEEP the pack format and optional `relations` block. CHANGE: ship `code` and `memory` packs with at most about 6 relation names visible in the UI and the rest internal; Gnowsis found has-Part and is-related enough. ADD: a gate "minutes per accepted pack entry" (ONTOCOM-style cost) and a rule that the user is never asked to define a kind or relation at capture time; free tags and aliases are the entry path (Golder & Huberman), with promotion to kinds as a proposal in Incoming. ADD: a design note that the Haystack and NEPOMUK failure mode is a central store plus a heavy index; TyLog's file-first store, with a rebuildable index, is the mitigation, and the memo should say so in one line and cite Handa. KEEP "Skip OWL/FOAF"; the end-user ontology evidence supports not exposing OWL.

Decision 6, Memory lifecycle and Incoming: KEEP "exact restatements skip the LLM and are auto-applied". CHANGE: auto-apply only when the item is exact, reversible and low-risk; sample-audit the auto band (for example 5% shown in a weekly list). ADD: a per-day cap on proposals shown (start at 20) with ranking by expected value; the rest stay as a count. ADD: do not mine accept history into auto-accept rules (Salerno 2026) and do not call the human step safety (Parasuraman & Manzey). ADD: track accept rate, ignore rate, and seconds per decision per extractor@version; an accept rate above 90% on a source is a trigger to stop queueing it and audit instead (Anthropic 93%). ADD: let the user set a precision-versus-recall preference (Kocielnik).

Research question ("attention measurable"): KEEP, and make it concrete: decisions per day, median seconds per decision, accept and ignore rates, share of queue left untouched after 7 days. Boardman & Sasse and Fisher 2006 predict a large untouched share; report it, do not hide it.

Decision 8, Views: KEEP scoped repo atlas, caps, "n hidden" counters, "extractor score" label. CHANGE: default the atlas to an aggregated community view with edge filter by confidence (backbone style, Nocaj 2015); show detail on expand (van Ham & Perer); use edge bundling only on aggregated edges. ADD: a list or matrix fallback when a community exceeds about 50 nodes (Ghoniem 2005). ADD: provenance one tap from every proposal row (Vasconcelos 2023), and an optional "decide first" mode, off by default (Buçinca 2021). CHANGE the claim: say the atlas is a navigation aid for scoped questions, not a proven understanding aid. ADD a usefulness gate: in a small task study on your own vault, compare list/search against the atlas on a re-finding task, measuring time and success.

Blind-spots list: mark items 2, 13 and 14 as reviewed. Item 14 stays partly open: the only end-user semantic-desktop evidence is n = 8.

## Still unknown

- Review fatigue for personal knowledge queues: no study measures accept rate or decay over weeks for a single user's machine-proposal inbox. The agent-permission papers are about command approvals, not facts.
- Whether the 93% (later 97%) accept rate transfers to Incoming; it is vendor data on shell permissions.
- Whether a graph view helps personal re-finding. The one Obsidian interview study (n = 7) does not measure it. A controlled comparison of graph view versus search or backlinks was not found.
- Actual numbers in the studies marked (recall): Ancker, Fitz, Okoshi, Buçinca, Bansal, Vasconcelos, Kocielnik, Zhang, Ghoniem, Huang, Purchase, Holten, Nesbit, Schroeder, Fisher, Dimitrova, Simperl. Re-read each before citing a number.
- A formal post-mortem of NEPOMUK. Only Handa's blog and forum or LWN accounts were found; funding, staffing and performance explanations are not separated.
- Whether Bergman 2013 (folders preferred) applies when tags are machine-suggested.
- Evidence on human oversight of LLM agents is 2026 arXiv, mostly not peer-reviewed; two of five were read at search-summary level.
- Not searched: reviewer agreement and second-reviewer designs; selective classification and deferral (Geifman & El-Yaniv, arXiv:1705.08500 [V-AX]; id verified, not read) as an auto-accept mechanism.

## References

Format: authors (year). Title. Venue. Identifier. Status.

1. Ancker, J. S. et al. (2017). Effects of workload, work complexity, and repeated alerts on alert fatigue in a clinical decision support system. BMC Medical Informatics and Decision Making 17:36. doi:10.1186/s12911-017-0430-8. V-CR (first author not returned by Crossref; title, year match).
2. Anthropic (2026-03-25). Claude Code auto mode. anthropic.com/engineering/claude-code-auto-mode. V-WEB.
3. Bainbridge, L. (1983). Ironies of automation. Automatica 19(6). doi:10.1016/0005-1098(83)90046-8. V-CR.
4. Balog, K., Kenter, T. (2019). Personal Knowledge Graphs: A Research Agenda. ICTIR. doi:10.1145/3341981.3344241. V-CR.
5. Bansal, G. et al. (2021). Does the Whole Exceed its Parts? CHI. doi:10.1145/3411764.3445717. V-CR.
6. Barreau, D., Nardi, B. (1995). Finding and reminding. SIGCHI Bulletin 27(3). doi:10.1145/221296.221307. V-CR.
7. Bellotti, V. et al. (2003). Taking email to task. CHI. doi:10.1145/642611.642672. V-CR.
8. Bergman, O. et al. (2013). Folder versus tag preference in personal information management. JASIST 64(10). doi:10.1002/asi.22906. V-CR.
9. Boardman, R., Sasse, M. A. (2004). "Stuff goes into the computer and doesn't come out". CHI. doi:10.1145/985692.985766. V-CR.
10. Buçinca, Z., Malaya, M. B., Gajos, K. Z. (2021). To Trust or to Think. CSCW. doi:10.1145/3449287. V-CR.
11. Cheyer, A., Park, J., Giuli, R. (2005). IRIS: Integrate. Relate. Infer. Share. Semantic Desktop Workshop, CEUR-WS Vol-175. ceur-ws.org/Vol-175. V-WEB (search result).
12. Civan et al. (2008): dropped, unverified.
13. Cockburn, A., Karlson, A., Bederson, B. (2009). A review of overview+detail, zooming, and focus+context interfaces. ACM Computing Surveys 41(1). doi:10.1145/1456650.1456652. V-CR.
14. Conklin, J. (1987). Hypertext: An Introduction and Survey. Computer 20(9). doi:10.1109/MC.1987.1663693. V-CR.
15. Cvach, M. (2012). Monitor alarm fatigue: an integrative review. Biomed Instrum Technol 46(4). doi:10.2345/0899-8205-46.4.268. V-CR.
16. Dabbish, L., Kraut, R. (2006). Email overload at work. CSCW. doi:10.1145/1180875.1180941. V-CR.
17. Dimitrova, V. et al. (2008). Involving Domain Experts in Authoring OWL Ontologies. ISWC. doi:10.1007/978-3-540-88564-1_1. V-CR.
18. Elmqvist, N., Fekete, J.-D. (2010). Hierarchical Aggregation for Information Visualization. IEEE TVCG. doi:10.1109/TVCG.2009.84. V-CR.
19. Eppler, M. (2006). A Comparison between Concept Maps, Mind Maps, Conceptual Diagrams, and Visual Metaphors. Information Visualization 5(3). doi:10.1057/palgrave.ivs.9500131. V-CR.
20. Ferreira, J. J. et al. (2025). How People Manage Knowledge in their "Second Brains". arXiv:2509.20187. V-AX.
21. Fisher, D. et al. (2006). Revisiting Whittaker & Sidner's "email overload" ten years later. CSCW. doi:10.1145/1180875.1180922. V-CR.
22. Fitz, N. et al. (2019). Batching smartphone notifications can improve well-being. Computers in Human Behavior. doi:10.1016/j.chb.2019.07.016. V-CR.
23. Furnas, G. (1986). Generalized fisheye views. CHI. doi:10.1145/22339.22342. V-CR.
24. Geifman, Y., El-Yaniv, R. (2017). Selective Classification for Deep Neural Networks. arXiv:1705.08500. V-AX, not read.
25. Ghoniem, M., Fekete, J.-D., Castagliola, P. (2005). On the readability of graphs using node-link and matrix-based representations. Information Visualization 4(2). doi:10.1057/palgrave.ivs.9500092. V-CR.
26. Golder, S., Huberman, B. (2006). Usage patterns of collaborative tagging systems. J Information Science 32(2). doi:10.1177/0165551506062337. V-CR.
27. Green, B. (2022). The flaws of policies requiring human oversight of government algorithms. Computer Law & Security Review. doi:10.1016/j.clsr.2022.105681. V-CR.
28. Green, B., Chen, Y. (2019). The principles and limits of algorithm-in-the-loop decision making. CSCW. doi:10.1145/3359152. V-CR.
29. Groza, T. et al. (2007). The NEPOMUK Project - On the way to the Social Semantic Desktop. I-Semantics. UNVERIFIED (details differ across records).
30. Gruber, T. (1993). A translation approach to portable ontology specifications. Knowledge Acquisition 5(2). doi:10.1006/knac.1993.1008. V-CR.
31. Handa, V. (2015-03-13). KDE and the Semantic Desktop. vhanda.in/blog/2015/03/kde-and-the-semantic-desktop. V-WEB.
32. Hendler, J. (2001). Agents and the Semantic Web. IEEE Intelligent Systems 16(2). doi:10.1109/5254.920597. V-CR.
33. Herman, I., Melançon, G., Marshall, M. S. (2000). Graph visualization and navigation in information visualization: a survey. IEEE TVCG 6(1). doi:10.1109/2945.841119. V-CR.
34. Holten, D. (2006). Hierarchical Edge Bundles. IEEE TVCG 12(5). doi:10.1109/TVCG.2006.147. V-CR.
35. Holten, D., van Wijk, J. (2009). Force-Directed Edge Bundling for Graph Visualization. Computer Graphics Forum. doi:10.1111/j.1467-8659.2009.01450.x. V-CR.
36. Horvitz, E. (1999). Principles of mixed-initiative user interfaces. CHI. doi:10.1145/302979.303030. V-CR.
37. Huang, W., Eades, P., Hong, S.-H. (2009). Measuring effectiveness of graph visualizations: a cognitive load perspective. Information Visualization 8(3). doi:10.1057/ivs.2009.10. V-CR.
38. Jilek, C. et al. (2023). Towards Self-organizing Personal Knowledge Assistants in Evolving Corporate Memories. arXiv:2308.01732. V-AX.
39. Klein, G., Moon, B., Hoffman, R. (2006). Making Sense of Sensemaking 1. IEEE Intelligent Systems 21(4). doi:10.1109/MIS.2006.75. V-CR.
40. Kocielnik, R., Amershi, S., Bennett, P. (2019). Will You Accept an Imperfect AI? CHI. doi:10.1145/3290605.3300641. V-CR.
41. Kushlev, K., Proulx, J., Dunn, E. (2016). "Silence Your Phones". CHI. doi:10.1145/2858036.2858359. V-CR.
42. Lee, J., See, K. (2004). Trust in Automation: Designing for Appropriate Reliance. Human Factors 46(1). doi:10.1518/hfes.46.1.50_30392. V-CR.
43. Malone, T. (1983). How do people organize their desks? ACM TOIS 1(1). doi:10.1145/357423.357430. V-CR.
44. Michael, A. E. et al. (2026). How Agents Ask for Permission. arXiv:2607.13718. V-AX, summary only.
45. Mitchell, M. et al. (2026). AI Agents Push Humans Out of the Loop. arXiv:2608.23642. V-AX.
46. Mosier, K. et al. (1998). Automation Bias: Decision Making and Performance in High-Tech Cockpits. Int J Aviation Psychology 8(1). doi:10.1207/s15327108ijap0801_3. V-CR.
47. Mozannar, H. et al. (2022). Reading Between the Lines: Modeling User Behavior and Costs in AI-Assisted Programming. arXiv:2210.14306. V-AX.
48. Nesbit, J., Adesope, O. (2006). Learning With Concept and Knowledge Maps: A Meta-Analysis. Review of Educational Research 76(3). doi:10.3102/00346543076003413. V-CR.
49. Nocaj, A., Ortmann, M., Brandes, U. (2015). Untangling the Hairballs of Multi-Centered, Small-World Online Social Media Networks. JGAA 19(2). doi:10.7155/jgaa.00370. V-CR.
50. Okoshi, T. et al. (2015). Reducing users' perceived mental effort due to interruptive notifications in multi-device mobile environments. UbiComp. doi:10.1145/2750858.2807517. V-CR.
51. Parasuraman, R., Manzey, D. (2010). Complacency and Bias in Human Use of Automation. Human Factors 52(3). doi:10.1177/0018720810376055. V-CR.
52. Parasuraman, R., Riley, V. (1997). Humans and Automation: Use, Misuse, Disuse, Abuse. Human Factors 39(2). doi:10.1518/001872097778543886. V-CR.
53. Paslaru Bontas Simperl, E., Tempich, C., Sure, Y. (2006). ONTOCOM. ISWC. doi:10.1007/11926078_45. V-CR.
54. Pirolli, P., Card, S. (2005). The sensemaking process and leverage points for analyst technology as identified through cognitive task analysis. Proc. International Conference on Intelligence Analysis. UNVERIFIED (no DOI).
55. Purchase, H. (2002). Metrics for graph drawing aesthetics. JVLC 13(5). doi:10.1006/jvlc.2002.0232. V-CR.
56. Quan, D., Huynh, D., Karger, D. (2003). Haystack: A Platform for Authoring End User Semantic Web Applications. ISWC. doi:10.1007/978-3-540-39718-2_47. V-CR.
57. Russell, D. et al. (1993). The cost structure of sensemaking. INTERCHI. doi:10.1145/169059.169209. V-CR.
58. Salerno, L. et al. (2026). Let the Agent Do It? arXiv:2610.06047. V-AX.
59. Sauermann, L. et al. (2006). Semantic Desktop 2.0: The Gnowsis Experience. ISWC. doi:10.1007/11926078_64. V-CR.
60. Sauermann, L., Heim, D. (2008). Evaluating Long-Term Use of the Gnowsis Semantic Desktop for PIM. ISWC. doi:10.1007/978-3-540-88564-1_30. V-CR.
61. Schroeder, N. et al. (2018). Studying and Constructing Concept Maps: a Meta-Analysis. Educational Psychology Review 30. doi:10.1007/s10648-017-9403-9. V-CR (Crossref issued 2017 online).
62. Shipman, F., Marshall, C. (1999). Formality Considered Harmful. CSCW 8. doi:10.1023/A:1008716330212. V-CR.
63. Simperl, E., Luczak-Rösch, M. (2014). Collaborative ontology engineering: a survey. Knowledge Eng Review 29(1). doi:10.1017/S0269888913000192. V-CR (Crossref issued 2013).
64. Simperl, E., Tempich, C. (2006). Ontology Engineering: A Reality Check. OTM. doi:10.1007/11914853_51. V-CR.
65. Skitka, L., Mosier, K., Burdick, M. (1999). Does automation bias decision-making? IJHCS 51(5). doi:10.1006/ijhc.1999.0252. V-CR.
66. Turan, E. (2026). Oversight Has a Capacity. arXiv:2606.08919. V-AX.
67. Uschold, M., Gruninger, M. (1996). Ontologies: principles, methods and applications. Knowledge Eng Review 11(2). doi:10.1017/S0269888900007797. V-CR.
68. van Ham, F., Perer, A. (2009). "Search, Show Context, Expand on Demand". IEEE TVCG. doi:10.1109/TVCG.2009.108. V-CR.
69. Vasconcelos, H. et al. (2023). Explanations Can Reduce Overreliance on AI Systems During Decision-Making. CSCW. doi:10.1145/3579605. V-CR.
70. Wang, P. et al. (2026). Reframing LLM Agent Security as an Agent-Human Interaction Problem. arXiv:2605.24309. V-AX, summary only.
71. Yin, M., Vaughan, J. W., Wallach, H. (2019). Understanding the Effect of Accuracy on Trust in Machine Learning Models. CHI. doi:10.1145/3290605.3300509. V-CR.
72. Zhang, Y., Liao, Q. V., Bellamy, R. (2020). Effect of confidence and explanation on accuracy and trust calibration in AI-assisted decision making. FAT*. doi:10.1145/3351095.3372852. V-CR.
73. Zhong, S. W. et al. (2026). Don't Let AI Agents YOLO Your Files. arXiv:2604.13536. V-AX, summary only.
