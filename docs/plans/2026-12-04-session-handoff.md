# Session handoff 2026-12-04 (before a Mac reboot)

## Released
- **0.32.0+192** (tag `v0.32.0+192`, branch `w59-heal`, published 2026-12-03 23:19 UTC, release run 47216875915 green, 8 files). One release for Waves 56 to 61, per the user's "finish all planned and after - release". Plan line FR in `docs/plans/activity-plan.md` holds the gates, device passes and Mac check.
- Branch `w59-heal` head after the release: `4d337a2a`, pushed, CI green. Commits after the tag are not released: W59.28, W59.29, W56.L11 test, F8 Studio scripts, plan ticks.

## Devices and Mac
- **A24:** real app `org.tylog.tylog` updated in place to 0.32.0 at 23:21 (`adb install -r` of the published APK, same signer `acde2cbf…`, firstInstallTime 2026-10-03 14:13:29 unchanged). The real app with the real vault was not opened by Claude. The test app `.profiletest` has the release code on the fake vault.
- **P30:** test app `.profiletest` with the release code (real-vault copy). `/data/local/tmp/gemma` deleted 2026-12-03 23:56 (FR.P30).
- **Mac indexer:** `~/.local/bin/tylog` rebuilt from `4d337a2a`; LaunchAgent `org.tylog.indexer` runs `tylog index` then `tylog heal --apply` every 15 min and on vault changes (plist from `tool/launchd/org.tylog.indexer.plist.template`; the old plist is in `~/.tylog/backups/org.tylog.indexer.plist.pre-heal`). It restarts by itself after the reboot. Check with `launchctl print gui/$(id -u)/org.tylog.indexer` (`last exit code = 0`) and `tail -1 ~/Library/Logs/tylog-indexer.log` (`applied none`, or `applied …`).
- **Healer:** the Mac is the claimed healer (`_system/heal/healer.json` host `Berlogas-MacBook-Pro.local`). Since W59.29 the healer name on macOS is `<scutil LocalHostName>.local`, so a changing network hostname no longer refuses the job. The Mac app gets the same fix with the next release.

## Done this session (after the release)
- **W59.26 first real-vault heal:** 22 raw-ref fixes in 6 files, 0 reverted, broken links 1 -> 1, nothing in `projects/thesis`. Backups: `~/.tylog/backups/vault-pre-heal-20261203-2224.tgz` (all `.typ` outside thesis), `~/.tylog/backups/heal-1796336675737399/` (the 6 files).
- **W59.28:** `heal --apply` re-indexes only the healed files (was a forced full rebuild: 22 min; now 8.6 s on the pre-heal vault copy).
- **W59.29:** healer name fix above; `scutil` called as `/usr/sbin/scutil` because launchd's PATH has no `/usr/sbin`.
- **Gold review with the user (Wave 40 line):** all 39 flagged rows decided row by row: 33 pages created in `notes/` (each compiles, all indexed; list `~/.tylog/gold/pages-created-2026-12-04.json`), 6 left as plain text. Вячеслав is two people (new page "Вячеслав (TruPrint)" for the 2022 service engineer). Gold file `~/.tylog/gold/gold-all-draft.jsonl`: 156 rows, 0 flagged; backup `.bak-2026-12-04`; decisions `gold-user-review-2.jsonl`.
- **F8 Studio jobs:** D3b all 3,414 notes x 2 epochs: recall 0.72, precision 0.69 (target 80% not reached, curve flat). D4: the 3.43 GB GGUF is not usable on the P30 (one day unfinished after 41 min; target 60 s). W47.5 shadow reranker + test and W47.6 report (reranker 35 of 40 contested mentions vs 12 for the stored order) are in `tool/`.
- **W56.L11:** test proves a row shown in two groups edits the same record from either copy; scrolling such a table on a phone is left for the next device pass.

## Waiting on the user
1. W59.27 (same as W46.21): after a clean week, keep or delete the ported Python heal functions. Claude's pick: keep.
2. A24 backup line (W9 T10) and the two-phone concurrent-save check (F9): what the backup line means, whether either still matters.
3. W60.F6: raise the design ratchet's manual baseline 17 -> 18, or split the `db_typst_refused` frame.
4. GLiNER spans: `~/.tylog/gold/gliner/spans-to-judge.csv` (687 spans), row by row like the 39 rows.
5. W60.54 IADE packs real run (class list), W60.55 model fitting (open until a class is ready).
6. Lab inventory W36.17/18/28, thesis reading (literature sections 7-8), W48.36 Windows sync check, optional real app on the P30.

## Open for Claude
- W47.7: check the W47.6 resolver figure against the live Dart resolver before any reranker change to linking.
- FR.M1: synthetic clicks no longer reach the TyLog window on the Mac; find another way to drive it before the next Mac check.
- W60.F7: `compareScreen` cannot read canvas-painted labels.
- Next release: only when the user asks; it would carry W59.28, W59.29 and the tests above.

## Resume
- `git switch w59-heal && git pull`; `tool/disk_guard.sh`; `gh run list --branch w59-heal --limit 1`.
- Open lines: `grep -n "^\s*- \[ \]" docs/plans/activity-plan.md`.
