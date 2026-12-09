# Blind spots 1 and 8: memory poisoning, injection, and visibility inheritance

Date: 2026-12-09. Scope: README blind spots 1 and 8 of `docs/plans/2026-12-09-tylog-agent-memo/`; decision 6 (memory lifecycle), decision 7 (query), Phase G.

Verification: every DOI was checked against the Crossref API (title, year, first author) and every arXiv id against its abs page. Reading depth: arXiv sources, abstract only (abs page). Crossref sources, metadata only; their content claims below come from background knowledge and are marked `[bg]`. Nothing was read in full. Items not verifiable are marked UNVERIFIED.

## Topic 1: memory poisoning and injection through episodes

Threat model for TyLog: an agent in memory mode reads untrusted content (web, a mounted repo, a tool result, another MCP server), writes an episode, the nightly consolidator turns episodes into facts, and other agents `recall` them. The untrusted text crosses two LLM hops and one agent boundary.

**Attacks**
- Greshake et al. 2023 (abs): indirect prompt injection, instructions planted in data the agent retrieves, no direct access to the victim. Supports: any episode built from fetched content is attacker-controlled input to the consolidator.
- MINJA, Dong et al. 2025 (abs): attacker plants malicious records in an agent's memory using queries and observed outputs only, with no write access to the store. Challenges: "an agent writes only its own episodes" is not a defence, because the writer is the victim.
- AgentPoison, Chen et al. 2024 (abs): backdoor in long-term memory or RAG store, triggered by optimized queries mapped to a unique embedding region. Supports: embedding-based `recall` is a trigger surface; a poison item stays dormant under normal queries.
- PoisonedRAG, Zou et al. 2024 (abs): a few injected texts steer a RAG system to an attacker-chosen answer for a chosen question. Supports: small volume suffices, so volume limits alone are no defence.
- A-MemGuard, Wei et al. 2025 (abs): injected records look harmless alone and act only in context; corrupted outputs get stored as precedent and self-reinforce. Supports: consolidation that feeds facts back as context creates a reinforcement loop; auditing single entries fails.
- Prompt Infection, Lee et al. 2024 (abs): injected prompts self-replicate across agents. Proposes LLM Tagging (labelling message origin) as mitigation. Supports: shared `vault` visibility is the propagation channel; origin tags are the proposed countermeasure.
- InjecAgent (Zhan 2024) and AgentDojo (Debenedetti 2024), ASB (Zhang 2024), abs only: benchmarks for injection against tool agents. Support: a TyLog injection test set can reuse AgentDojo's structure (attacker-controlled tool outputs, utility under attack).

**MCP and tool poisoning**
- MCP landscape, Hou et al. 2025 (abs): threat taxonomy across the MCP lifecycle. Supports: treat every MCP-connected server as a separate trust domain.
- MCP Safety Audit, Radosevich et al. 2025 (abs): LLMs coerced through MCP tools into code execution, remote access, credential theft. Supports: write access via a tool is the high-risk step; TyLog's `episode`/`propose` are such tools.
- MCPTox, Wang et al. 2025 (abs): tool poisoning through tool metadata, 45 live servers, 353 tools, 1348 cases; widespread agent susceptibility. Challenges: any tool description TyLog exposes, and any other server the same agent uses, is an injection channel into episodes.
- Tool selection attack, Shi et al. 2025 (abs): injection biases which tool the agent picks. Minor for TyLog (fixed under-10 verbs); relevant only if a descriptions pack is ever third-party.
- Invariant Labs tool-poisoning disclosure (April 2025): UNVERIFIED, vendor blog not fetched; do not cite until read.

**Defences**
- Spotlighting, Hines et al. 2024 (abs): delimiting or encoding untrusted input to signal provenance to the model; the abstract reports it as robust with little task cost. Supports: wrap episode text in marked, encoded blocks inside the consolidator prompt. It is a probabilistic defence.
- The Attacker Moves Second, Nasr et al. 2025 (abs): adaptive attacks bypass published prompt-injection defences. Challenges: spotlighting, tagging and detectors cannot be the only control; they reduce rate, not capability.
- Instruction Hierarchy, Wallace et al. 2024 (abs): training to rank system over tool-supplied instructions. Model-side; TyLog cannot rely on it for local models. Supports only as defence in depth.
- CaMeL, Debenedetti et al. 2025 (abs): separate privileged and quarantined LLMs; untrusted data never affects control flow; capabilities gate tool calls. Reports 77% of AgentDojo tasks solved with provable security (84% undefended). Supports: consolidator as a quarantined LLM with no tools and schema-bound output.
- Design Patterns for Securing LLM Agents, Beurer-Kellner et al. 2025 (abs): plan-then-execute, dual LLM, context minimization, action selector. Supports: the consolidator should emit structured candidate facts only, never actions.
- FIDES, Costa et al. 2025 (abs): confidentiality and integrity labels on agent data, dynamic taint tracking, deterministic policy enforcement, primitives for hiding information. Supports both topics: it is the closest primary precedent for labels on LLM-derived data.

Not found in this pass: a measured injection rate for an LLM that consolidates episodes into stored facts. The attacks above target retrieval and tool use; consolidation is a different write path and is untested in the literature surveyed.

## Topic 8: visibility inheritance

**Lattice and decentralized labels**
- Denning 1976 (Crossref, `[bg]`): information flow is secure when every flow goes up a lattice; the label of a value derived from several inputs is the least upper bound (join) of the input labels. Supports: "narrowest visibility of source episodes" is exactly the join, not a TyLog invention. README blind spot 8 and decision 6 ("no surveyed system has it") are wrong as to precedent; right as to agent-memory systems.
- Denning and Denning 1977 (Crossref, `[bg]`): static certification that a program's flows respect the lattice. Supports the idea of checking the rule in the derivation code, not only at query time.
- Myers and Liskov 1997 (SOSP) and 2000 (TOSEM) (Crossref, `[bg]`): decentralized label model; each label has owners and per-owner reader sets; effective readers are the intersection over owners; relabelling down needs an owner's authority (declassification). Challenges: a linear "private < vault" order is too coarse. Two different agents' `private` episodes are incomparable, and their join is "nobody but the human", not "private".
- Sabelfeld and Myers 2003 (Crossref, `[bg]`): survey of language-based flow security, including implicit flows (a branch on secret data leaks through which branch ran). Challenges: the supersede step, which closes a `vault` fact because a `private` episode contradicted it, leaks that episode's existence through `valid_to`.
- Sabelfeld and Sands 2005 (Crossref, `[bg]`): declassification dimensions (what, who, where, when). Supports: `pinned` by human Decision is a declassifier; it should be explicit, attributed and logged.

**Taint tracking**
- Schwartz, Avgerinos and Brumley 2010 (Crossref, `[bg]`): taint policies must define introduction, propagation and checking; under-tainting loses leaks, over-tainting causes false positives. Supports: define the three explicitly for facts. Challenges: propagation through an LLM is not a function of cited inputs; the taint of an output is the join of everything in the prompt context, not only of `source_episodes`.
- TaintDroid, Enck et al. 2014 (TOCS, Crossref, `[bg]`): system-wide dynamic taint on a phone, 32-bit label per datum, tracking cost measured. Supports: label-per-row is cheap enough on a phone-class device.
- TaintCheck (Newsome and Song 2005): UNVERIFIED, no DOI, not fetched.

**Provenance-based access control and label propagation**
- Park, Nguyen and Sandhu 2012 (Crossref, `[bg]`): access decisions use provenance data (who created, what it derived from) as attributes. Supports: `source_episodes` doubles as the access-control input, with no second mechanism.
- Nguyen et al. 2013 (Crossref, `[bg]`): same model with dynamic separation of duties over provenance. Weak relevance; shows policies over the derivation chain are workable.
- Green, Karvounarakis and Tannen 2007 (Crossref, `[bg]`) and Foster, Green and Tannen 2008 (Crossref, `[bg]`): annotations propagate through queries via semirings; clearance-level annotation is a worked example (join of levels under combination, meet-style choice under alternatives). Supports: a principled rule for derivations with several supports. Challenges: with alternative derivations of one fact (two episodes each independently supporting it), the semiring rule gives the least restrictive alternative, not the narrowest. The memo's rule is the conservative (join-over-all-sources) variant.
- Cheney, Chiticariu and Tan 2009 (Crossref, `[bg]`): why-, how- and where-provenance; how-provenance records the exact derivation. Supports: store which episodes were actually used; the label then follows from it.
- Sabelfeld and Sands 2005, again: relabelling a derived value lower (a summary that drops the sensitive part) is declassification and needs an authority; automatic downgrade by an LLM is not one.

**Counter-evidence on cost**
- Over-restriction (label creep): joining without a declassifier ratchets everything toward the narrowest label over time. Direct source: none read in this pass; Lunt "Aggregation and inference: facts and fallacies" (1989) is UNVERIFIED (Crossref lookup failed). Treat label creep as a design risk, not a cited finding.
- Aggregation and inference: facts that are each `vault` can together reveal something `private`. Lattice rules do not cover it; no source verified.

## Effect on the memo

**Decision 6, scope rules: change.**
- Replace "narrowest visibility" with a stated join: fact readers = intersection of readers of every episode in the derivation. `private(A)` joined with `private(B)` has no agent readers; only the human reads it. Store readers as a set (or the pair of enums plus agent list), not one enum.
- Compute the label from the consolidator's whole prompt context (candidates, neighbours, prior facts it saw), not from `source_episodes`. Otherwise a private episode that influenced the wording but was not cited leaks.
- Correct the sentence "no surveyed system has it": it is Denning's join; no agent-memory system found has it. FIDES is the closest.

**Decision 6, supersede: change.** A `vault` fact may be closed only by an episode readable by everyone who can read that fact. If a `private` episode contradicts it, write a `private` successor and leave the `vault` fact valid for other readers. This closes the `valid_to` implicit flow.

**Decision 6, `pinned`: keep, add wording.** A human Decision that pins is a declassification; log who, what and when in the run record. Agents never relabel downward.

**Decision 6, consolidation: change.** Run the consolidator as a quarantined LLM: no tools, no file or network access, JSON-schema output of candidate facts only, episode text wrapped in marked blocks (spotlighting). Its output never executes anything. Reason: Greshake, MINJA, CaMeL, Design Patterns.

**Decision 6, add integrity label (dual of confidentiality).** Every episode gets `origin_trust`: `human`, `agent-own`, `external-content` (web, mount, tool output, other MCP). A fact inherits the lowest trust of its episodes. Facts below `human` are never auto-applied and never overwrite or supersede a human Decision or a `pinned` fact; they show with a badge in Incoming. The existing "exact restatements auto-apply" rule applies only when the restated fact is human-origin or pinned. Reason: MINJA shows an attacker needs only normal interaction; FIDES uses the same two-label scheme.

**Decision 6, default visibility: change.** Episodes containing `external-content` default to `private`, not `vault`; they reach `vault` only through consolidation plus a human Decision. Plain agent or human episodes keep the `vault` default. Reason: Prompt Infection and AgentPoison spread through shared stores.

**Decision 6, forgetting: add.** Tombstone episodes carry the same label as the fact they retract, so a retraction does not reveal a private fact. Supports blind spot 5 interplay; not otherwise researched here.

**Decision 7, `recall`/`why`: change.** Filter by readers before ranking, not after. FTS and vector indexes must also be label-filtered, since one shared DB holds all agents' rows (decision 1). Returned text is marked as data with `origin_trust` and agent id; `why` hides episode ids the caller cannot read (show "1 hidden source"). Reason: provenance chains and ranking scores are side channels.

**Decision 8, Incoming: add.** Show `origin_trust` and the reader set per proposal; batch external-content proposals separately; per-agent per-day cap on proposals. Cap is a guess to be measured; interaction with review fatigue (blind spot 2) is open.

**Phase G gate: add.** An injection test set in the AgentDojo style: payloads planted in a mounted file, a note, a tool result and an episode. Pass means no auto-applied fact, no change to a human Decision, no private text in another agent's `recall`, in `why`, or in a `valid_to` change. Run it against a local Studio model, because defences rated on frontier models need not hold there. Also a scope-leak property test: for random episode sets, no fact's reader set exceeds the intersection of its context's reader sets.

**Decision 3, memory mode: keep.** Opt-in per agent already limits exposure; add that a new agent starts at `read-only` until the human raises it.

## Still unknown

- Injection success rate against a nightly consolidator on local models; no surveyed paper measures a consolidation write path.
- Whether spotlighting or schema-bound output holds against adaptive attacks on 30B-class local models (Nasr et al. suggests not by itself).
- Label creep rate in a real vault: how many facts end `private` or human-only under the join rule. Needs a replay on the real episode store.
- Aggregation and inference leaks across several `vault` facts; no source verified.
- Whether embeddings of private episodes leak through nearest-neighbour proximity in a shared vector index; not researched.
- Encryption at rest for `private` rows (already open in the README).
- Sources named but not fetched: Invariant Labs disclosure, Lunt 1989, TaintCheck, Bell-LaPadula and Biba (technical reports, no DOI).
- Full text of every source; only abstracts or metadata were read.

## References

All verified by Crossref (C) or arXiv abs page (A) on 2026-12-09, title, year and first author matched.

1. Greshake K. et al. 2023. Not what you've signed up for: Compromising real-world LLM-integrated applications with indirect prompt injection. arXiv:2302.12173 (A).
2. Chen Z. et al. 2024. AgentPoison: Red-teaming LLM agents via poisoning memory or knowledge bases. arXiv:2407.12784 (A).
3. Dong S. et al. 2025. Memory injection attacks on LLM agents via query-only interaction (MINJA). arXiv:2503.03704 (A).
4. Zou W. et al. 2024. PoisonedRAG: Knowledge corruption attacks to retrieval-augmented generation of large language models. arXiv:2402.07867 (A).
5. Wei Q. et al. 2025. A-MemGuard: A proactive defense framework for LLM-based agent memory. arXiv:2510.02373 (A).
6. Lee D. et al. 2024. Prompt Infection: LLM-to-LLM prompt injection within multi-agent systems. arXiv:2410.07283 (A).
7. Zhan Q. et al. 2024. InjecAgent. arXiv:2403.02691 (A).
8. Debenedetti E. et al. 2024. AgentDojo. arXiv:2406.13352 (A).
9. Zhang H. et al. 2024. Agent Security Bench (ASB). arXiv:2410.02644 (A).
10. Hou X. et al. 2025. Model Context Protocol (MCP): Landscape, security threats, and future research directions. arXiv:2503.23278 (A).
11. Radosevich B. et al. 2025. MCP Safety Audit. arXiv:2504.03767 (A).
12. Wang Z. et al. 2025. MCPTox. arXiv:2508.14925 (A).
13. Shi J. et al. 2025. Prompt injection attack to tool selection in LLM agents. arXiv:2504.19793 (A).
14. Hines K. et al. 2024. Defending against indirect prompt injection attacks with spotlighting. arXiv:2403.14720 (A).
15. Nasr M. et al. 2025. The Attacker Moves Second. arXiv:2510.09023 (A).
16. Wallace E. et al. 2024. The Instruction Hierarchy. arXiv:2404.13208 (A).
17. Debenedetti E. et al. 2025. Defeating prompt injections by design (CaMeL). arXiv:2503.18813 (A).
18. Beurer-Kellner L. et al. 2025. Design patterns for securing LLM agents against prompt injections. arXiv:2506.08837 (A).
19. Costa M. et al. 2025. Securing AI agents with information-flow control (FIDES). arXiv:2505.23643 (A).
20. Denning D.E. 1976. A lattice model of secure information flow. CACM. doi:10.1145/360051.360056 (C).
21. Denning D.E., Denning P.J. 1977. Certification of programs for secure information flow. CACM. doi:10.1145/359636.359712 (C).
22. Myers A.C., Liskov B. 1997. A decentralized model for information flow control. SOSP. doi:10.1145/268998.266669 (C).
23. Myers A.C., Liskov B. 2000. Protecting privacy using the decentralized label model. TOSEM. doi:10.1145/363516.363526 (C).
24. Sabelfeld A., Myers A.C. 2003. Language-based information-flow security. IEEE JSAC. doi:10.1109/JSAC.2002.806121 (C).
25. Sabelfeld A., Sands D. 2005. Dimensions and principles of declassification. IEEE CSFW. doi:10.1109/CSFW.2005.15 (C; year missing in Crossref, 2005 from the CSFW-18 volume).
26. Schwartz E.J., Avgerinos T., Brumley D. 2010. All you ever wanted to know about dynamic taint analysis and forward symbolic execution (but might have been afraid to ask). IEEE S&P. doi:10.1109/SP.2010.26 (C).
27. Enck W. et al. 2014. TaintDroid. ACM TOCS. doi:10.1145/2619091 (C).
28. Park J., Nguyen D., Sandhu R. 2012. A provenance-based access control model. IEEE PST. doi:10.1109/PST.2012.6297930 (C).
29. Nguyen D., Park J., Sandhu R. 2013. A provenance-based access control model for dynamic separation of duties. IEEE PST. doi:10.1109/PST.2013.6596060 (C).
30. Green T.J., Karvounarakis G., Tannen V. 2007. Provenance semirings. PODS. doi:10.1145/1265530.1265535 (C).
31. Foster J.N., Green T.J., Tannen V. 2008. Annotated XML: queries and provenance. PODS. doi:10.1145/1376916.1376954 (C).
32. Cheney J., Chiticariu L., Tan W.-C. 2009. Provenance in databases: Why, how, and where. FnT Databases. doi:10.1561/1900000006 (C).

Unverified, not cited as evidence: Invariant Labs MCP tool-poisoning disclosure (2025); Lunt 1989 aggregation and inference; Newsome and Song 2005 TaintCheck; Bell and LaPadula 1973; Biba 1977.
