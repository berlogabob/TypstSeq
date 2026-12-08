// Thesis status v2, 2026-12-04. Compile: typst compile 2026-12-04-status-v2.typ
#import "lib.typ": *

#show: report.with((
  title: "Thesis status v2: one model, many sources",
  author: ("Andrew Diakov",),
  footer: "Thesis status v2 · 4 Dec 2026",
  lang: "en",
))

#title-block(
  "Thesis status v2: one model, many sources",
  subtitle: "TyLog (personal) + OpenLabTwin (institutional) · Wave 36",
  meta-line: "4 Dec 2026 · replaces the 17 Nov 2026 version; every number has a source",
  standfirst: [Since 17 Nov the link between TyLog and the lab has been applied to the real vault: 134 equipment notes were written on 4 Dec and all 134 compile. The loan bridge has nothing to send yet, because the vault holds no loan tasks. The exact-name link rule was measured on a verified gold set of 156 rows: precision 0.985 and accuracy 0.833, against 0.40 for the draft run. Two human parts are still pending and are marked so: the effort table in seconds, and the shelf count of R15 and the Vitrine.],
)

#kpi-row((
  ("134", "Equipment notes in the vault", "notes/labs/inventory, 2026-12-04"),
  ("0.985", "Link precision, held-out", "verified gold, 156 rows, 2026-12-04"),
  ("0.833", "Link accuracy, held-out", "draft run was 72/181 = 0.40"),
  ("0", "Loan tasks in the vault", "tylog loans, 2026-12-04"),
))

= What changed since 17 Nov

#data-table(
  ("Item", "17 Nov (v1)", "4 Dec (v2)", "Source"),
  (
    ("Equipment notes in the vault", "111 (dry run)", "134 written, 134/134 compile; dry run 134 new, 0 changed, 0 orphans", "Plan W36.24; folder listing = 134"),
    ("Loan tasks in the vault", "not applied", "0 (the CLI prints the header and no rows)", "`tylog loans` on the real vault, 2026-12-04"),
    ("Bridge dry run", "built, live run waited", "0 loans to send", "Plan W36.24"),
    ("`tylog loans` speed", "hours (scanned 27k notes)", "1.4 s (reads the stored index)", "Plan W62.L1"),
    ("Office phone try", "pending", "closed as passed by daily use, 2026-12-02", "Plan W36.15"),
    ("Places", "28, none counted", "zone LEJ with LAB, PHC, BOOTH, STORE; ARM1-4 in STORE, SOLDA-A/B in LAB; applied live 2026-11-28; shelves and labels still open", "Plan W36.16"),
    ("Connector entities in TyLog", "two identities", "0 `olt:` refs, 0 loan tasks; connector entities empty, cache 7 to 3 tables", "Plan W36.19"),
    ("Typed loan lines", "planned", "`/loan out` and `/loan return` parsed without the LLM; 154 app tests green", "Plan W36.20"),
    ("Loan JSONL, bridge, result chip", "planned", "built and tested (core 668, app 364 tests)", "Plan W36.21-23"),
    ("Lab sync LaunchAgent", "planned", "code ready, not loaded; waits for a week of manual runs and a yes", "Plan W36.25"),
  ),
  widths: (3.4cm, 2.8cm, 1fr, 3.4cm),
  right-from: none,
)

= Link evidence: verified gold set

The gold set was checked row by row with the user on 2026-12-04. It has 156 rows and 0 flagged. 33 pages were created in the real vault during the review, and 6 rows were judged not to be pages. The exact-name rule was run on the held-out part with the real vault read-only.

#data-table(
  ("Run", "Correct", "Wrong", "Review", "Propose", "Precision", "Accuracy"),
  (
    ("Draft gold, before review", "72 of 181", "-", "-", "-", "-", "0.40"),
    ("Verified gold, held-out ledger", "130", "2", "19", "5", "0.985", "0.833"),
  ),
  widths: (4.4cm, 2cm, 1.4cm, 1.6cm, 1.6cm, 1.8cm, 1.8cm),
  right-from: 1,
)

An empty ledger and the held-out ledger give the same numbers. The gain therefore comes from the rule and from the 33 pages created at review, not from memory of earlier decisions. Source: plan, Wave 40 and ontology lines, 2026-12-04.

= Loans in the vault

The vault has no loan tasks yet, so there are no loan counts, hours out or purposes to report. `tylog loans` on the real vault returns only its header row (Equipment, Loans, Hours out, Last returned, Purposes). This is correct, not a fault: the 134 equipment notes were applied the same day. Loan evidence starts when the first loan is recorded. The node cron that appends loan metrics (returned, median hours, open tagged, by channel) is built (plan W36.26); it has no loan data yet.

= Effort table (W36.27): PENDING

Human seconds to record one loan are not measured yet. The machine column is from the browser walk (plan W36.14: 0.4 to 3.9 s per step, machine speed, not human effort). Taps are measured for the old and new office only.

#data-table(
  ("Channel", "Taps", "Machine seconds", "Human seconds"),
  (
    ("Old office spreadsheet", "not counted", "not applicable", "pending"),
    ("New OpenLabTwin office page", "4 to hand out, from the unit page (old office: 9)", "0.4 to 3.9", "pending"),
    ("`/loan` line in TyLog", "typed line, then review card", "not measured yet", "pending"),
    ("TyLog sentence", "one sentence, then review card", "not measured yet", "pending"),
  ),
  widths: (4.4cm, 4.6cm, 3cm, 2.6cm),
  right-from: none,
)

Measured office taps (plan W36.14, in the browser, from the screen where the job starts): hand out 4 (old 9), take back 2 (old 8), move 5 units 5 (old 9), count a shelf by QR 3 (old 6), find a unit 3 (old 4).

= Shelf count (W36.18): PENDING

The physical count of R15 and the Vitrine, compared with the spreadsheet, has not been done. Labels are not on yet. There is no snapshot before or after. The last live snapshot is from 2026-11-17: 28 places, 0 counted, 83 tagged units, 210 movements. It was not re-run for this version.

= Re-check, 8 Dec

`tylog loans` on the real vault still returns only its header row (0.3 s), so the loan figures stay empty. The 134 lab notes in `notes/labs/inventory` are 83 equipment notes and 51 place notes; the earlier "134 equipment notes" counts both kinds. The office timetable import now stores 8,013 lessons for 7 Dec to 30 Jan instead of 2,561: since 7 Dec the source also lists other schools' groups, and the user chose to keep them all (plan OLT.8). The effort table and the shelf count are unchanged and still pending.

= What is still open

#scorecard((
  ("Equipment in the vault", "Met", "ok", "134 notes written and compiled, 2026-12-04"),
  ("Link rule on verified gold", "Met", "ok", "Precision 0.985, accuracy 0.833, held-out"),
  ("Loan bridge on real data", "Waiting", "warn", "Path ready; 0 loan tasks to send; LaunchAgent not loaded"),
  ("Effort table in seconds", "Pending (user)", "warn", "Needs human timing of four channels"),
  ("Shelf count R15 and Vitrine", "Pending (user)", "warn", "Labels and count not done"),
  ("Pairing import", "On hold", "warn", "Held by the user, 2026-12-04 (plan W36.17)"),
  ("Gold set for loans", "Not started", "warn", "The 40-line loan template is not labelled (W36.28); the mention gold set is verified (156 rows)"),
))
