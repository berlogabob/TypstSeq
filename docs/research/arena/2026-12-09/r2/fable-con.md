Citations: "memo" is `docs/plans/2026-12-09-tylog-agent-memo/README.md`; research files are named by suffix under `docs/research/2026-12-09-`; code is path:line. "Astra" and "Fable" are the two PRO openings in `docs/research/arena/2026-12-09/r1/`. Alternatives are proposals (opinion) unless cited.

## Decision 1: Store

**Wrong**
- **Astra, "one rebuildable database per device".** The drift DB is not rebuildable. Revisions are guarded by `revisions_no_update` and `revisions_no_delete` triggers ("revisions are immutable", `lib/database/tylog_database.dart:724-739`). It also holds `OutboxEntries` (`:176-183`) and `ImportJobs` (`:194-217`), and "App-authored nodes always win" over the projection (`:879`). The Phase B gate checks search results only (memo:332), so it can pass while an unpublished edit is lost.
- **Astra, the app "already has ... edges with validity dates".** It has two columns. Outside generated code, `validFromMs`/`validToMs` appear only in the schema (`tylog_database.dart:58-59`, `:69`) and the export (`lib/database/portable_snapshot.dart:336-337`), plus one schema test (grep). Nothing writes them.
- **Fable, "the alternative is the known failure".** CON proposed no server; the r1 alternative was the existing JSON index plus a separate SQLite file. Handa's "huge central store" is one store every app must go through (blind-hci, Topic 14), which is the shape Decision 1 builds. The mitigation that report names is a rebuildable index (blind-hci, "Effect on the memo"), and the first bullet shows the index is not rebuildable.
- **Fable, "the review agrees".** That keep is one line in a review scoped to blind spots 5, 10, 11 and 15 (blind-privacy, "Effect on the memo"). It did not read the schema.

**Concede:** the MCP `search` is a substring scan capped at 50 (`packages/tylog_core/bin/mcp.dart:139-141`) and is weaker than the app's. One DB makes a cross-source `why` simpler.

**New evidence**
- 76 Dart files name `tylog_database.dart`: 15 non-generated under `lib/`, the rest tests (file-name grep; Fable counted 10 importers). The app depends on drift (`pubspec.yaml:58`); `tylog_core` has three dependencies and no SQLite (`packages/tylog_core/pubspec.yaml:9-12`). "Moves ... on plain sqlite3" (memo:54) replaces the API under all of them.
- The app does not treat the DB as its only read path: "The SQLite projection can lag synced files; keep live-vault keyword hits" (`lib/retrieval/hybrid_search.dart:156-162`).

**Alternative:** Phase B adds a read-only, desktop-only SQLite file in `tylog_core` for derived code and agent rows plus FTS. The app DB does not move. Any later merge first passes a test that an unpublished revision, a pending annotation upload and a half-finished import survive.

## Decision 2: Reproducibility

**Concede:** the skip test ignores the model and the candidates (`tool/enrich_worker.py:573`, `:579-580`). The gate wording becomes replay determinism. My r1 cost figure was stale: "about 80 s per note" (`:546-547`) is the old path, and the current one is about 3 s per day (`:446-447`). The time argument is weaker; the churn argument below is not.

**Wrong**
- **Astra, "key the actual inputs, including candidates".** Candidates come from the live index (`:541`, `:105-111`) and from the mention sidecars of the previous seven days (`recent_entity_ids`, `:489-512`). Markers and domain types also enter the prompt (`:542-543`, `:581`). So re-enriching day N changes the keys of days N+1 to N+7, and each new entity page changes keys of unchanged notes (my reading). One review session created 33 pages (`docs/thesis/2026-12-04-status-v2.typ`, "Link evidence"). The memo does not say how a Decision made on the old output carries to the new one.
- **Fable, "the repo already gates this class of claim".** `rederive_equivalence_test.dart` uses a stub inspector that returns fixed records (`packages/tylog_core/test/rederive_equivalence_test.dart:12-59`). It has no LLM. It shows the deterministic part is already gated, which is the CON alternative.
- **Fable, "without sync each device would hold different facts".** CON never proposed dropping sync. The per-note sidecar already lives in the vault folder (`enrich_worker.py:477-478`). Divergence needs two producers, and the memo puts heavy runs on the Studio (memo:77).
- **Fable's contest of per-device AST recompute.** It assumes a deterministic extractor. That is a gate not yet run, and graphify's own byte-identity is still unknown (code-atlas §3(c), step 6 and "Unknowns"). The "one bundle per mount and commit" is Fable's own (opinion). I think a per-commit bundle is rewritten on every commit, against "a changed blob re-derives only that file" (memo:61).
- **Astra, the same hash on the Mac and the P30.** This "depends on float handling in any vector step and on sort order. Test before claiming it" (blind-method, "Still unknown").

**PRO vs PRO:** Astra accepts per-device AST recompute and leaves the phone open; Fable contests it. For two outputs under one key, Astra lets the run record name the one used; the review Fable accepts picks the lowest hash (blind-privacy, "Effect on the memo", Decision 2).

**Alternative:** one producer (the Studio), so there is no divergence to resolve. Keep the sidecar and record `model`, a candidates hash and a markers hash as fields. Regenerate only on a content or prompt change or an explicit request. Each Decision stores the hash of the output it reviewed. The hash check stays in CI; the thesis reports rerun agreement over five runs (blind-method, Topic 9).

## Decision 3: Sources

**Wrong**
- **Astra, pins make "which version did this note refer to?" answerable.** Two facts in the fetcher say otherwise.
  - Refresh copies outbox-pending local files over the new snapshot and keeps their old blob ids or drops them (`lib/github/mount_fetcher.dart:99-112`), then stamps the new commit sha (`:125-131`). The directory can hold bytes that are in no commit.
  - The manifest keeps one sha, and the previous tree is deleted after the swap (`:132-141`). I found no pin history in the fetcher, so "valid_from/valid_to taken from commit pins" (memo:73) has nothing to read.
- **Fable, "incremental re-derivation is nearly free".** The file diff is free, but edges are not file-local. Astra itself says a changed blob is parsed "before dependent relationships are refreshed". The Phase C gate says "re-derives only that file" (memo:336).
- **Fable, "opt-in agent modes match the best products".** The cited products support a mode picker and an editable memory list (second-brain-ux §1.3, §1.6). None has episodes, consolidation or bitemporal facts.
- **Both, "the seeds exist".** `agent` and `owner` are free strings supplied by the caller (`mcp.dart:77`, `:23-25`). "An MCP connection binds one agent id" (memo:98) has no seed.

**Concede:** moving the fetcher into core is reasonable; the mount model is already there (`mount_fetcher.dart:8`). Fable concedes "every common file type" is wide and unverified, and neither PRO defends media or CSV.

**Unanswered:** the institutional source still has zero loan rows, unchanged at the 8 Dec re-check (status-v2, "Re-check, 8 Dec").

**Alternative:** one mount, code plus md/typ, desktop only. Append `{sha, at}` to a pin log at each refresh before any as-of claim for code. The extractor skips files with pending outbox entries. Agents get notes-assist only, with the agent id set at server launch.

## Decision 4: Extractors

**Wrong**
- **Both argue that static analysis beats an LLM** (Fable cites Venkatesh 2024). CON never proposed an LLM extractor. The r1 question is unanswered: why write a native extractor whose best gate result is parity with an installed Apache/MIT tool that already gives 39,372 EXTRACTED edges here (code-atlas §1, §2)? Fable states the cost itself: tree-sitter is a new dependency (no `Cargo.toml` has it, grep).
- **Both use RecoDoc's 96% as proof of feasibility.** That figure is for Java API docs and forum posts. "Nothing for notes yet", and "no paper studies notes" (blind-code-linking, Topic 3 "Answer" and "Still unknown"). The open number is the base rate, and neither PRO counted code-like terms in the vault.
- **Today's pipeline has no code mention type.** `propose_mention` allows person, place, organization, project and event (`mcp.dart:36-39`). Enrichment reads dailies, voice notes and screenshots (`enrich_worker.py:549-555`).
- **Fable, "the language order follows the code".** Dart is 17,669 of 22,142 code nodes. The eight listed extensions include no TS/JS, and at most 1,596 nodes are in unlisted ones (code-atlas §2; my arithmetic). TS/JS is still in tier one (memo:75).
- **The node id contains the commit** (memo:68). A re-pin changes every id, so a Decision on that id does not survive (astra-con; my reading agrees). That conflicts with "keeps human corrections across re-extraction" (memo:31).
- **SCIP is unanswered.** It gives "compiler-grade symbol identity, which tree-sitter does not" (code-atlas, SCIP section), and `scip.proto` is still unread (memo:138).

**Concede:** Fable is right that 99.7% does not match the table; 39,372 of 39,999 is 98.4%, and I repeated the wrong figure in r1. I accept the explicit/prose split and repo scoping.

**PRO vs PRO:** Astra narrows to "Dart first" and says a partition "has to earn its place"; Fable defends the whole language order.

**Alternative**
1. Spend one day counting code-like terms in the vault that match graphify `norm_label`s.
2. Import `graph.json` EXTRACTED edges, with `graphify@0.9.125` and `built_at_commit` as provenance.
3. Symbol identity is (repo, path, kind, qualified name); the commit goes in an occurrence row.
4. Group by directory tree, not communities.
5. Build a native extractor only on a measured need.

## Decision 5: Ontology

**Wrong**
- **Fable, the `relations` block "formalises what packs already express".** That is the argument against it. Slots already carry type, range, domain and max (`packages/tylog_core/lib/src/ontology.dart:12-15`). Of the memo's five relation fields (memo:79), only inverse and transitive are new. Nothing at runtime reads transitive (opinion); HermiT runs on an export (memo:344).
- **Astra, six relations is "a defensible starting limit".** The source found two relations enough, from a search summary of an n = 8 study (blind-hci, Topic 14). The memo's code list has nine (memo:70). Six matches neither.
- **Neither PRO names a consumer for the export.** "Neither is a file format ... ask which" (literature, §4.3). The status of a standard (Fable) is not demand.

**Concede:** the PROV-O mapping in the ADR, RDF as export only, and skipping OWL-Time.

**PRO vs PRO:** Astra calls six defensible; Fable says it "rests on n = 8" and accepts it only as a UI default.

**Alternative:** a mapping table and one worked PROV example in the ADR. `inverse` on slots; code relations as a fixed enum. No export, no auto-enabled packs and no new HermiT gate until the supervisor names a consumer.

## Decision 6: Memory lifecycle

**Unanswered**
- The ledger effect is zero: "An empty ledger and the held-out ledger give the same numbers" (status-v2, "Link evidence"). Fable's summary calls the ledger "the contribution" and never mentions the null. Astra's Decision 9 asks for a with-and-without-Decisions comparison, so it agrees this must be measured, but only after Phase G is built.
- The existing null is on a favourable sample. The held-out run drops only feedback for the same note and surface, with no date cutoff (`packages/tylog_core/lib/src/eval_links.dart:149-155`). Gold rows come from extracted mentions only (`:43-99`).

**Wrong**
- **Fable, review fatigue is "the thesis measurement" and the tools exist.**
  - `enrich_learning.py` counts "ignored" as shown and not yet decided, with no age window (`tool/enrich_learning.py:55-66`).
  - `decision_metrics.py` measures hours from capture to first decision (`tool/decision_metrics.py:133-145`).
  - Neither records seconds per decision, which the HCI review asks for (blind-hci, "Effect on the memo", research question). The human-seconds table has been pending since 4 Dec (status-v2, "Effort table").
- **Both, Graphiti and Snodgrass justify bitemporal facts.** That is precedent, not demand.
  - Six systems are listed with no bitemporal fields (agent-memory §5).
  - No benchmark measures as-of recall (memo:167).
  - The app's own validity columns have never been written (Decision 1 above).
  - Decision rows already carry `at` (`docs/thesis/conceptual-model.md`, "Attention and Decision"), so "what had I decided by last month" is a filter on existing rows.
- **Fable, the consolidator is "already tool-free and parsed".** A tool-free model protects control flow: "untrusted data never affects control flow" (blind-security, Topic 1, CaMeL). The risk here is content, a poisoned fact reaching another agent's recall, and quarantine does not touch that (my reading). No paper measures this write path, and spotlighting does not hold alone (blind-security, "Still unknown"). What is left is human review, which both PROs concede is not safety.
- **The whole-prompt label that Astra accepts.** Any private candidate in the prompt makes the output private. Label creep is listed as unknown (blind-security, "Still unknown"). Nobody costed consolidation per reader set (opinion).

**Concede:** no hard delete for agents; a human-only erase; a private successor is the right fix if shared facts are ever built; the Denning precedent.

**PRO vs PRO**
- **Novelty.** Astra: "a credible gap ... no need to claim worldwide priority". Fable: "the human gate is the novelty". The sources back Astra: "absence not proven" (agent-memory §5); Cognee's `improve` "promotes accepted session knowledge" (agent-memory, Cognee); the pages were read through a summarising tool (agent-memory, method note). Memo:27 needs softening.
- **Labels.** Astra wants readers as the intersection over every input; Fable keeps the enums.
- **`subjects`.** Astra adopts it; Fable defers it.
- **Cap and 90% audit.** Astra treats them as rules; Fable as logged metrics only.

**Alternative:** as in r1, with a sharper precondition. First rerun the gold set with a date cutoff and a frozen entity inventory. Then files-only memory per agent, explicit `propose` into Incoming, no consolidator, and visibility by directory.

## Decision 7: Query

**Wrong**
- **Astra, "the proposed nine verbs".** The server already has 11 tools (`mcp.dart:11-161`). Fable concedes the total reaches about 20.
- **Fable, RAG-MCP's 13.62% against 43.13%.** That compares all tools in the prompt with retrieval, in a stress test with far more than 10 tools (blind-privacy, Topic 11). The same report says "For 9 verbs the count is not the risk"; overlap between `recall`, `get` and `neighbours` is. That supports merging tools, not adding nine.
- **Both, RRF "is already built" and costs nothing.** It lives in the Flutter app (`lib/retrieval/hybrid_search.dart:65`), and the app had to override it.
  - Name matches are regrouped first because "rank fusion put 'TyLog sync test' third for 'TyLog sync'" (`:133-153`).
  - Vector-only hits "are skipped until the chunk/node identity mapping is finalized" (`:101-103`).
  - This is the only evidence on this corpus, and it favours lexical first.
- **One `as_of` cuts both clocks** (memo:110). It cannot separate "what I believed then" from "what was true then" (astra-con; SQL:2011 terms in blind-method, Topic 7). Astra's own December-and-November example needs both.
- **Astra justifies Decision 1 with the sync-conflict question** (memo:388). That is a prose-to-code query. Both PROs agree prose links are suggestions only, and LiSSA's top-40 retrieval recall is 0.027 and 0.061 on its two largest projects (blind-code-linking, Topic 3). The test passes only when a note names the symbol.

**Concede:** stdio first, no query language, reader filter before ranking, and the ablation.

**PRO vs PRO:** 9 tools against 20. Fable wants the mode picker to gate the tool list, which the memo does not say.

**Alternative:** replace the substring `search` with FTS plus date, kind and origin filters, and add `why(id)`; that is 12 tools. Add `valid_at` and `known_at` only once a temporal store exists. No MCP resources ("untested ground", agent-memory R2). Build a 30-query ru/en/pt set, run the ablation, then decide on dense retrieval.

## Decision 8: Views

**Wrong**
- **The 50-node fallback has no source.** The HCI review marks Ghoniem as "(recall, around 50 nodes and up)" (blind-hci, Topic 13). Astra, who cites the paper, reports matrices ahead above 20 nodes. Ghoniem compares node-link with matrices, not lists, and Astra admits the list choice is untested.
- **Fable, inline provenance is "open space".** That is absence in about ten products, partly read through snippets (second-brain-ux, Method). The HCI review says explanations raised acceptance whether the AI was right or wrong (Bansal 2021) and help only when verifying is cheap (Vasconcelos 2023) (blind-hci, Topic 2).
- **"Every agent write is reversible for 30 days"** (memo:115). The precedent is restoring deleted objects (second-brain-ux §1.3, Capacities). An append to a daily note that the user then edits (`daily_append`, `mcp.dart:58`) has no defined inverse (opinion). Astra's keep-list drops this promise without saying so.

**Unanswered:** six new surfaces land on a screen with six maps (`docs/plans/2026-11-28-graph-atlas/README.md`, Design table). No file reports a usefulness result for the existing maps. The Phase H gate checks layout (memo:353).

**Concede:** the "extractor score" label, origin badges with a hidden counter, a rejection that never returns, and batching.

**PRO vs PRO:** Astra wants the graph-against-list test. Fable says "report first, gate later" because n = 1, which leaves the atlas with no usefulness gate.

**Alternative:** no new maps; `code` and `agent` become origin values in the existing filter (conceptual-model, rule 3). Improve one Incoming row: quoted evidence, with the source one tap away. Log shown, decided, untouched after 7 days, and active seconds. Run the task test on the existing Structure map first.

## Decision 9: Gates

**Wrong**
- **Astra's "decisive comparison" is the CON alternative from r1.** Silos, and with or without Decisions, appear in no gate or phase of the memo (memo:122-131, 323-354). Astra defends the memo by adding the gate it lacks.
- **Fable, Olsen and Ledo justify gates plus demonstration.** The research question is comparative: does the system "improve from those decisions over time, compared with per-source silos?" (conceptual-model, "Research question"). The same review lists "evaluation method must match the research question" (Greenberg and Buxton) and says a DSR thesis "needs a transferable design principle, not only a working system" (Baskerville 2018) (blind-method, Topic 6).
- **The label budget after Fable's cut is still large.** For 4 languages and 2 relations, 139 per stratum is 1,112 precision labels, plus 81 recall edges per stratum, 648 more (blind-code-linking, Topic 4; my arithmetic). Each needs two passes. Astra accepts the full protocol without multiplying it.
- **Both keep LongMemEval and LoCoMo.** Memory mode's contribution is the human Decision, and a benchmark run has no human. Auto-accepting everything measures the consolidator alone (my reading).
- **Pre-registering "unmeasured guesses"** (memo:129). The code-linking review says "do not fix a recall target before the first run" (blind-code-linking, "Effect on the memo", Decision 9).

**Concede:** pre-register the protocol and the comparison; the DSR framing; Fable is right that the memo flagged its own targets as guesses.

**PRO vs PRO:** Astra says parity and chat QA "cannot settle" the thesis and the silo and ledger comparisons do. Fable keeps four engineering gate families and says "all nine decisions stand". Astra gates community stability; Fable only reports it.

**Alternative:** Gate 0 before Phase A, on existing data.
- A 2×2: unified or per-source lookup, ledger on or off.
- Dated cutoff, frozen entity inventory, later-labelled spans that include missed mentions.
- Headline: correct sourced links per active review minute. A null result is publishable.
- Engineering gates stay in CI. Drop the chat benchmarks. Label edges only if a native extractor is built.

## Review summary: decisions that would change

- **Fable's table confirms the r1 count.** Of 15 rows, 12 accept (some qualified), one contests, one defers and one says report first (my count). No row removes anything. Astra adopts the amendments whole.
- **The two PROs do not describe the same memo.** Fable: "all nine decisions stand; the review reverses only one point". Astra rewrites the cache key, the label model, the supersede rule and the default visibility, and adds a thesis gate.
- **Unanswered by both**
  - "Each ships alone" (memo:323) against "one release at the end" (memo:364).
  - The Phase A and G gates still say "same DB hash" and "same facts on rerun" (memo:328, 350).
  - NC.1–NC.5 are "(later)" while AM.A–I are queued (`docs/plans/activity-plan.md:2828-2832`, `:3289-3297`).
- **The research layer is thinner than cited.** The 99.7% error; a Ghoniem threshold from memory; Myers–Liskov from background only (blind-security, verification note); memory systems read through a summarising tool. The memo spot-checked three facts (memo:18-21).

**Alternative:** adopt only the changes that remove work or cost one line: single producer, replay wording, explicit-only links, reader filter, protocol pre-registration. Every other addition needs a named cut and a pilot number.

Not checked: the vault itself (no count of code-like terms), the PRO round-2 drafts, astra-con's Wilson arithmetic, whether a pin history exists outside the fetcher, and whether `_system/enrich` syncs. `graphify query` was not run (no shell); code claims come from direct reads and grep.

## Summary

1. Neither PRO answered the zero ledger effect; Astra asks for the ledger and silo test the memo lacks, while Fable says all nine decisions stand.
2. The code contradicts three PRO premises: the DB is not rebuildable, the validity columns are never written, and a mount keeps no pin history and can hold bytes outside its commit.
3. Conceded: the weak MCP search, the cache-key gaps, replay wording, the explicit/prose split, fixed verbs, human-only erase, the reader filter, and the 98.4% correction.
4. The PROs split on AST sync, `subjects`, caps, label model, novelty wording, tool count, the 20-or-50 node threshold, and what the thesis gate is.
5. Order: Gate 0 on existing data, then graphify import with explicit mentions, FTS `search` plus `why`, and files-only agent memory; build the rest only on a measured need.
