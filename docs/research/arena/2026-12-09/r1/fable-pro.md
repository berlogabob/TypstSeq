Sources read and code claims checked; opening follows.

Citations: "memo" is `docs/plans/2026-12-09-tylog-agent-memo/README.md`. Research files are named by their suffix under `docs/research/2026-12-09-`. Code is cited as path:line.

# PRO opening

## Decision 1. Store: one shared core DB
**Position: keep.**
- **The split is real today.** The app owns the drift schema (`lib/database/tylog_database.dart:308`, valid-time edges at `:58-59`, FTS5 at `:1248`), and only files under `lib/` import it (10 importers, grep).
- **Agents get a weaker search than the human.** The CLI and MCP read `_index/index.json` (`packages/tylog_core/lib/src/vault.dart:28`). The MCP `search` is a text scan capped at 50 matches (`packages/tylog_core/bin/mcp.dart:139-141`), while the app fuses keyword and vector ranks (`lib/retrieval/hybrid_search.dart:62-98`).
- **The alternative is the known failure.** Every surveyed memory system except LangMem needs a server or a graph/vector DB (`agent-memory-systems.md` §3). Handa's semantic-desktop post-mortem blames "a huge central store", and a file-first vault with a rebuildable index is named as the mitigation (`blind-hci-attention.md`, Topic 14 and "Effect on the memo").
- **Cross-source `why` needs one DB** (`code-atlas-tools.md` §3(b)).
- **The review agrees:** "Decision 1: keep" (`blind-privacy-sync-retrieval.md`, "Effect on the memo").
- **Risk:** one DB holds every agent's rows, so recall must filter by reader before ranking (`blind-security-scopes.md`, Decision 7). A DB per agent would isolate by construction but break cross-source `why` (opinion).

## Decision 2. Reproducibility
**Position: keep the primitive and the synced cache.**
- **The worker already works this way.** It skips when `content_sha` and the prompt version match (`tool/enrich_worker.py:573`), writes temp-then-rename (`:596-598`), records the model (`:593`) and runs at temperature 0 (`:448`).
- **The memo's two gaps are accurate.** The skip test ignores the model, and the output depends on candidates chosen at `:579-580`.
- **The theory fits.** Build systems key results on input hashes, and wrong results come from a key that omits an input (Mokhov et al., `literature-and-vocabularies.md` §3.1).
- **Syncing is forced for LLM, OCR and ASR output.** These are not repeatable even at temperature 0 (Atil 2024, `blind-method-evaluation.md` Topic 9), so without sync each device would hold different facts.
- **The repo already gates this class of claim** (`packages/tylog_core/test/rederive_equivalence_test.dart:8-11`).
- **Concede:** the wording becomes "replay determinism". The literature report already said the gate "holds only because outputs are cached" (§3.1).

## Decision 3. Sources
**Position: keep.**
- **Incremental re-derivation is nearly free.** The fetcher already has the commit pin (`lib/github/mount_fetcher.dart:77-78`), a git blob hash per file (`:192-195`) stored in the mount manifest (`:125-131`), safe unzip (`:163-169`) and the 20/500 MB caps (`:179-183`).
- **Only the app can refresh a mount today.** The fetcher sits in `lib/`, while the mount model is already in `packages/tylog_core/lib/src/mounts.dart`.
- **Opt-in agent modes match the best products.** Notion memory is off by default for custom agents, and Capacities has real read/write scopes (`second-brain-ux.md` §1.3, §1.6). The security review says "Decision 3, memory mode: keep".
- **Append-only episodes avoid two known defects:** Letta's whole-block overwrite (`agent-memory-systems.md`, Letta) and Hindsight's "blurs evidence and inference" (`literature-and-vocabularies.md` §3.2).
- **The seeds exist:** `save_conversation`, `upsert_record` with a required `owner`, and `propose_mention` (`mcp.dart:13-105`).
- **Risk:** "every common file type" is wide. The SourceVersions and Chunks tables already exist (`tylog_database.dart:91-154`); I did not verify each extractor.

## Decision 4. Extractors
**Position: keep.**
- **Static structure first is right.** 39,372 of 39,999 graphify edges on this repo are EXTRACTED, which is 98.4% (`code-atlas-tools.md` §2). The report's own "99.7%" line does not match its table.
- **LLMs are the wrong tool for call graphs.** Static tools beat 24 LLMs on call-graph generation (Venkatesh 2024, `blind-code-linking.md` Topic 4).
- **The language order follows the code.** Dart is 17,669 of 22,142 code nodes (§2).
- **The note-to-symbol edge is the differentiator.** No tool has it (`code-atlas-tools.md` §3(b)).
- **It is feasible for explicit mentions.** RecoDoc reaches 96% precision and recall on code-like terms (Dagenais and Robillard 2012, read in full, `blind-code-linking.md` Topic 3).
- **Prose mentions are weak, and the memo planned for that.** F1 is 0.2–0.55 (LiSSA), which is why the edge carries a score and a superseding human Decision.
- **Cost:** tree-sitter is a new dependency. `packages/typst_flutter/rust/Cargo.toml` has none today (grep).

## Decision 5. Ontology
**Position: keep.**
- **The `relations` block formalises what packs already express.** Slots already carry type, range, domain and a maximum (`packages/tylog_core/lib/src/ontology.dart:13-15`).
- **Two packs and the HermiT script exist** (`docs/ontology/`, `tool/ontology_hermit_check.py`).
- **Export-only RDF is the lesson of the precedent.** "Using RDF just made it harder" (Handa, `blind-hci-attention.md` Topic 14), and PROV-O is a mapping target, not a store (Missier 2013, `literature-and-vocabularies.md` §3.1).
- **The vocabulary picks rest on checked status.** PROV-O and SKOS are frozen Recommendations; OWL-Time is still a draft (§4.2).

## Decision 6. Memory lifecycle
**Position: keep the core, which is episodes, promotion by Decision, human over agent, and bitemporal facts.**
- **Bitemporal fields follow the only system that has them.** Graphiti's fields were checked in `edges.py` (memo, "Spot-checked"), and the idea goes back to Snodgrass and Ahn 1985 (`literature-and-vocabularies.md` §3.3).
- **The human gate is the novelty.** No surveyed system documents an approval queue or a human-over-agent rule (`agent-memory-systems.md` §3), and no peer-reviewed study of one exists (`literature-and-vocabularies.md` §3.5).
- **It extends an accepted rule.** ADR 0002 already says "LLMs and rules only propose" (`docs/adr/0002-knowledge-states.md`).
- **No hard delete for agents is justified.** Mem0 has a silent-delete report [S19], and Graphiti ships hard-delete tools beside a never-delete policy (`agent-memory-systems.md`, "Avoid").
- **The visibility rule gained precedent.** It is Denning's lattice join (`blind-security-scopes.md` Topic 8).
- **Review fatigue is the thesis measurement, not a flaw.** The research question asks whether attention is measurable (`docs/thesis/conceptual-model.md`). The tools exist: ignore rate and latency (`tool/decision_metrics.py:1-6`), accept rate over time (`tool/enrich_learning.py:1-6`).
- **Concede:** human approval is not a safety property (Parasuraman and Manzey 2010, `blind-hci-attention.md` Topic 2).

## Decision 7. Query
**Position: keep fixed verbs and budget tiers.**
- **Fewer tools select better.** Selection accuracy is 13.62% with all tools in the prompt against 43.13% with retrieval (RAG-MCP, `blind-privacy-sync-retrieval.md` Topic 11). Hindsight exposes over 40 tools (`agent-memory-systems.md` R2).
- **No surveyed system needs a query language** (same section). CodexGraph is the counter-example (`literature-and-vocabularies.md` §3.4); the CLI SQL views cover that need.
- **Reciprocal rank fusion is already built, with k = 60** (`hybrid_search.dart:65-78`), so "keep RRF" costs nothing.
- **Budget tiers are consistent with the evidence,** though this exact tiering is unmeasured (Lost in the Middle, RAPTOR; same report).
- **Tightening:** the current MCP already has 11 tools (`mcp.dart:13-151`). The mode picker should gate the tool list per agent, or the surface reaches about 20 (opinion).

## Decision 8. Views
**Position: keep.**
- **Scoped, capped maps match the readability evidence** (van Ham and Perer 2009; Ghoniem 2005, `blind-hci-attention.md` Topic 13).
- **Batching and a passive dock count are supported** (Fitz 2019, Okoshi 2015), and so is "a rejection never returns" (Ancker 2017; same report, Topic 2).
- **The "extractor score" label is right.** Confidence scores calibrate trust only slightly (Zhang 2020).
- **Inline provenance is open space.** No product shows it (`second-brain-ux.md` §2.3).
- **Risk:** explanations can raise acceptance of wrong answers too (Bansal 2021), so accept speed must be logged.

## Decision 9. Gates
**Position: keep four gate families and our own numbers.**
- **Vendor numbers are not comparable** (`agent-memory-systems.md` §2).
- **Gates plus demonstration is an accepted evaluation pair for systems work** (Olsen 2007, Ledo 2018, `blind-method-evaluation.md` Topic 6).
- **The memo never treated parity as proven.** It marks the targets "unmeasured guesses" and lists graphify's byte-identity under "Still open".
- **Concede:** parity measures consistency, not correctness (`blind-code-linking.md` Topic 4).

## Review summary: decisions that would change
One item reverses a decision. The rest add a field, a rule, a gate or wording.

| Change | PRO position | Reason |
|---|---|---|
| D2: replay-determinism wording, write-once files | Accept | Atil 2024. The worker already writes atomically (`enrich_worker.py:596-598`). |
| D2: recompute AST output per device | Contest | "Same key, two values" cannot occur for a deterministic extractor. The report calls the phone path an "open question". One bundle per mount and commit fixes the file count (opinion). The P30 measurement decides. |
| D4: explicit/prose split, repo scope, pin Leiden | Accept | RecoDoc against LiSSA; Traag 2019. It is ADR 0002's auto-or-proposed rule applied to code. |
| D5: about 6 visible relations, tags first, RDF export only | Accept as a UI default | The memo already says both. The "6" rests on n = 8 (Sauermann and Heim 2008). |
| D6: `origin_trust`, quarantined consolidator, private successors, pinned as declassification | Accept | MINJA, CaMeL (`blind-security-scopes.md`). The worker call is already tool-free and parsed (`enrich_worker.py:581-582`). |
| D6: reader-set labels | Accept the join rule, not a new label model | The report allows "the pair of enums plus agent list". The memo's `agent` and `visibility` fields carry that; add a human-only top value. Myers–Liskov is cited from background only. |
| D6: `erase` with tombstones and device acks | Accept | Nextcloud keeps versions and trash (docs read, `blind-privacy-sync-retrieval.md`). |
| D6: `subjects` field | Defer | The report's own erase accepts an entity id. Mention to Link to Entity already answers "everything about X" (`conceptual-model.md`). The legal texts are unverified. |
| D6: daily cap, accept-rate audit | Accept as logged metrics | The reports call 20 a guess, and the 93% is vendor data on shell prompts. |
| D7: reader filter, ablation, verbs as a design choice | Accept | None changes the verb set. |
| D8: navigation aid, list fallback | Accept | The thesis already defines Atlas as "How do I find my way" (`conceptual-model.md`). The 50-node figure is marked "(recall)". |
| D9: hand-labelled sample and traces | Accept, sized down | 139 edges for each of 36 strata is about 5,000 labels (my arithmetic). Label only calls and references, which are 7,491 of 39,999 edges; defines, imports and contains are syntactic. |
| D9: gold set, injection and scope-leak tests, pre-registration | Accept | The thesis already plans a 100–200 item gold set. |
| D9: community stability, graph against list | Report first, gate later | The literature gives no threshold, and n = 1. |
| Thesis: design science research | Accept | It is framing, not design. |

Not checked: the origin filter in graph code (cited from `conceptual-model.md` only), the non-code extractors, and any research source beyond what the reports quote.

## Summary
1. All nine decisions stand; the review reverses only one point (phone replay of AST output), and the evidence does not force that reversal.
2. The design builds on code that exists: schema 9, the enrich cache, mount pins and blob hashes, RRF, and the decision metrics.
3. The contribution is the Decision ledger plus readable files plus provenance; no surveyed system or paper has the human promotion gate.
4. Conceded: replay-determinism wording, parity as a consistency check, human approval is not safety, and the explicit/prose split.
5. Contested or deferred: per-device AST recompute, the `subjects` field, a full reader-set label model, and the 5,000-edge labelling load.
