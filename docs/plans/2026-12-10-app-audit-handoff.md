# Handoff 2026-12-10: app audit paused before the reviewer pass; lost-lines case logged (AU.1-AU.7)
State: branch agent-memo (pushed at session end), unreleased, last release 0.38.0+203. P30 holds the isolated test app `org.tylog.tylog.profiletest` 0.38.0+203 (profile build), left clean: probe notes deleted, theme Auto, sync not connected. Work moves to the Studio PC (Windows). Earlier today: `docs/plans/2026-12-10-agent-memo-fixes-handoff.md` (its open items still stand).

## Open, in order
1. AU.1: restore the 12 lost lines of daily 2026-12-10 (user's go needed; nothing was changed in the vault). Source: Nextcloud Files > the note > Versions > 06:08:41, or the revision file in `_system/revisions`. Cause needs the A24's `.tylog/sync_trace.jsonl` (read only) for `daily/2026/12/2026-12-10.typ` around 09:30 UTC.
2. AU.7: 34 other notes with forked save chains, not checked line by line.
3. AU.6: finish the audit. Flows 02-05 timed out reading the screen after cold start (cause open), 06-07 not run; then five reviewers, `findings.json`, `report.md`.
4. AU.2-AU.5: app issues found by the crawl, in `docs/plans/activity-plan.md`.

## Decisions this session
- Audit stopped at the Mac's limits (swap full, disk at 150 MB); build caches and the profile APK were deleted, so any reinstall needs a rebuild.
- The run folder `audit/2026-12-10-0516/` (117 screenshots, hierarchies, `measurements.json`, `crawl-notes.md`) stays on the Mac: gitignored, shows the real-vault copy, and this repo is public. On the Studio either copy it over privately or redo the crawl.
- Helpers moved into the repo: `tool/app_audit/crawl.py` (adb crawl, acts only while the test app is in front; `RUN_DIR`, `ANDROID_SERIAL`), `tool/app_audit/merge.py` (merges reviewer findings).

## Gotchas (only new ones)
- Claude memory is per machine: the Studio session starts without the Mac's memory files. The rules that matter here: only `.profiletest` on phones, never `svc power stayon`, never `flutter drive`, one agent per phone.
- Maestro CLI needs JDK 17 (hangs on JDK 26). On the P30 `launchApp` times out after 120 s: start the app with adb (`am force-stop`, then `monkey -p <pkg> 1`) and begin flows with `extendedWaitUntil`.
- `.maestro/run.sh` is zsh with macOS paths; on Windows run the same loop by hand or port it.
- Tab labels are two lines ("Today\nTab 1 of 5"): match with `(?s)Today.*Tab 1 of 5`.
- `measure.py` of the audit skill assumes 390 dp width; the P30 is 360 dp, so its dp figures read about 8% high.
- Lost-update check without the phone: each save is a full copy in `_system/revisions/note-*.json` with a parent id; two saves with one parent = two devices; a branch end whose lines are missing from the file = lost text. Server versions: `PROPFIND remote.php/dav/versions/<user>/versions/<fileid>`. Revisions carry no device id; the Mac's own saves are the ones with a receipt in `.tylog/local-history/`.
