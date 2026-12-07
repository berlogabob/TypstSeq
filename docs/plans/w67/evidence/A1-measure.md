# W67.A1-3 measure: issue counts on a copy of the real vault (2026-12-07)

Copy: rsync of ~/Nextcloud/TyLogVault without attachments/.git to ~/.tylog/w67/vault-copy (2.8 GB, since removed).
Rebuilt with `dart run packages/tylog_core/bin/tylog.dart index <copy>` (11505 notes, 3820 tasks, 6 s). Index version 28.
The real index held 27676 issues; the rebuilt copy re-derives them (not served from a cache), so the A1-2 classifier is in effect.

- total issues: 17 (before A1-2: 27676)
- projectId TyLog: 12
- projectId OLT (openlabtwin): 3 (the brief expected 7; the 3 are real, 4 fewer than predicted)
- other: FlowGroove 2
- marker == projectId: 0

TyLog < 500: yes (12). OLT == 7: no (3). No version bump needed; no follow-up rows (TyLog is far below 500).

Samples (note path: text):
- daily/2026/11/2026-11-06.typ: "- 17:37 #tylog.ref-note(...)[TyLog] ... i cant login to OpenLabTwin via app" (doing, TyLog and OLT)
- daily/2026/11/2026-11-02.typ: "- 10:44 ...[fixit] ...[TyLog] audio and screenshots. redisign ..." (todo)
- daily/2026/11/2026-11-11.typ: "- #tylog.ref-note(...)[TyLog] ..." (todo)
- projects/thesis/notes/problem-and-rqs-proposal-2026-11-11.typ: "*Artifact (to verify, not claimed):* TyLog as the ..." (OLT)
- daily/2026/07/2026-07-28.typ: "Today working whole day on ...[\@Barbara] project ... TyLog ... [\@FlowGroove]" (FlowGroove)

Claude check 04:00: the 7 old OLT issues in the real index were all marker `tylog`. Four of them matched only the `#tylog.` code on lines that mention OpenLabTwin (2026-10-24:78, 11-03:41, 11-06:15, 11-12:13), so they were false positives. The remaining 3 are correct. OLT == 3 is the right number; the brief's 7 was the old over-count.
