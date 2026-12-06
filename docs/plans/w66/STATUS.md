# Wave 66 status
Updated by the loop each tick. Newest first.

- 18:00: session wrap. 0.34.2+197 released. User test feedback 1-40 logged (feedback-2026-12-06.md), 41 open W66.N rows. Next session: Wave 67 from docs/plans/2026-12-06-w67-handoff.md.
- 13:45: P30 kanban run 3 PASS, board file PASS. Release 0.34.2+197 tagged. Open for later: N7-N11.
- 13:25: P30 F2: A1 B D3 pass, C fail (layout switch wrote the file, fixed N6). User: Delete board OK, drag stuck after first -> root found + fixed (N5). Full suite 3786 green. Next: P30 drag + C recheck, then release.
- 12:42: C3 done (Sonnet, 28e49d1c). F1 green: app 3784, core 1647, analyze clean (after fixing 3 w49 tests B3 broke, N4). Next: A1/F2 P30 pass, F3 release.
- 12:12: E2 pass (luna 4 min, test 5x + with w64). C4 audit: 7 board files, 3 empty entity boards (Q18, default leave). C3 with Sonnet now. Then F1 gates, A1/F2 P30, F3 release.
- 12:05: B5 B3 C2 pass (luna, 0 min). Phase B code done. C2 traced the empty file: pan/zoom or fitNeverViewed -> viewportChanged -> scheduleSave -> writeBoard (whiteboard.dart:632-698). Next: E2 (luna, loop), then C3 (Sonnet, big file).
- 11:46: B4 BLOCKED 6x, not flint's fault: D3 had committed a broken import; check gate lacked analyze (N3, fixed). B4 test is right and passes the gate now. Loop restarted on B5 B3 C2.
- 11:40: D3 B1 C1 E1 pass (luna, 0-1 min each). Evidence read. Queued B4 (flint) B5 B3 C2 (luna). E1 has no slowdown proof (worker may not run flutter): E2 brief to include the proof run by the gate.
- 11:15: D1 pass (luna a2 after flint STUCK). D2 code right but BLOCKED by an old exact-map test; Claude adjusted the test, gate green. Next: D3, B1, C1, E1 (loop restarted).
- 11:08: D1 flint a2 explored 19 min (grepping gate scripts after seeing the gate log); wave_loop.sh now tells flint on a retry: fix only what the output names, no grep/search. Cap then escalates D1 to luna.
- 2026-12-06 start: plan written; rows D0-D1-D2-D3, B1, C1, E1 queued for `tool/wave_loop.sh 66`. Phase A code done, waiting for device check.
