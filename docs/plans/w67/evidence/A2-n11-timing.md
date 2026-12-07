# W67.A2-26 N11 "+" task latency (P30, .profiletest profile build, copy vault TyLogCopy-2026-12-05, board B2)
Build: profile, TYLOG_ADD debugPrint around `_addTask` (reverted, lib/ clean). Vault ~5086 notes; scan = `refreshIndex` duration.

| run | context | nextTaskId | mutateNote | tap Add -> card visible | refreshIndex (scan) |
|---|---|---|---|---|---|
| 1 | idle | 1.29 s | 1.54 s | 2.83 s | 16.65 s after card |
| 2 | idle | 1.23 s | 1.25 s | 2.48 s | merged with run 3 |
| 3 | 10 s after run 2, scan from run 2 still running | 1.22 s | 2.15 s | 3.37 s | 22.8 s (run 2 write to scan end 04:34:23 -> 04:34:46) |

Verdict: the card is NOT late because the write waits behind a scan. Two serial SAF operations (`nextTaskId` ~1.2 s, `mutateNote` 1.25-2.15 s) take 2.5-3.4 s before the optimistic `setState` runs. A running scan adds only ~0.9 s (mutateNote 2.15 vs 1.25-1.54). The full scan (16-23 s) comes after the card is already shown (current code already shows the card after mutateNote). W67.A2-28 (insert before mutateNote, no loadIndex id lookup) removes the 2.5-3.4 s wait, so it is right, but the cause is two SAF round trips, not the scan queue. No extra row needed; `nextTaskId` (1.2 s on its own) is the larger half and A2-28 must also make it cheap (known ids, no SAF listing).
Note: the two refreshIndex calls of runs 2 and 3 returned at the same instant (coalesced), as designed.

Cleanup: instrumentation reverted (`git status` clean for lib/); zzadd1-3 deleted from B2; alpha/bravo/charlie todo; nothing in Doing; no files left on the phone; org.tylog.tylog is not installed on this phone (no firstInstallTime before or after).
