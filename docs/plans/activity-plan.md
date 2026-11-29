# Activity plan (auto mode, started 2026-10-14)

Rules: Claude coordinates; codex CLI does multi-file edits; pi + Ornith 35b on Studio does new small files, scripts, docs and tests (read every diff); haiku Explore for read-only digging. Every slice: analyze + FULL flutter test green, graphify update, visual check on P30 (adb) and the Mac app, then commit. No release before the user confirms GUI. New issues go to the log below and into the queue.

## Queue (in order)
1. D3 dialogs, sheets, notices  [done 2026-10-15, 1498 tests green, P30 checked: More, Library, Insert sheet]
2. D4 icon sweep (app_icons.dart)  [done 2026-10-15, 1498 green, P30 checked; agenda icon clash fixed]
3. Release 0.18.0 candidate  [version bumped + changelog committed 2026-10-15, NOT tagged; waiting for user GUI confirmation] (D1-D4 + presets): install on P30 + Mac, A24 when connected; user confirms; then tag
4. D5 Today/Journal/Search consistency, editor menu naming, Split view entry, `/` palette Task, graph chips
5. D6 component themes, raw colours/fonts to tokens, dark hint colour
6. AI: Articles card in AI settings (tasks.articles), screenshot script reads ai.json, real-key check, schedule 03:00 test, RAG docs corpus
7. Verify on both platforms after each slice (Mac app: update from release zip; for unreleased UI use `flutter build macos`)

## Issue log
- 2026-10-14: full flutter test is blocked inside the codex sandbox (localhost sockets, disk); Claude runs the full suite after every codex slice.
- 2026-10-14: A24 not reachable over adb since the 0.17.3 release; still on 0.17.0.
- 2026-10-14: Mac app is 0.17.3; D1/D2 UI not yet on Mac (needs a local macOS build or the 0.18.0 zip).
- 2026-10-15: D3 Insert sheet shows title 'Insert' above group heading 'Insert' (duplicate). Fix in D5: sheet title 'Add to note', groups Insert / Text style / Structure.
- 2026-10-15: editor dock on P30 is a single scrolling row; Insert (+) is last, off-screen on first view. Consider moving Insert to the first slot in D5.
- 2026-10-15: codex modifies ~1300 lines per sweep (re-indentation from wrapping); always run the full suite and a P30 check before committing.
- 2026-10-15: Mac visual check impossible while the screen is locked (lock screen at 00:18); debug macOS build compiles and launches (flutter build macos --debug ok). Redo Mac checks when the user is at the Mac; do not try to unlock.
- 2026-10-15: D4 sweep changed agenda icon to view_agenda (same as group-by); fixed to checklist_outlined. Lesson: after icon sweeps look at Today, Library, Settings on P30.
- 2026-10-15: earlier bare `git push -q` silently skipped (no upstream); use `git push -q origin HEAD`.
- 2026-10-15: D5 done and checked on P30 (Add to note sheet, + first in dock, Split in view popup); Date icon changed to calendar_month grid (D4) - fine.
- 2026-10-15: D6 regression: dropping the app-level `inputDecorationTheme(border: none)` boxed the editor (then underline); restored in tyLogTheme, test pins it. Lesson: always screenshot Today (editor) after any theme change.
- 2026-10-15: Vaults sheet shows raw `content://com.android.exte...` as the vault subtitle; show a friendly path (D7 candidate).
- 2026-10-15: AI settings section: sub-headers weak (Articles/Screenshots titles look like field values); polish in D7 together with the Vaults subtitle. A24 still needs the install.
- 2026-10-15: D7 done: Vaults friendly path, AI task block headers. No new releases until the user asks.

## Wave 2 (2026-10-15, user: "do all 3", then ONE release; codex+pi max, Claude reviews)
W1 Module Packs phase C: (a) upgrade removes files dropped by the new pack (unedited only); (b) Reschedule: shift due of open module tasks to a new start date (surgical writes, task_mutation); (c) Progress: per-module done/total tasks + scores in the module dialog; (d) docs/modules/AUTHORING.md + manifest.schema.json (pi).
W2 RAG docs corpus: bundled docs (spec/, docs/modules/) indexed under `doc:` source ids in lib/retrieval, searchable alongside notes.
W3 Audio: peak backfill for pack mp3s (waveform without first open); A24 device checks pending (needs adb).
Release after W1-W3: full test, tag, install P30/Mac/A24.
- 2026-10-15: W1 core+UI, W2 RAG docs corpus done (1510 green); W3 audio: peaks backfill left to first open per plan; moduleProgress reads record paths, not a vault listing (SAF cost).
- 2026-10-15: P30 test in an empty vault (Download/TyLogModTest): install 72 notes + 99 mp3 OK, Modules sheet "0/72 tasks", Reschedule +5 days shifted all due dates and start (~50 s), Uninstall removed all 171 files (~70 s). Test vault removed from use; TyLog vault active again.
- 2026-10-15 ISSUE: Reschedule and Uninstall show no progress UI for ~50-70 s on SAF; add a progress dialog (like Install).
- 2026-10-15 ISSUE: Vaults sheet showed "SD card//storage/emulated…" for a Downloads-provider tree uri (raw:/storage/...); friendlyVaultPath now maps raw: to Internal storage (fixed, unreleased).
- 2026-10-15 OPEN: prebuilt peaks for pack audio (pack.py computes 200 buckets, app draws lesson attachment waveform from stored peaks) awaiting user decision.
- 2026-10-15: peak sidecars done: pack.py (BerloPortuga, 1.1.0) writes `<mp3>.peaks` (200 hex buckets) and manifest `unit: lessons`; app reads sidecar before codec decode (AudioInlineCard.readPeaks). P30 check: pack 1.1.0 installed in test vault (198 asset files, 99 .peaks), Modules shows "0/72 lessons", lesson 1 waveform drawn at once. Reschedule/Uninstall now show a progress dialog (not re-timed on device).
- 2026-10-15 ISSUE: after Uninstall empty folders (projects/<id>, assets/modules/<id>) remain in the vault; harmless, SAF dir delete not implemented.
- 2026-10-15 NOTE: pack.py in BerloPortuga is not under git (no repo); dist/pt-pt-a2b1.tylogpack 1.1.0 is the build to publish with the next release.

## Wave 3: pre-release checks for 0.18.1 (2026-10-15, user: Mac unlocked, A24 connected, "whole scope")
C1 pack upgrade 1.0.0 -> 1.1.0 on device (adds 99 .peaks, unit, edited note kept)
C2 RAG docs search on device (P30 + Mac)
C3 Nextcloud sync of pack files (.peaks, 198 assets)
C4 Mac visual check D1-D7, Modules sheet
C5 A24: install, record, import mp3, waveform
C6 real server key: articles/screenshots task cards, 03:00 schedule
C7 housekeeping: BerloGPortuga git init, upload pack 1.1.0 to release, empty dirs after uninstall
Then: tag v0.18.1+151, install everywhere.
- 2026-10-15 ISSUE (Mac 0.18.1 real vault 5046 notes): Search tab 'Search failed. Try again.' for query 'tylogpack manifest sha256'; investigate (RAG doc kind? FTS syntax?)
- 2026-10-15 FIXED: Mac "Search failed" = query embedder ran on the UI isolate before RustLib was initialised there ("flutter_rust_bridge has not been initialized"); nativeEmbedder now initialises it once via TypstCompiler.create(). Affected semantic search on every desktop/phone start until a Typst compile ran. Verified on Mac debug: search works, docs corpus results (AUTHORING.md, PACK-SPEC.md) appear.
- 2026-10-15 INCIDENT: blind adb taps on P30 after app relaunch (keyboard was open, active vault was the REAL TyLog) typed junk ('п', 'р-н р-н р-н р-н') into today's note; deleted it at once (Today empty again) but a sync cycle was running; check the 2026-10-15 daily in the real vault has no stray text. RULE: screenshot before every blind tap sequence; check active vault first.
- 2026-10-15 C1 DONE on P30 (test vault): 1.0.0 installed, lesson 5 edited via adb, Update to 1.1.0 -> 99 .peaks added, unit "lessons", edit kept, 72 notes / 198 assets. Uninstall showed "Removing module" dialog. Vaults sheet now shows "Internal storage/Download…" for the Downloads-provider vault.
- 2026-10-15 C3 DONE by code: isSyncableVaultPath is prefix based (assets/, projects/, _system/), no extension filter, so .peaks and module records sync.
- 2026-10-15 C4 DONE on Mac (0.18.1 release build, real vault): More, Settings, Library toolbar/chips/tabs match the design; Search failure found and fixed (see above).

## Wave 4 (2026-10-15): pack docs + example pack repo (proposal, awaiting user go)
- docs/modules/AUTHORING.md grows into a step-by-step guide; spec stays in this repo (authoritative); example pack repo `tylog-pack-pt-pt` (from BerloPortuga: sources, tools/pack.py with peaks, CI building the .tylogpack onto a GitHub release) is the worked example the guide links to.
- 0.18.1+151 released 2026-10-15: pack 1.1.0 attached; installed on P30, A24, Mac.

## Wave 5 (2026-10-15): long recordings (calls, 1-1.5 h)
- 25 min cap was a sync-size guess (25 MB at ~16 kB/s), not a codec limit. Now: speech preset 16 kHz/32 kbps (~4 kB/s), cap 4 h, rotate every 20 min into separate audio notes (AudioNoteRecorder.rotate, ADTS frame boundary, gapless; parts saved via onPart while recording).
- Verified: Mac real Nextcloud chunked upload of 29 MB random file in 8.7 s (test/real_account/chunked_upload_real_test.dart); P30 test vault, 30 s segments: parts 29.9-30.0 s at 32.66 kbps, parts survive an app kill (installing over the running app), recording sheet stays on top (parts save with open:false). Full suite 1514 passed.
- 2026-10-15 ISSUE (pre-existing, reproduced on a build without these changes): a recording made from Library > Audio does not appear in the list and its note screen does not open until the app restarts; files and note are on disk. Cause not found (worker scan after SAF write?).
- 2026-10-15 OPEN: transcription has no speaker separation (tool/transcribe_worker.py is plain faster-whisper "small"); group calls need diarization (pyannote or Studio-side model). Recording is mic-only: Android does not give apps the remote side of a phone call.

## Wave 6 (2026-10-16): open items after 0.19.0
- FIXED: Library > Audio recording not shown / not opening until restart. Save awaited a full index refresh (minutes on a big SAF vault; ~10 s on a fresh app-storage vault) before opening the note. Now the note opens from its own source (scanNote) and the refresh runs in the background; emulator: note opens <1.5 s, row in list on return.
- FIXED: startup sync 22 s -> 7.3 s on P30 (real vault, app storage). Stage logs (`TYLOG_SYNC` in logcat) showed: LocalVaultStorage.list awaited one stat per entry (scan-local-shortcut 14.4 s -> 4.8 s, sync walk in an isolate); revision files re-ingested every launch (418 files, ~4 s; seen stamps now persisted in the vault database); pruneLocalRevisions ran on every 60 s poll (12.4 s; now once per 6 h per process).
- DONE: P30 backup folder Download/TyLog deleted (1.9 GB).
- OPEN: scan-local-shortcut still 4.8 s at startup (full local walk to prove no local change); background full scan at startup 10 s.

## Wave 7 (2026-10-16): 0.19.1 release checklist (user: "add all ... and go")
Recheck before release:
1. Mac, real vault: startup sync + first index with the isolate-based LocalVaultStorage.list (only P30-tested so far).
2. P30, test vault TyLogModTest: recording opens at once; 20-min parts still appear in the Audio list.
3. Revisions on devices: edit a note on the Mac, P30 picks it up (persisted seen stamps).
4. P30 background sync: prunes history on every run (fresh Vault, max every 15 min); must not hold vault.lock long enough to block the UI.
5. Release prep: bump 0.19.1, CHANGELOG, release workflow (also ships the 15-min worker online window).
6. Decide on the `TYLOG_SYNC` logcat line (one per sync); keep unless the user objects.
Leftovers (not blocking):
- Startup scan-local-shortcut 4.8 s + 10 s background index check.
- Empty folders after module uninstall.
- Speaker diarization for transcription (pyannote or Studio model).
- Unresolved: course audio origin (Qwen vs edge-tts in repo); Studio cannot load Qwen3-TTS/Chatterbox; IADE mentions + audio licence in public tylog-pack-pt-pt.
- Housekeeping: remove baseline worktree (scratchpad); remove emulator test vault; delete /sdcard/Download/TyLogModTest on P30 (backup only).
Status at stop (2026-10-16 09:30, laptop shutting down):
- Done: 1 (Mac index OK: cache 0.5 s, fresh scan 1.4 s; Mac has no in-app sync), 2 (P30 test vault: recording opens <1.5 s, row in list), 5 (0.19.1+153 bumped, CHANGELOG written, NOT tagged), housekeeping (baseline worktree removed, TyLogModTest backup deleted on P30).
- New fix in 0.19.1: Journal grey days on Mac = agenda ExpansionTile read a scroll offset from PageStorage (double as bool); now keyed per day, regression test added (fails pre-fix). Full suite 1537 green at 644f9c3.
- Open: 3 (revisions on devices, only test-covered); 4 (background job: first forced run skipped, likely <5 min since UI sync; retry: `adb shell am kill org.tylog.tylog`, wait 6 min, `adb shell cmd jobscheduler run -f org.tylog.tylog <id>` from `dumpsys jobscheduler | grep tylog`, check TYLOG_SYNC background line and job duration); emulator test vault not yet removed (AVD TyLog_v40_Acceptance, app org.tylog.tylog.debug).
- Then: tag v0.19.1+153, release workflow, install P30 + Mac (/Applications still 0.19.0).

## Wave 8 (2026-10-16): everything open blocks 0.19.1 (user: "no new release until all tasks and blockers or leftovers" are closed)
Done since stop: background worker skips while app is foreground (44106e2); revision prune time persisted in `.tylog/revision_prune.stamp` (ea009ff); Journal grey days (644f9c3); emulator test vault removed. Ornith (Studio) failed a 10-line edit in nextcloud_sync.dart (looped, overwrote the file; restored) - Studio only for new/small files.
Queue (all block the release):
1. Huawei drops the WorkManager job while the app is dead (no background sync until next launch): re-register on BOOT_COMPLETED / package replaced / network change, document Huawei battery settings.
2. App returning while a background run holds the lock waits up to ~2 min: UI asks the service to stop (cancel flag file / deadline shortening) and takes over.
3. Startup scan-local-shortcut 4.8 s (P30) and background scan-local 7 s: skip the full local walk when nothing was written locally since the last sync (persisted listing stamp), or reuse the worker's listing.
4. Startup background index check 10 s: reuse the sync's no-change result / cached listing so the worker skips the fresh scan.
5. Empty folders after module uninstall (projects/<id>, assets/modules/<id>): delete empty dirs (SAF + local).
6. Check 3: revisions Mac -> P30 on devices (needs a note the user allows editing).
7. Verify on P30: next background run shows no prune-revisions (marker works).
8. Speaker diarization for transcription (pyannote or Studio model).
9. Course audio origin (Qwen vs edge-tts in repo) - needs user answer.
10. Studio cannot load Qwen3-TTS / Chatterbox (transformers 5.5.0).
11. Public tylog-pack-pt-pt: IADE mentions + audio licence.
12. Battery notice layout: title wraps in a narrow column beside the button (P30); put the button under the text.
13. Sync screen shows "Recovery backup: content://…Download/TyLog" after the backup folder was deleted; hide/clear a backup that no longer exists, friendly path.
14. One note is re-parsed on every launch (parsedNotes 1 each startup): find which and why.
Progress 2026-10-16 13:40: 1 (receiver + battery notice), 2 (handover; in-sync cancel with codex), 3 (startup defers walk: startup sync 22 s -> 3.9 s), 4 (unchanged rescan skips encode; scan ~10 s in background), 5 (empty module dirs), 7 (prune marker verified on P30) done at 4f2f278.
Progress 2026-10-16 14:00: 2 (sync cancel: in-flight files finish, partial checkpoint, UI takes over), 4 (unchanged rescan: re-derived notes compared by JSON, encode/write 0 on P30), 12 (notice layout), 13 (backup line hidden when gone, "App storage"), 14 (abandoned uncommitted dirty marker made one note re-parse every launch; markers >10 min old cleared) done. P30 startup now: today 0.46 s, cached index 1.7 s, startup sync 3.0 s, background rescan done 16 s.
15. Desktop-managed vaults (Mac + Nextcloud desktop client) never publish or ingest entity revisions: _syncNow returns before the revision steps (all 418 revision files are from phones).
16. Global Search tab does not find a note synced in from another device (P30: 'TyLog sync test' created on the Mac is in Library > Notes but Search finds neither its title nor its body).
Progress 14:30: 8 diarization (S1/S2 verified on two-voice audio, launchd worker now --diarize), 9 (no Qwen claims anywhere; README names edge-tts), 15 (desktop vaults publish/ingest revisions, test; device check pending: needs Mac UI while user is not using it), 16 (ranking: exact-title hit first after fusion; latency not reproduced: edit searchable ~25 s after sync on P30; worker+maintenance tests for new-note search added).
17. Course audio must be clearly open source + European Portuguese (user 14:45): edge-tts dropped; 1.1.0 pack asset removed from the v0.18.1 release (14:50). Candidate voices: Piper pt_PT-tugão (MIT, CC0 data; sample sent) + Chatterbox (MIT) cloned from a CC0 pt-PT reference on the Studio PC (needs SSH: port 22 still closed). Pack 1.2.0 on hold until audio is regenerated.
    User can't judge accent (learning PT): quality judged by Whisper-medium word accuracy vs lesson text (tools/check_audio.py in pack repo). Lesson 1: edge-tts 0.97, Piper tugão 0.73 (mishears e.g. 'na Escola Lumen') -> Piper rejected. Testing Chatterbox Multilingual (MIT) on Mac MPS cloned from CC0 tugão dataset clip (OHF-Voice/voice-datasets). Female pt-PT CC0 reference still needed (Common Voice pt, accent Portugal, CC0).
18. A24 (16:03-16:12): updated to 0.19.1 build, real vault moved to app storage (9 min, original Internal storage/TyLog kept as backup). Cold start before (SAF): today 0.5 s, sync 9-10 s (SAF queue behind startup scan; lock/trace/prune fixed in 773342a). After: today 0.22 s, cached index 0.9 s, startup sync 1.6-1.75 s, background rescan done 7 s.
19. DROPPED (user 2026-10-16: only user uses the app; both phones already moved). Was: proposal: after updating, ask once on devices whose vault is still an external SAF folder: "Move to app storage?" so no device stays on the slow path by accident.
20. Back navigation (user: 'from some app screens user can't go back'): audit every tab/mode/overlay/sheet for Android back + visible back arrow; non-Today tabs should return to Today; tests per screen. Emulator only.
    DONE 2026-10-16 17:00: codex audit docs/audits/2026-10-16-back-navigation.md; 26 widget tests; emulator: Library/Journal/Search/Graph back -> Today with arrows; note from Library -> Library -> Today -> exit. Full suite 1573.
PARKED by user 2026-10-16 17:05 ('forget about portuguese module now, we are fixing the main app'): items 9, 11, 17 (course audio/pack 1.2.0) and 10 (Studio TTS) are out of 0.19.1 scope. State: pack repo has uncommitted IADE->Escola Lumen edits, tools/tts_open.py + check_audio.py, 25/98 Chatterbox clips; resume with the loop in tts_open.py (memory: split long lines, restart on kill).
Status 17:20: current build (95e5edf+) installed on P30 and A24; item 8 Huawei job OK (registered after 1h40 in background). Left: Mac revision check (Mac UI while user away; check ~/Library/Application Support/org.tylog.tylog/tylog.db revisions for phone revision note-f5d6648a...), delete scratch note 'TyLog sync test' on both sides, release prep (CHANGELOG done for most, tag v0.19.1, install Mac).
RELEASED 2026-10-16 ~19:00: v0.19.1+153 (workflow ok, 6 assets; APK has libtypst_flutter.so 49.6 MB; Mac zip sha256 matches). Installed: Mac /Applications 0.19.1 (153), P30 + A24 0.19.1 (95e5edf build; later changes are Mac-revision + changelog only). Parked: Portuguese pack (9, 11, 17) and Studio TTS (10).
User answers 2026-10-16: 6 scratch note OK; 9 course audio = edge-tts (document it); 10 enable SSH on Studio (user action, then uv env with qwen-tts/chatterbox-tts); 11 strip IADE + add licence, user reviews before push; 8 diarization with non-gated speechbrain ECAPA (codex).
Then: full suite, device checks, tag 0.19.1.

## Screenshots (2026-10-16 evening)
- Cause of 'recent screenshots missing': no screenshot LaunchAgent was installed (last run a manual backfill 2026-10-08); the app's watch mode also called a local Ollama OCR model that isn't installed.
- Fix (scripts repo ~/Nextcloud/InstantUpload/Screenshots, local commits d211a52, 7a853d8, 40d4cb2): watcher runs the incremental backfill pipeline (Studio OCR), waits on the backfill lock instead of crashing. LaunchAgents installed: org.tylog.screenshots (watch, KeepAlive) + org.tylog.screenshots.schedule (03:00 backfill); logs next to the scripts.
- Backfill caught up: 54 processed (to 2026-10-16 08:39), 1 error (2024 telegram jpg), 1 sensitive skip. Watcher test with a duplicate file: picked up in seconds, no note created.
- Runs in the lab: Mac (AC sleep 0) + Studio on one LAN; Nextcloud on the home Fedora. Risk: Mac restart without auto-login.

## Wave 9 (2026-10-20): fix found problems (plan: ~/.claude/plans/lets-think-how-its-eager-moonbeam.md)
- T1 no change needed (only the first poll after launch walks; later polls ~128 ms); guard test 234a314.
- T2/T3 (c-luna + Claude fixes): worker search index lazy. P30 3 cold starts: PSS 576 MB -> 196-249 MB, scan-done 17-30 s -> 8.2-10.9 s, today 0.41 s, list 1.4 s. After the first search PSS returns to ~630 MB: the search index itself is ~400 MB -> follow-up T2b (smaller search index). Codex's "scan waits for startup sync" rejected (delayed note list to 3-15 s).
- T4/T6/T7 ad4f31f (Mac Settings real mode + health line; prelude marks removed). T5/T6 scripts 592dea7 (blocks of 5, health check nightly).
- T8 AGENTS.md 971c876 (force-stop before cold-start measurement). T9 Mac disk 17 -> 34 GB free. T10 A24 backup: pending connection.


## Wave 11 (2026-10-20): close wave 10 + settings/providers/sync (plan: docs/superpowers/plans/2026-10-20-settings-providers-sync.md)
- S2 screenshot notes: reading view re-reveals on note change (7f3b37c); editor paints the match as a span background, since an unfocused field paints no selection (b0f34d5); same-query second result reveals again (5b789f8). P30: 'Cervejaria' highlighted.
- S3 images: collapse to a 64 px strip, per device (fold_state.json, keyed by asset path); editor via image toolbar, reading view via button (dffcf31). P30 verified, note unchanged.
- S4 list subtrees: OPEN. Codex reading-view version discarded (parallel list renderer lost inline parsing). Needs hidden ranges in the block loop + an editor-side collapsed block.
- S5 DB projection (a63df5a, b0f34d5, 5b789f8): every index build inserts missing nodes (no revisions published, import mapping respected). Mac 103 -> 9,853 nodes. P30: FTS delete-by-UNINDEXED-id made the first projection quadratic, searches waited 12-13 s; fixed, queries ~1.6 s incl. adb overhead.
- S6 memory (0a515e8): worker drops the search index after 60 s idle. P30 PSS: 252-318 MB before a search, 570-597 MB right after, 267-270 MB a minute later. '<=350 MB after a search' met only after the idle window.
- Keep query on back (88d02cb).
- Settings: calendar feeds have no built-in owner URLs, blank = off (a63df5a, 5b789f8; owner's vault settings now hold the URLs + group explicitly). AI: local-first preset menu + cloud presets (OpenAI, Claude, Gemini, Mistral, OpenRouter), keys in OS secure storage (a2993c2). Screenshots: Mac folder picker, uv lookup (a97a2b3). Scripts already read the Studio URL from ai.json (no change).
- Sync: 'WebDAV (any server)' backend, single PUT, https-only (ef36c19); device round-trip not done yet.
- P2P spike: iroh 1.4 endpoint arm64 .so 5.4 MB; Ouisync v0.9.4 pre-1.0, git-only crate. LAN sync timing needs a prototype (own plan).
- Full suite 1620 pass; codex review: 4 Important fixed/ruled, 3 minors deferred (fold store late load, concurrent fold writes, toolbar position after collapse).
- Release 0.19.2 blocked by: S4, S6 peak memory.

## Wave 12 (2026-10-21): leftovers + new findings
- S4 list-subtree folding, editor + reading view (d4abe47, bf8b063, 940fef9, 68c2968): tap a bullet to fold; works across task blocks; offsets/source unchanged; selection into a fold unfolds it. P30 2023-03-29 verified (no stray bullet, no leftover blank lines, note mtime unchanged). Span build 2,000 blocks/500 folds: 9 ms (codex v1: 179 ms).
- S6 memory: packed search index v4 (d3da535, 7d7df67): loaded index 540 -> 175 MB on the Mac; P30 PSS 317 MB before a search, 353-371 MB right after (was 570-597), back to ~270 a minute later. 40 real queries identical before/after. Corrupt v4 files are rejected and rebuilt.
- Fold minors (26f39d2): late store load, serialized writes, toolbar under a collapsed image.
- Projection duplicates dropped, skipping nodes used by revisions/edges/import mappings (599b2c0, 2f76b1d).
- WebDAV against a real server (rclone, 4493638): edits never arrived because plain WebDAV doesn't propagate folder ETags; now full listing in WebDAV mode. Test: 20 notes, 12 MB file, edit, delete.
- New: day title of another year unreadable next to a back button (459244e, c109fc2): compact arrows, two-line small title; P30 verified.
- P2P: sendme/iroh builds for arm64 (9.4 MB CLI) but aborts on Android outside an app ('android context was not initialized'); LAN timing needs an in-app harness.
- Full suite 1641, tylog_core 406. Codex review: 1 critical + 4 important, all fixed with tests.
- Open: S6 target <=350 MB right after a search missed by 3-21 MB (index cost now ~50 MB; baseline ~317 MB); P2P LAN timing.
- Memory target revised with the user (2026-10-21, option 2): <=350 MB idle, <=400 MB right after a search; met (P30 270-317 idle, 353-371 after). Baseline profiling (Dart heap ~171 MB idle) moves to the next wave.
- 0.19.2+154 released (CHANGELOG); A24 install pending its connection.

## After 0.19.2 (2026-10-21, user UI requests)
- Title bar: day arrows removed (tap the date for the calendar), back-button slot always reserved, so the date no longer jumps or shrinks (893d596). P30 verified (Today vs Tue 20 Oct identical position/size).
- Calendars: any number of feeds, none by default; Google / Outlook (ICS links), IADE preset (classes, lab or both), Other (fa421b9). Owner's two IADE feeds migrated with ids and cache. P30 verified.
- Screenshot OCR settable from any device via ai.json; the Mac applies it every minute and publishes its running mode (fa421b9, 9f3aa1c). Readable status times.
- Found: Mac screenshot agents were broken since 10:09 (schedule agent deleted, watcher not loaded; launchctl bootstrap error 5 race). Fixed (48f0acd); agents restored to watch + 03:00 schedule via the synced setting; verified both loaded.
- Agenda showed 183 items on the P30: calendar settings did not sync (.tylog) and the phone migrated the IADE feed without its group. Calendar list now syncs via _system/settings/calendars.json (14ffafd, 435decc; seeded from the Mac). P30: Agenda 4.
- Today agenda timeline (17c0e8b + tint fix): times, room, sorted across calendars, moving now dot, running events tinted. P30 verified 11:55. Ornith 1.5 35b (Studio Ollama, 64k) drafted the widget but it did not compile and it edited 10 unrelated files: reverted, rewritten by Claude. Unsloth Studio API key rejected (401); pi provider studio-ollama added.
- 0.19.3+155 released (2026-10-21). Open: A24 idle PSS 386 MB > 350 idle target (P30 270-317) -> baseline memory profiling next wave; P2P in-app harness.

## Next (2026-10-21, after Settings pages / Windows build)
- Settings as pages: done (40af289, 3533789); P30 + A24 + Mac verified. Screenshot thumbnails no longer flicker on sync/index updates (0a2f121, P30 14 frames identical).
- Windows: CI builds a zip with source-built engine (run 39608752041). Waiting: user smoke test on Studio.
- Windows single file with self-update (user choice, design agreed in chat): `TyLog.exe` = small Rust launcher with the app packed inside; first start per version unpacks to %LOCALAPPDATA%\TyLog\app\<version> and runs it, old versions removed; self-update like the Mac (GitHub latest release, TyLog-windows.exe + sha256, detached helper waits for exit, replaces the single exe, relaunches); no update offered when not started from the single file. Caveats: SmartScreen "unknown publisher" without a code-signing certificate; self-extractors are flagged more often than installers (fallback: Inno Setup installer). Needs a plan, then two releases to test the update on Studio.
- Screenshot note layout redesign (before the next release): desktop two columns (picture maximised left, text right); phone layout to be decided.
- Then: release 0.19.4; memory baseline profiling (A24 idle 386 MB > 350); P2P in-app test.
- 0.19.4+156 released (2026-10-21): Settings pages, screenshot view, steady thumbnails, single-file Windows exe with self-update (Rust launcher tool/windows_launcher). Update test on Studio pending (0.19.3 test exe -> 0.19.4).

## Wave 13 (2026-10-22): open items + user findings (plan; P2P harness moves to its own session)
Screenshot-mode "overwrite" closed: the user changed it by hand while the picker was broken.

| # | Task | Owner | Done when |
|---|---|---|---|
| W1 | Timeline graph misses read books: `buildTimelineGraph` (packages/tylog_core/lib/src/graph.dart) takes only `kind == 'article'` and read days only from recently opened (`_mergedRecent`). Include books (and other read kinds), and take read days from the daily `== Reading` log lines too, so deleted/rated items keep a day | codex | core test: a book read on day X gets a `read` edge; a logged-but-deleted article shows on its day; Mac timeline shows the user's read books |
| W2 | Reading log: a trashed article is logged as "- Read: <title> — 🗑" (app_mobile.dart `_logReading`). Confirm with the user what it should say (e.g. "Dropped: <title>" or no line) | Claude asks, codex fixes | test for the trash line |
| W3 | Bullet list: "problem with the dot list" + a leading dash also turns into a dot. Reproduce first on the P30 in a scratch note (never real notes), record exact keystrokes and before/after source, then fix in the rich editor | Claude repro, codex fix | failing editor test reproduces it before the fix; P30 retest |
| W4 | New entity dialog (`_createEntity`): kind is a dropdown of existing kinds (person, place, organization, event, project, website + every kind already used in the vault) with "add new kind"; default none chosen; fields follow the kind (email for person/organization, link/map URL for place/website, address for place); any entity can add a "link" property | codex (dialog), Ornith (kind list helper + test) | widget test: choose place → link field, no email; new kind appears next time; created header has `link:`; entity header shows the link tappable |
| W5 | A24 idle memory 386 MB > 350: profile build on the A24, compare Dart heap / native / graphics with the P30 (270-317); fix the biggest difference | codex measures, Claude reads | A24 idle PSS <= 350 MB, numbers in this file |
| W6 | Flaky `workspace_revision_cache_test` (desktop variant): run it 30x, find the timing dependency, fix | codex | 30/30 passes |
| W7 | Settings: search box on the Settings home (finds a setting by name and opens its page); two-pane layout on wide windows | codex | widget tests: search "OCR" opens Screenshots; >= 900 px shows list + page side by side |

User answers (2026-10-22): W2 keep the 🗑 line, add the source URL so a deleted article can be found again (today only the title is kept). W1 timeline edges: added, last opened, finished; finish day stored as a `finished` property when an item is finished. W3 cause: the time button appends `- HH:MM` at the end of the daily note, i.e. inside `== Reading`; fix: insert before the Reading section (helper lib/journal_insert.dart). Tasks split small so Ornith output can be judged.

Order: W3 repro and W2 question first (cheap, need the user), then W1, W4, W6 in parallel; W5; W7 last. Release 0.19.5 only after all are verified on the Mac and a phone.
Wave 13 results (2026-10-22):
- W3 done (5dff5a1): the time button inserts before `== Reading`. Ornith's raw-text helper had a wrong spec (the editor shows the heading as "Reading", not "== Reading"), so it was dropped and the lookup uses document blocks.
- W2 done (bd9d808): the trash line keeps the source link. Ornith wrote readingLogLine; the test caught its null-rating bug.
- W1 done (96a2c20, 2e8e043): the timeline shows only articles you opened or finished (cause: 200-node bound vs thousands of pipeline articles); added/opened/finished edges; finish stores `finished:`; phones get a vertical timeline (newest at the bottom). P30 verified.
- W4 done (ad182e5, 2e8e043): kind dropdown (standard kinds + vault kinds, type to add), fields per kind (email / address / link). Ornith wrote entity_kinds.dart (6/6 correct first try). P30 verified (place -> address + link).
- W7 done (a41c7cf, 32feb57): Settings search and two-pane >= 900 px. P30 verified ("ocr" -> Screenshots).
- W6: not reproducible (30/30 alone, 10/10 with the workspace tests); codex's speculative sync change reverted. Watch the full-suite runs.
- W5: A24 idle 242-246 MB, P30 250-324 MB over 30 min (both under 350). The 665 MB P30 reading came after ~1 h of use plus an install; a post-install launch scans in ~35 s CPU and settles at ~300 MB. Peak-after-use profiling stays open.
- Release blockers (2026-10-22 afternoon): the 665 MB P30 reading reproduced as Library > Screenshots: each group was a SliverGrid, which builds its first card even off-screen, so ~370 thumbnails decoded on opening (P30 290 -> 646 MB; scrolling to 895). Fix 5103398: one lazy row list + image cache 32 MB. P30: open 279 MB, 40 swipes 329 MB; A24: 295-311 MB. Per-action P30 numbers: search +40 MB, screenshot open/close x5 flat, journal 90 swipes ~340, graph modes <=337, articles ~+60 then flat. Timeline titles + Settings subtitle fixed (c5afa9d). A24 checked by eye (entity dialog, Screenshots tab). Mac check: user.

## Parked: pt-pt pack audio on Studio (2026-10-30, resume after the weekend TyLog run)
State: all 98 clips exist in `tylog-pack-pt-pt/assets/audio` (25 from torch Chatterbox on the Mac, 73 from Studio). Scored on Studio STT (large-v3-turbo): 80 pass 0.9, 18 fail (worst 0002-dialogue 0.68, 0028-audio2 0.75, 0058-dialogue 0.83, 0040-audio2 0.83, 0046-audio1 0.84). Round-1 backup: session scratchpad `audio-round1`.
Why it stalled: the TyLog ornith worker reloads ornith and evicts Chatterbox from Studio (16 GB); the earlier "GPU crash" was this eviction. Studio setting "Keep multiple models loaded" is now "When they fit". Never run audio generation on the Mac (rule: berloga-tts-on-studio-not-mac).
Resume:
1. Wait until the TyLog run is idle (or lower ornith context), then `POST /v1/load` Chatterbox-GGUF.
2. `python3 tools/tts_studio.py --clips=<failing ids>`; rescore with `STUDIO_URL=http://desktop-vdsrh2e:8888 python3 tools/check_audio.py`; keep the better take per clip; repeat for clips still < 0.9.
3. Rebuild pack (`tools/build.sh`), `pack-validate`; then P30 install test. No release until the user says.
Tools (uncommitted in tylog-pack-pt-pt): `tools/tts_studio.py` (Studio API, auto-reload, `--clips=`), `tools/check_audio.py` (`STUDIO_URL` = Studio STT). Studio engines vLLM/SGLang: skipped by the user (WSL VM cannot start, HCS_E_SERVICE_NOT_AVAILABLE).

## Enrich backfill fast (2026-10-30, user: "go", status every 5 min)
Cause of the slow run: Ornith 35b reasoned before every answer (57 s/day, 12/20 days blew a 4000-token cap; uncapped = 185-900 s and timeouts). Fix a591c17: thinking off + JSON-constrained + max_tokens 4000 -> 3.2 s/day on the 20-day bench, 0 failures, 16/20 vs 18/20 earlier mentions kept on days both finished. PROMPT_VERSION kept at 4.
- [x] Bench 20 days thinking on/off (scratchpad bench.py)
- [x] Commit + merge a591c17, worker re-enabled (launchd), run-request.json written (process now)
- [x] Backfill days: 994/995 (2026-10-31 00:23)
- [x] Backfill screenshots: 2519/2519 (2026-10-31 02:56; one rerun after a clean early exit at 1672)
- [x] Error check: 9 log errors; 7 old-code screenshot errors and shot-09ddd22b succeeded on reruns, 2022-07-19 hit the 4000 cap -> rerun at 12000 (33 mentions); cap now 8000 (33bbca8), date-flaky test fixed (3a75387). All 995 days + 2519 screenshots have results.
- [ ] Optional later: thinking-on second pass only for days where the fast run finds nothing

## Audio notes v2 (2026-10-31, user: "run the work", loop, status every 5 min, max token save)
Spec docs/superpowers/specs/2026-10-31-audio-notes-v2-design.md, plan docs/superpowers/plans/2026-10-31-audio-notes-v2.md. Haiku subagents + pi/Ornith (when Studio GPU is free); Claude at gates. Text in ru+en+pt always (critical). Mac: no models > small, 4 GB guard.
- [x] T2 metrics script + baseline (f094597): 205 lines, 40 loops, 51 mid-cut, ru 66 untranslated
- [x] T1 hard deadline on Studio calls + guarded Mac fallback (4422241, 158 tests); free mem = free+inactive+speculative
- [x] T1b guard + small cap on every local transcription (5a97cc3, 181 tests); tiny language probe stays unguarded (tiny < small, allowed)
- [x] T3 STT bake-off: primary whisper-large-v3-turbo, secondary qwen3-asr-1.7b (best on names, no punctuation); large-v3 too slow (72 s/clip); parakeet silent on music (Phase 2 music gate option)
- [x] T4 speech map (26267f6; regions merge only across pauses < mark_gap)
- [x] T5 hallucination filter + sentence lines (95b9177, 181 tests)
- [x] T6 sidecar + edit-protected rendering; Dart stable same-second order (0c52630, 192 py + dart green)
- [x] T6b pinned span on re-run (6143966, 194 tests)
- [x] T6c last user-edited line pins at most +20 s (3a1b44e, 195 tests)
- [x] T7 v2 path in worker, ru/en/pt always (a579f58, 216 tests)
- [x] T7b/T8b legacy Translation sections removed on first v2 run; translation merges into a fresh read (657b86d, 218 tests)
- [x] T7c a finished transcript re-queues its translations (00f98f4, 219 tests)
- [x] T8 translation lines follow transcript lines; failures marked (039b076, 199 tests; state in sidecar translations[target])
- [x] T9 theatre re-run: 3 min transcript + ~2 min per translation; loops 40->0, mid-cut 51->19, ru untranslated 66->13, en 0; readable sentences; agent reloaded
- [x] T10 translation target-script check + retry + marker (443cefa)
- [x] T11 doubtful from disagreement (348412e, 226 tests): threshold 0.01 = 13% chunks, i.e. only zero-overlap chunks; name errors sit in agreeing chunks -> T12 arbitrates every chunk with agreement < 0.95
- [x] T13 context pass (04558db, 249 tests); shared llm_chat
- [x] T12 arbitration (cfb3313, 253 tests): 0.95 -> 142/151 chunks get an LLM call
- [x] T15 ensure_model reloads Ornith at 64k when loaded at 8k; empty reply -> clear error (c7dc4c8, 256 tests)
- [x] T15b (3e74906, 257 tests) T15 checked the wrong field: Studio max_context_length stays 8192 even at 64k (context_length shows the loaded value, but native on default loads) -> worker looped reloading. Fix: drop the field check; empty reply -> reload at 64k with force_cancel_active, retry once
- [x] T14 theatre re-run with context + arbitration: 3 min; 30 chunks fixed well (aristocratas, Barreiro, Hermano José), Summary/Scenes(23)/References(9) written
- [x] T16 (9b8e2b4) context sections in the first target language (ru), not the transcript's; glossary gives corrected spelling of misheard names (heard -> spelling), arbitration may use spelling
- [x] T17 (e462376, 263 tests) (?) only when arbitration says doubtful AND engine agreement < 0.3 (59 doubtful chunks -> 12; now 30% of lines carry (?), most read fine)
- [x] T18 re-run: (?) 154 -> 18 lines (3.6%), glossary corrects Deméter/elefantes/Moçambique/Yorick; ru failed 10 (2%), en 1
- [x] T19 (bb14d15, 266 tests; verified 19:58: Summary/Scenes/References in Russian, references now right: agelast stone, Demeter/Persephone, Aristophanes) Summary/Scenes/References still Portuguese (Ornith ignores the language instruction): generate in source language, then translate the section lines into ru through the validated translate path
- [x] T20 Phase 4 tasks written (plan: Tasks 21-22)
- [x] T21 (db67edc) translations wait for the context pass; windows of 40 lines with Summary + glossary + previous 10 pairs
- [x] T22 (a95e8e8, 280 tests) review pass: score 1-5 per line, retranslate < 3 once with thinking on, (?) if still < 3
- [x] T23 translations with context + review: ru mean 3.89, en 3.93, 15 min each; ru first window 00:27-07:59 failed (10 lines)
- [x] T28 (63a1926, 287 tests) (a) Studio reverts Ornith to the default load after idle (context_length == native_context_length is the default-load signature, seen twice): load at 64k before each job's LLM stages when that holds, keep the empty-reply fallback; (b) a failed window splits in halves before single lines; (c) review reply: JSON mode + one retry; (d) audio_metrics counts '(?) [sem tradução]' as failed
- [x] T29 ru after T28: failed 10 -> 5 (1.0%), mean score 4.06 (target met); en 0 failed, 3.93
- [x] T24-26 Phase 5 app (codex): parallel text + markers; Summary/Scenes/References; Re-process; toggle read-only (analyze clean, 1755 tests)
- [x] T27 P30 release build on real vault: parallel original/ru, Summary + Scenes in ru, RU/EN chips work
- [x] T30 no add-translation chip for the source language (1756 tests)
- [x] T31 P30: audio note screen shows 'No transcript yet' + 'Request transcription' for 5-15 s while the note loads (risk: needless re-transcription) -> loading state; transcript load must not wait for audio
- [x] T32 P30: each [—] gap renders as two stacked '—' chips in parallel mode (~200 on the theatre note) -> one muted row per gap, consecutive gaps merged
- [x] T33 user: language/view header takes too much space -> one compact row (parallel toggle icon, source chip marked original, translation chips, translate action); drop the 'Language: X' line
- [x] Release v0.20.6+164 (user: go; Mac check not needed): run 41246968798 success, 8 assets, APK has libtypst_flutter.so, installed on P30. First run cancelled by GitHub's macos-14 brownout -> apple job on macos-15 (70598b6), tag moved before publish
- [x] T34 (1761 tests) user on 0.20.6: split toggle and RU/EN/PT seem to do nothing, 'transcribe doesn't work': controls work, but Summary + 25 Scenes + References fill the screen above the transcript, so the change is off-screen. Collapse Scenes/References to one line with count (Summary already collapsed); transcript starts under the header. Split toggle misaligned (32 px filled circle vs chips) -> same chip shape/height
- [x] T35 (602c628, 290 tests) worker: Summary/Scenes/References in every language (source + ru/en/pt targets) as '== Summary <lang>' etc.; legacy unsuffixed sections removed on re-run
- [x] T36 (f675cfe, 1765 tests) app: sections follow the selected language chip; source chip (PT) selectable = original only + its sections; legacy unsuffixed sections as fallback
- [x] Release v0.20.7+165 (user: go): run 41256415780 success, 8 assets, APK has libtypst_flutter.so, installed on P30
- [x] T37 song mode (1989a1c, 301 tests); 3 songs re-queued 2026-11-02 - songs (2026-11-01: Amy Winehouse 'Back to Black' en; Flor Damico 'cosas claras', 'delincuente' es; MP3 320k 44.1 kHz + cover art, files valid): not transcribed. Causes: Studio offline (no ping) -> Mac fallback small model; VAD cut the singing -> 'you' / [—]; job then failed on the LLM stage (Studio). Need a music mode: no VAD gate, 30 s windows, chorus repeats not treated as loops, language per song (en/es), lyrics-friendly engine on Studio
- [x] T38 closed by Wave 14 B3 (source MP3s were sped up) - song playback at wrong speed/pitch (user report): files are clean; suspect two players at once (daily audio card + note screen) or speed state; reproduce on the device the user used
- [x] T39 closed by Wave 14 B1 - Translate tab redundant now that Transcribe shows translations side by side -> rethink the tab/menu line (design with user first)
- [x] T40 closed by Wave 14 B2 - screenshots must get the same ru/en/pt translations as audio notes (OCR text -> Translation sections, same worker path + review); design after T39
- [ ] Monday (user): Mac GUI check; user test with a Russian recording on a familiar topic; release only after user OK
Issues found during the run:
- T1: job without a Studio connection still ran local faster-whisper uncapped/unguarded -> T1b
- T6: pinned-span rule not implemented -> T6b; legacy lines survive merge as user lines -> T7 clears them after backup
- T7: translate toggle in lib/widgets/audio_processing_settings.dart is now a no-op (ru/en/pt invariant) -> Phase 5 app: remove or relabel it
- T14 run 1: context pass failed, 'not JSON' = empty reply; Studio had ornith-1.5:35b at max_context_length 8192 -> T15
- T14: references partly invented by the local model (Paulo as 'Hades/Padre'); marked (AI); user Context or a cloud model is the lever (user: tune local now)
- T13: translations may run before the context pass (sweep queues them once lang is set) -> Phase 4 translation must wait for context
- T7: legacy Translation sections not cleared; translation path reads note too early -> T7b/T8b

## Open items audit (2026-10-31, whole file re-read)
Closed by later waves: 0.18.0 tag (superseded by 0.18.1), empty module dirs (W8 #5), startup scan (W8 #3-4), diarization (W8 #8), smaller search index (W12 v4), WebDAV round trip (W12 rclone), fold minors (26f39d2), A24 idle memory (W13 W5: 242-246 MB), screenshot layout (0.19.4).
- [x] 2026-10-15 adb junk-text incident: real-vault daily 2026-10-15 has no 'п' / 'р-н' lines (checked 2026-10-31).
- [x] Revisions Mac -> P30 (W7 #3, W8 #6/#15): found the Mac stops the revision poll when its window is closed (hide-on-close -> lifecycle hidden -> stopCloudPolling); desktops now keep polling. Unit-tested; Mac in-app edit check skipped (user away). Revisions come only from in-app edits, not file edits.
- [x] Peak-after-use memory (W13 W5), P30 0.20.5 release, real vault, 6-10 rounds of Journal/Library scroll + Search/More/Today: cold start settles 274 MB; under use 353-388, idle+60 s 334 (targets <=350 idle / <=400 active met). Flat under use, no growth per round.
- [x] Post-sync/post-update memory (P30 600-860 MB): cause = scanner shipped every non-note vault file (17 m4a, PDFs, 3.5k enrich JSONs) to the Typst engine whenever one note re-parsed; now compile inputs only (P30: 826 -> 342 peak, settles 277). Also: embedding model unloads after 60 s idle (Mac 790 -> 294 MB). Sync itself is fine (harness: 21.7k listed + 2.7k downloads, +47 MB).
- [ ] Mac check of the W13 release-blocker fixes (W13: "Mac check: user").
- [ ] Windows self-update test on Studio (0.19.3 -> 0.19.4 pending since 2026-10-21; updater hang log %TEMP%\tylog-update.log): needs the user at Studio.
- [ ] A24 backup (W9 T10): needs the A24 on adb.
- [ ] P2P LAN timing: in-app iroh harness (moved to its own session).
- Parked by user: Portuguese pack audio (W8 #9-11, #17; 18 clips < 0.9), pack repo IADE/licence review.

## Wave 14 (2026-11-02): extraction UX + fixit backlog (plan ~/.claude/plans/fancy-swinging-steele.md)
Codex (luna/terra) for major UI tasks, haiku for small ones, Claude reviews at gates; Studio = app models only.
- [x] D1 Search opens the result before closing; failure says so (bcbf623, 1784 tests); confirm on P30
- [x] A1 Processing screen with retry, More > Views + badge (1f6bbf2)
- [x] A2 every add action shows "Queued -> see Processing"
- [x] B1 tabs Comments · Text · Properties; no Translate tab/button; missing language chip with progress/retry; Re-process in ⋮ (T39, fixit 11-02)
- [x] B2 screenshots: worker translations (9afc241) + app Text view
- [x] B2b (c488c56, 315 tests; worker reloaded) worker paused 12:25: first sweep queued 207 screenshot jobs (2500 in vault) -> auto only last 7 days, audio first, prune queued backlog; then reload org.tylog.transcribe
- [x] Songs (T37) re-run done: lyrics recognised (Back to Black, cosas claras), Summary/Scenes/References in ru/en/pt; song translations queued behind the pause
- [x] B3 not an app bug: the vault MP3 is a sped-up copy. Original 'Flor Damico - Delincuente.wav' (A24 Download, 48 kHz/24-bit) is 202.4 s; vault MP3 (LAME 3.99, lowercase tags) is 162.0 s = 1.25x faster, ~+3.9 semitones. Both Flor MP3s were sped up (delincuente 1.249x, cosas claras 1.349x): replaced in place 2026-11-02 with 320k MP3 from the WAV masters (tags/cover kept, old files in scratchpad), re-queued for transcription (old timestamps were wrong). Was: song playback speed/pitch (T38), Flor Damico songs only (LAME 3.99, ID3v2.4, ReplayGain side data; Amy's ID3v2.3 file fine). P30 13:06: one AudioTrack started (no double player); pitch can't be measured over adb. Needs user: device + stutter vs constant shift, on the new build
- [x] C1 copy line / copy all (original, RU, EN, PT, side by side)
- [x] C2 (a9705f4) export Markdown / PDF via share sheet
- [x] C3 (a9705f4) "Open as page": translation as an editable linked note
- [x] D2 OCR written after a screenshot's first projection stayed out of full-text search; now re-projected on hash change (423fa84); confirm 'MONSANTOS' on P30/Mac real vault
- [x] D3 @ autocomplete: hang on @fixit, jumps, popup covers text, new page at bottom (10-05, 10-07)
- [x] D4 indent typed after a list glyph now nests (dcf94b0)
- [x] D4b no Tab/Shift-Tab and no mobile indent/outdent control exists: add them
- [x] D5 already folded under the More row since 51bcbe2 (no change); confirm on P30
- [x] D7 screenshots library: newest first, no grouping (ec7b48f)
- [x] D8 screenshot shelf sort/group choice is not persisted (shelfPrefs const {}): remember the user's choice
- [x] A3 (8b94f9b) P30: Processing lists old October failures first; order running > queued > newest, failures older than 3 days folded under 'Older failures (N)'
- [x] B4 (3fe46d5; 3 songs re-queued to pick up titles) P30: song notes keep 'Audio 20261101-143642' titles, so searching 'Back to Black' finds nothing; worker sets title 'Artist — Title' from tags when the title is still the default stamp
- [x] B5 P30: a song opened from Search shows as 'Entity' in results and opens the generic page view (sections as raw lines) instead of the audio screen with the Text tab
- [x] B6 (5f19a00; songs re-queued 13:21) song jobs end with lang None/langs [] (song mode never sets language) -> no translation jobs, no source-language Summary, no source chip in the app. Detect language from the transcript text (llm_chat, like screenshots), store lang/langs
- [x] B7 (00b8e1b) audio screen opens on Comments; open on Text when a transcript exists
- [x] P30 check 13:41: Processing + badge, search opens tapped result, song opens on Text with ES/RU/EN/PT, PT summary, side by side, ⋮ Copy all / Export / Open as page / Re-process. Not driven: @ autocomplete, indent, screenshot Text (covered by tests) (release build, real vault): Processing, search, tabs/copy/export/open as page, screenshots Text, @ autocomplete, indent, OCR search
- [x] D6 closed as unknown: no offline loss path in sync code (path_sync, conflicts, deleteLocal guards); 10-07 revisions intact; no sync trace for that window; reopen if it recurs - entry lost offline (10-07): sync_trace first
- [x] Release 0.20.8+166 published (8 assets, libtypst_flutter.so in APK), installed on P30
- [x] E1 (44ed8c3) user 11-03: journal tasks ugly (emoji ✅ glyph on Android, empty flag/date/clock/repeat chips, tall rows): compact row, Material checkbox icons, chips only for set fields; P30 checked
- [x] E2 (c5ccb09) user 11-03 'where are new bookings': OpenLabTwin missing from Settings root (take(6) predates it); Today Incoming showed requested bookings only on their start day and ideas only on their creation day -> today lists every pending request from today on + every new idea, sheet shows the date
- [ ] E3 user: sign in to OpenLabTwin on the P30 (email code), then confirm bookings in Today > More · N incoming
- [ ] E4 user 11-03 new screenshot missing: not on the Nextcloud server (newest 11-02 23:26); Mac watcher fine -> phone (likely A24) Nextcloud auto upload not running; check on A24 via adb
- [x] Release 0.20.9 with E1/E2 when user says go - closed: superseded, 0.23.1+172 and later releases shipped; 0.24.0+175 is next
- Deferred: image wrap/crop/anchors (10-07) - separate design

## Wave 15 (2026-11-03): entities + boards P1 (plan: docs/plans/2026-11-03-entities-boards/README.md)
Workers: codex gpt-6.1-terra (tasks), gpt-6-luna (small fixes), pi Ornith 35b on Studio (new small files/tests). Claude reviews + runs Flutter tests (codex sandbox blocks them).
- [x] A project = entity kind, part_of in index (v14), childrenByParent
- [x] B kind registry: icon + label per kind (_system/settings/kinds.json)
- [x] D entity page: Part of / Contains, magic "Part of…"
- [x] E entity list as tree
- [x] F1 board model (board.dart 135 lines, 12 tests)
- [x] F project kanban (board file v1, columns)
- [x] H issue lines: @Project @fixit = kanban card (status = inline #metadata on the line)
- [x] G1 namespace planner (pure fn, 7 tests pass)
- [x] G Logseq namespace titles -> part_of (apply + maintenance UI)
- [x] P1 review + full test suite + macOS /verify: review+suite done; Mac verify found 5 issues (verify-mac-p1.md) -> 4 fixed; round 2 found #6-#10 -> #6-#8 fixed; #9 = entity body nested fixed-height scroll (found on device), #10 flaky in full suite -> codex terra (sandbox could not run flutter). Full suite 1866 pass
- [x] P1 committed 5f2696d
- [x] P1 phase end: P30 profile build on real vault (source-built typst .so, cold start index v14: 10059 notes in 23 s, no rebuild storm, no errors)

Issues found:
- [x] USER DATA 11-03: duplicate OpenLabTwin pages: notes/OpenLabTwin.typ (kind note, id 20261103-104633) + projects/OpenLabTwin.typ (kind project, id 20261103-104705); daily links the note copy. merged with user OK: daily refs -> project id, empty notes copy deleted (backup in session scratchpad)
- [x] P1.1 (user 11-03: no app-wide scrollbars) entity page body is a fixed-height Expanded viewport with hidden scroll; content below the fold looks missing (found 11-03 on Mac). Real cause: editor IS the page scroll (Expanded); header card + EntityRelationships + references panel are fixed chrome above/below it, leaving ~90 px on short windows. Codex declined a shared scroll (editor windowing). Fix: compact chrome - Part of/Contains move into the header card as one wrapping row
- [ ] FLAKY under load: workspace_controller_test 'worker publishes newly scanned issues' timed out once in full suite; 3/3 pass alone
- [x] PRE-EXISTING (fails on 49cf87b too): processing_screen_test 3x 'Retry preserves the <worker> payload' - Retry TextButton not found. Cause: fixed Oct 31 timestamps aged into collapsed 'Older' section; fixtures now use current time (luna)
- [x] P1 review (docs/plans/2026-11-03-entities-boards/review-p1.md): 11 findings. Batch 1 board/issues/kinds #1,4,7,8,10,11; batch 2 namespace/relationships #2,3,5,6,9 -> codex terra x2: 10/11 fixed (#1 mutateNote, #4 sync queued, #7, #8, #10, #11, #2, #3, #5, #6); #9 fixed by luna (clears project:, drops part_of entry). Full suite 1855 pass, core 502 pass
- [x] P1 full suite 1845 pass / 6 fail: 3 pre-existing above + issue drag no write (H), EntityHeader kind text 'person' gone (B), entity creation during blocked scan (B/D) -> fixed (header label app fix; creation test updated; issue test polled file instead of hanging completer). Now 1848 pass, 3 pre-existing fail
- [x] B test opened a non-vault folder (fixed: create vault, then reopen)
- [x] G1 pi (Ornith 35b) wrote planner but clobbered its test to a fragment + left verify.sh/run_verify.sh in root (removed); test handed to codex luna
- [x] F1 pi again clobbered its test file (19-line fragment, does not load); board.dart kept, test to codex luna. Rule: pi writes impl only, codex writes tests
- [x] codex sandbox cannot run dart/flutter test (telemetry + SDK cache writes): F1 luna fix was blind and still did not compile. FIXED with scratchpad cx.sh wrapper with --add-dir for ~/.dart-tool, ~/.pub-cache, flutter/bin/cache

## Wave 16 (2026-11-03): P2 mounts + GitHub (plan: docs/plans/2026-11-03-mounts-github/README.md)
- [x] P1.1 entity page: Part of/Contains in header card, compact header; editor >= 50% of 632 px (90 -> 330 px)
- [x] P2-A composite storage + mount registry (core): 506 core tests pass
- [x] P2-B1 controller loads mounts.json + index/scan through CompositeVaultStorage (worker too)
- [x] P2-B2 ext/ notes read-only in editor + badge (badge padding -> tokens)
- [x] P2-B3 Settings > Extensions page (test-only issue: scan must run in real async zone; codex full-access fixed). Full suite 1874 pass
- [x] P2-B0 composite rejects ext/ writes, sync excludes ext/ (codex, partial P2-B run)
- [x] P2-C GitHub client + device-flow auth (lib/github, 4 tests; UI comes with P2-B/D)
- [x] P2-C2 desktop: use existing `gh auth token` (GitHub CLI login) when present; device flow only for phones (user 11-03: official login, no key creation)
- [x] P2-D GitHub pull mount (sha check, zipball, safe extract, atomic swap, 6 h refresh, Add GitHub repo dialog); live fetch check pending in P2 Mac verify. Suite 1880 pass
- [x] P2-E pack updates from GitHub releases (source in install record, not manifest; daily check, persisted notice). Widget tests for Modules page missing -> covered by P2 Mac verify (install v1.3.0 from GitHub)
- [x] P2-F0 per-file git blob shas in mount cache meta (= git hash-object)
- [x] P2-F1 outbox + pusher core (lib/github/github_outbox.dart): entries, push in order, sha update, 409 -> conflict record
- [x] P2-F2a editing push-enabled ext notes: lock only when push false; composite allows writes for push mounts; save -> cache + outbox enqueue (controller)
- [x] P2-F2b Extensions page: Allow editing toggle (permissions.push), Push now, pending/conflict counts; pusher on 30 s debounce + resume
- [x] P2-F3a pull skips pending/conflict paths
- [x] P2-F3b Incoming review item 'GitHub conflict' with Keep mine / Take theirs
- [x] P2-G issue lines <-> GitHub issues (github: property, Send to GitHub, number written back hidden, closed<->done sync, #n chip)
- [x] P2-G2 no duplicate issues if local write fails after create (recovery record / match by marker in body) + Send action in Today issue menu (search query used literal '+': fixed by Claude; recovery map .tylog/github-issues.json syncs across devices). Suite 1900 pass
- [x] P2 review (docs/plans/2026-11-03-mounts-github/review-p2.md): 9 findings all fixed (#1 per-vault+repo@ref cache/outbox, no migration). Suite 1910 pass (5 P1). Batch A mounts/outbox #1,2,3,4,6,8; batch B #5 issue identity, #7 GitHub sign-in UI, #9 verify pack before update -> codex terra x2: BLOCKED 17:32, codex usage limit until 19:14 (no partial edits); resume then
- [x] P2 macOS verify (scratch vault): real GitHub issue round-trip (berlogabob/tylog-test-issues #1 created with marker, number written back, closed on GitHub -> Sync -> done), PT course repo mounted (86 notes under ext/ptcourse, per-vault cache), Install from GitHub v1.3.0 (72 lessons, source recorded)
- [x] P2 polish: Extensions settings subtitle repeats 'Extensions' (show mount count); issue card text drops project/marker titles
- [x] P2 P30 profile build (source-built .so). First start after install: one-off rescan 67 s (scan stage 51 s); 2nd cold start: today 0.45 s, index 1.8 s, scan-done 16.3 s (P1: 25.6 s). Watch the one-off on next update
- [ ] USER (11-03 chose reuse GitDoIt app): its client id (Iv1..., a GitHub App) returns 'Not Found' at /login/device/code -> enable Device Flow in the GitHub App settings or create an OAuth app; send client id
- [x] PT pack repo: lesson rework committed 293ced8, version 1.3.0 (voices/ left untracked: licence unknown)
- [x] PT pack 1.3.0 build (user 11-03: pause Ornith ~1h; 16:02-16:33, Ornith 64k + agents restored): bootout enrich+worker, unload Ornith, Chatterbox TTS --force -> check_audio -> pack -> pack-validate (scratchpad pt_pack_build.sh, running)
- [x] PT pack: GitHub release v1.3.0 published (tag on 293ced8, asset 29.3 MB, 268 files, 0 validate problems)
- [ ] PT pack: re-score all clips (script kept only last 25: 6 at 0.80-0.89); redo low clips in 1.3.1

## Wave 17 (2026-11-03): P3 whiteboard (plan: docs/plans/2026-11-03-whiteboard/README.md)
- [x] P3-A board model v2: free layout cards (note/entity/task/asset/url/text, x/y/w/h, frames, edges) in boards/<id>.board.json, backward compatible with v1 columns
- [x] P3-B canvas: Boards list, open/create whiteboard, pan/zoom, drag cards, positions persisted
- [ ] FLAKY again: 'worker publishes newly scanned issues' failed in a codex full run after the publish-listener fix (passes in Claude runs)
- [x] P3-C add content: note/entity/task picker, paste image (copied to assets/boards/<id>/), URL card, text card, connect cards with arrows
- [x] P3-D tree view: auto layout over part_of from an entity (database/heritage tree), "Pin to whiteboard"
- [x] P3 review (docs/plans/2026-11-03-whiteboard/review-p3.md): 10 findings fixed (#2 keep-both copy). Suite 1928. R1 data/correctness #1,2,6,7,8; R2 perf/paste/a11y #3,4,5,9(text+Paste button, no image paste: no new deps),10 -> codex terra sequential
- [ ] P3 macOS interactive verify: DEFERRED (Mac display asleep/locked at 23:42; needs the user at the Mac). Build installed; user app relaunched
- [x] P3 P30 profile build: first start after update scan-done 17.7 s (no one-off 67 s), 2nd cold start today 0.44 s / index 1.75 s / scan-done 15.0 s, no errors

## Wave 18 (2026-11-03): P4 connectors (plan: docs/plans/2026-11-03-connectors/README.md)
- [x] P4-A Connector interface + OLT places tree as read-only place entities (parent_id -> part_of, code as alias)
- [x] P4-B OLT items/assets/stock as read-only entities under their place (asset_place view), shown on place pages (fake-client tested; live OLT check pending: needs OLT sign-in on device)
- [x] P4-C GitHub Projects v2 / repo issues as board cards (read + status move) using GitDoIt GraphQL queries
- [x] P4 review (docs/plans/2026-11-03-connectors/review-p4.md): 8/9 fixed (#7 -> KNOWN app-wide ledger append). Suite 1944. A1 #2 stable ids,#3 link resolver,#8,#9 perf | B #1 own projects only,#7 decision log append | A2 #4 OLT pagination,#5 cache after sign-out,#6 refresh error status
- [x] KNOWN (app-wide): decision ledger writers read-rewrite (fixed Wave 19: appendBytes; Android 'wa' with read+write fallback); concurrent decisions can drop a record. Needs an append op in VaultStorage (incl. Android SAF). Not P4-specific
- [ ] P4 device checks (OLT live sign-in, GitHub project board live): need user

## Wave 19 (2026-11-04): pre-release fixes + A24 user test
- [x] Decision ledger append: VaultStorage.appendBytes (local: FileMode.append; Android SAF: native append mode "wa"); all decision writers use it
- [x] Flaky 'worker publishes newly scanned issues' deterministic (teardown race: await controller shutdown before deleting vault)
- [x] Profile APK 34c2271 via Nextcloud TyLog-test-builds/ (A24 not on USB)
- [x] A24 user test 01:17: entity header unusable on narrow phone (title wraps per letter, actions in title row) -> actions row/overflow
- [x] A24: real fixit lines are plain text ('fixit TyLog ...', 'TyLog@fixit ...') so 0 issues indexed -> detect plain-text project title/alias + marker/@marker
- [x] UNIFY U1: unified_board.dart Kanban|Whiteboard|Tree, one file, -wb read fallback, no deletion
- [x] UNIFY U2 (user 11-04): one Board per entity with Kanban | Whiteboard | Tree switch; one header button; Library > Boards lists every entity board (even without a saved file) + standalone whiteboards; migrate <id>-wb.board.json into the entity board file
- [x] A24: user opened a kanban with 'all in one place' (personal+project) linked to TyLog, cannot find it again -> asked user which screen
- [x] Screenshots not processed: org.tylog.screenshots watcher agent was not loaded (plist rewritten 11-03 14:49, cause unknown); re-bootstrapped 01:2x, processing
- [x] A24 01:24: 'Sign in with GitHub' -> 'GITHUB_CLIENT_ID is not configured' (build had no --dart-define; GitDoIt id also rejects device flow). Need: user enables Device Flow / sends OAuth client id; build passes --dart-define=GITHUB_CLIENT_ID; friendlier message when missing
- [x] FLAKY under load (pre-release stabilization pass): workspace_controller_test 'scanned issues survive index publication' + whiteboard_test 'entity Tree opens and pins nodes and edges' (2/2 pass alone)
- [x] (old) Profile APK on A24 (user tests P3 whiteboard, P4 OLT/GitHub boards, P1/P2 basics) with checklist

## Wave 20 (2026-11-04): one decision surface + OLT under Extensions (user OK)
- [x] Enrich pending suggestions only in Incoming (grouped per day, accept/reject markers/tags/mentions, decisions logged as before); daily page: no EnrichReview section, small 'N suggestions' chip -> Incoming filtered to that day
- [x] (superseded by M1) DEFERRED: Auto-entities block (// tylog:auto-entities, 19 dailies) stays in files; editor renders it as one folded line (codex declined: needs read-only block preserving offsets; base it on TyLogBlockStyle.protected, careful editor task) 'Auto: IADE · #tag' (byte-exact round-trip, no file rewrite)
- [x] OpenLabTwin moved into Settings > Extensions (sign-in, status, refresh, last error); old OpenLabTwin settings entry removed; Extensions = folders, GitHub, OpenLabTwin

## Wave 21 (2026-11-04, A24 feedback)
- [x] Incoming offered people who exist (kind note, case forms, Cyrillic, surname) — 8ccb5bd
- [x] Incoming freeze: per-mention NFD folding over 1356 pages (562 s) — cached; 7 days per page — 5863f60
- [x] Audio language swap: Studio first-seconds guess (pt) beat the text — text decides — 5863f60
- [x] A24 d651292: keyboard opens then closes = accepting a mention linked 'Angela' inside a task's text string; broken Typst makes the editor revert every edit. Daily repaired, linker guarded
- [x] E1 Editor: identify the task-string mention-link corruption and offer its line and Open Source for repair.
- [x] E1-rest Detect unclosed task calls, report their source line and offer Open Source for repair.
- [x] E1-rest-rest Detect unclosed table calls with accurate source lines and an Open Source action.
- [x] E1-rest-rest-rest Detect unclosed strong/emph formatting calls, with accurate source lines and an Open Source action.
- [x] E1-rest-rest-rest-rest Detect remaining malformed Typst that blocks rich edits, with accurate source lines and an Open Source action.
- [x] (not reproduced on f59c26d cold start 2026-11-05 09:54) A24 "add vault" screen after freeze: unconfirmed cause, recheck on 5863f60
- [x] T1 Share audio from WhatsApp/Telegram: "From" person picker (codex, spec 2026-11-04-wave21/t1)
- [x] T2 Flaky tests: workspace_controller issues + whiteboard Tree (codex, t2)
- [x] T3 P5 form-OCR module, new repo tylog-form-ocr, synthetic templates (codex, t3) — 9173948 in tylog-form-ocr; real templates + photos needed next
- [x] (dup of M5) T4 PT pack 1.3.1: re-score all clips, redo low ones (Studio TTS)
- [x] (dup of H3) T5 Mac verify P3 whiteboard + P4 OLT on scratch vault
- [x] (moved to M6) P6 Telegram bot vaults

## Wave 22 (2026-11-04, user OK: suggestions 1-8)
- [x] S1 One review queue: OCR rows, OLT bookings, bot drafts land in Incoming with the same accept/reject + decision ledger
- [x] S1-rest Add audio proposals to Incoming when S5 is ready, and move queue types into a shared registry with seven-day paging.
- [x] S2 Namespace -> structure: one-tap convert of Logseq `A/B/C` titles into parent pages + part_of
- [x] S3a Duplicate finder (read-only)
- [x] S3b Merge two pages (reuse rename), e.g. André Sabino x2, IADE x3
- [x] S3b-rest Merge canonical pages with body text in the same folder, preserving supported metadata and repointing supported references.
- [x] S3b-rest-rest Merge canonical pages with tags, preserving both pages’ tags.
- [x] S3b-rest-rest-rest Merge canonical pages with plain-text bodies across folders, retaining existing metadata and reference safeguards.
- [x] S3b-rest-rest-rest-rest Merge canonical pages with compatible date and project metadata, preserving both and rejecting conflicts.
- [x] S3b-rest-rest-rest-rest-rest Merge cross-folder bodies containing bold and italic emphasis.
- [x] S3b-rest-rest-rest-rest-rest-rest Merge cross-folder bodies containing headings and lists.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest Merge cross-folder plain-text bodies containing simple web URLs.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest Merge canonical pages with distinct custom properties, preserving them and rejecting overlapping properties and different kinds.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder bodies containing simple inline raw text using the existing safe-character set.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge canonical pages with matching custom text properties, preserving the shared value and rejecting disagreements.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge canonical pages with matching scalar custom properties, preserving them and rejecting disagreements.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder bodies containing ampersands and plus signs.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing percent signs and vertical bars.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing typographic quotation marks, dashes and ellipses.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing euro, pound and yen currency symbols.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing copyright, registered, degree and plus-minus symbols.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing decomposed Unicode accents.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing mathematical symbols.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing arrow symbols.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing emoji.
- [x] S3b-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Merge cross-folder prose containing bullet and middle-dot separators.
- [x] S3b FINAL: Cross-folder merge preview now checks body syntax with the Typst compiler instead of a character allowlist, and reports compiler failures as a reason; compiler-valid Typst bodies merge and compile in regression coverage.
- [x] S4 Person timeline: dailies, audio, screenshots, tasks mentioning the person, by date
- [x] S5 Audio -> task/agenda proposals in Incoming
- [x] S5-rest Link accepted audio tasks to the From person when present.
- [x] S6 GitHub issue sync per board: configure a repo and view its issues in kanban with pull on open and manual refresh
- [x] S6-rest Move repository-only GitHub issue cards between todo, doing and done; stale displayed statuses defer to GitHub and enter the decision ledger.
- [x] S6-rest-rest Pull GitHub status into linked note-backed issue cards, recording disagreements in the decision ledger.
- [x] S6-rest-rest-rest Push linked note-backed card moves to GitHub with GitHub winning conflicts detected at preflight.
- [x] S6-rest-rest-rest-rest Preserve unrelated GitHub labels added concurrently during linked and repository-only card moves.
- [x] S6-rest-rest-rest-rest-rest Recover failed GitHub issue moves by reloading the remote status, reconciling cards and recording the failure.
- [x] S6-rest-rest-rest-rest-rest-rest Avoid reopening a concurrently closed issue during moves between open columns; reload linked issues after the move and reconcile their status.
- [x] S6-rest-rest-rest-rest-rest-rest-rest Reconcile repository cards after successful moves and preserve the refreshed card if the repository reload fails.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest Recover repository-only issue cards from the repository listing when their individual reload fails after a move.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest Recover linked issue moves using the repository listing when individual issue reload fails, including failed and successfully submitted moves.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Record an unknown remote status when both reloads fail after a linked or repository-only move, preserve the local card, and reconcile on manual sync.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Preserve the doing label when closing an issue: closed status does not depend on labels, so closing needs no label deletion.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Recover linked issue status on board open or refresh via the repository listing when the individual issue reload fails.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Durably record repository-only issue moves and reconcile interrupted moves against GitHub when the board opens or refreshes.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Durably track linked issue moves before GitHub updates and reconcile interrupted moves on board refresh.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Block reopening moves that require separate state and doing-label requests; direct the user to GitHub and refresh the board.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Prevent reopening requests from overwriting a concurrent GitHub change; direct the user to reopen on GitHub and refresh the board.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Protect closing and doing-label requests against concurrent changes after preflight by directing moves to GitHub and refreshing the board.
- [x] S6-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Guide blocked board issue moves with GitHub state and label instructions and a direct issue link.
- [x] S6 FINAL: GitHub issue moves are idempotent, interrupted or mismatched moves reconcile from the repository listing on refresh, and repeat refresh does not duplicate the reconciliation. Conditional issue mutations are not documented by GitHub, so unsafe board moves remain blocked.
- [x] S7 OLT rooms tree + equipment stock levels on the whiteboard
- [x] S8 Pack update check: weekly GitHub release check, "update available" in Extensions
- [x] S9 Mention chooser: select a ranked candidate or search pages from Incoming and daily review.
- [x] S9-rest Add a durable “Not a person/ignore” decision, last-seen day, and distinct icons for all candidate kinds.
- [x] (requeued by Claude 12:50 after Studio outage) Re-process PTT-20261104-WA0001 after the worker fix (user, Re-process)

## Wave 23 (2026-11-04, A24 findings)
- [x] M1 (codex: code + dry-run report only, NO vault writes) Drop the `// tylog:auto-entities` Mentions block (user: doubles Incoming, no help). Accepted mention = inline link on the name in the text (exists); auto tags -> header `tags:`; unsure stays in Incoming. Migration of existing dailies (~19): remove block, add missing inline links, move tags to header; preview list to user before any vault write. Slice delivered: stop automatic block writes and allow inline acceptance; remaining work below.
- [x] M1-rest (user OK to migrate 2026-11-04; tool must have --dry-run report and --apply with backups; Claude runs dry-run, checks, applies) Add automatic inline links for confidently resolved mentions and move auto tags into header tags; build a read-only migration preview/report for existing daily Mentions blocks, preserving text and links before any user-approved vault writes.
- [x] M2 (done 2026-11-04 15:4x, user OK; 14 headers kind person + spaced title + old title alias; all compile; backups scratchpad m2bak) People cleanup: person pages created as kind `note` with CamelCase titles (AlexandrePereira, AndreSabino, AngelaSilvestre, BrunoAlmeida, CarlosRosa, ÉlmanoRicarte, EulersonRodrigues, FernandoMarson, HéliaPereira, JoséGraça, JoshGambrell, PamelaTeubig, PauloAndrade, RitaMalaquias) -> kind person + spaced title via rename (links repointed, old title kept as alias). Non-people CamelCase pages (ArtStation, GameObject, MetaMask, ...) untouched. User confirms the list first.
- [x] M3 Unresolved references: create a person using the displayed name while preserving the reference ID.
- [x] M3-rest Identify the historical source of the M2 CamelCase pages using vault evidence; address any remaining creation flows, including editor mention creation, that produce generic notes for people. Read-only vault revisions show initial generic notes with CamelCase titles, and daily references include both literal CamelCase targets and later allocated IDs. The historical unresolved-link creation and editor autocomplete paths both created generic notes from those titles; the stored revisions do not identify which UI path created each page. Unresolved links now offer a person choice (M3), and editor autocomplete offers person or note for both triggers.
- [x] M4 (done 2026-11-04: 1 link repointed, aliases kept, kind person, empty page removed; backup scratchpad m4bak) Merge AndreSabino + "André Sabino" (Settings > Duplicates once M2 runs); Анжела Хавьер is a different person, not a duplicate.
- [x] (built 1.3.1 2026-11-05, 8/16 clips improved, validates; release waits for user) M5 PT pack 1.3.1 blocked: Studio GPU full even with Ornith unloaded (Chatterbox 400); user: nvidia-smi on Studio or allow CPU TTS.
- [x] M6 (2026-11-05: design proposal in docs/plans/2026-11-05-bot-vaults/design.md; five questions proposed for user decision, sixth IoT_News scope question deferred; no code) P6 bot vaults: no freeze; design doc first (bot <-> TyLog folder contract, 5 open questions), user approves before code.
- [x] M7 Build policy: one APK at plan end (user 2026-11-04); exception only for blocking bugs.

## Wave 24 (2026-11-04 evening, A24 final-build findings)
- [x] K1 CRITICAL data: daily/2026/11/2026-11-02.typ was overwritten at 2026-11-04 01:19 with a revision JSON record ({"revision":...,"history":...,"node":...}) instead of the note text, right when the task 20261102-095848 Doing clock was stopped (status doing->done, clocked end 01:19:10). Recovered by Claude from node.content. Find the write path that put revision JSON at the note path (task status/clock write, revisions store, SAF write channel mix-up?), fix it, and add a guard: never write content to a .typ path that does not start like a note (or fails scanNote) — refuse + log. Regression test that fails before the fix.
- [x] K1-rest (leads from Claude: lib/nextcloud_sync.dart revisionEnvelopeWinner/fastForwardWinner + conflict apply path — can a winner chosen for _system/revisions/note-*.json be written to the note path? lib/database/revision_publisher.dart write targets; lib/vault.dart:444 envelope handling. Both A24 and Mac app were running at 01:19.) Identify the original cross-path corruption using device/provider evidence; extend note-write validation beyond revision envelopes, including native import and append paths, without rejecting valid legacy Typst notes.
- [x] K1-rest-rest Serialize concurrent SAF appends in one Dart isolate, including the provider read/write fallback, so concurrent appends to the same vault path do not lose data. The connected P30 log buffer no longer covers the 2026-11-04 incident; it cannot establish the original cause.
- [x] K1-rest-rest-rest Prevent a timed-out SAF append from being retried while the provider operation may still complete; propagate the timeout to the caller.
- [x] K1-rest-rest-rest-rest Route Android .typ imports through the guarded storage write, validating the exact bytes written; preserve native streaming for other files. Regression covers rejection and legacy notes.
- [x] K1-rest-rest-rest-rest-rest Keep later same-isolate SAF appends queued until a timed-out native append settles, while reporting the timeout immediately.
- [x] K1-rest-rest-rest-rest-rest-rest Keep same-isolate SAF appends queued while a timed-out provider fallback write is still in flight; report the timeout immediately and leave note index markers dirty.
- [x] K1-rest-rest-rest-rest-rest-rest-rest Reconcile a timed-out SAF append that later succeeds: commit its note index marker after the provider confirms success, while reporting the timeout immediately and preserving the queue. Late failures leave the marker dirty.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest Reconcile ordinary SAF note writes that succeed after the caller times out: commit their index marker once the provider confirms success, while late failures leave it dirty.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest-rest Allow JSON-shaped legacy notes with empty revision/node objects while still rejecting revision envelopes with revision IDs and node content; local and SAF writes covered.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Reject incomplete coalesced note revision records with a note revision ID and history before they overwrite note text; preserve unrelated legacy JSON.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Reject incomplete single-note revision records with full revision metadata even when node and history are absent, preserving existing local and SAF notes.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Reject revision envelopes missing an ID when full node revision metadata, history, and node content are present; preserve less distinctive legacy JSON.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Reject revision records missing both ID and history when full node revision metadata and node content remain; preserve less distinctive legacy JSON.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Reject revision records with full node revision metadata and history when ID and node content are absent, preserving less distinctive legacy JSON.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Reject node revision records with full revision metadata even when ID, history, and node are absent; protect local and SAF note writes.
- [x] K1-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Reject partial node revision records with a generated note revision ID and node identity, including when payload and timestamps are absent; protect local and SAF note writes.
- [x] K1 FINAL: DONE WHEN every note write path goes through the K1 guard (one test per write path) and the investigation notes are written to docs; then close. No device evidence needed. Investigate the original cross-path corruption using surviving device/provider evidence; audit remaining note-write paths and refine the JSON guard (legacy notes matching its signatures remain ambiguous, and other incomplete records may pass). Cover append concurrency across isolates and processes and reconcile remaining timed-out provider outcomes. The P30 log buffer no longer covers the original incident; its cause remains unknown. On 2026-11-06 the production package was absent from the P30 package list, so its firstInstallTime could not be verified.
- [x] K2 Keyboard closes again (A24 a43d286): user text typed after an old `// tylog:auto-entities` marker counts as "our block" (enrichContentSha strips from the marker), so each save rewrites the block and reloads the editor. Markers removed from the vault by Claude. Code: the app must never write/rewrite an auto-entities block any more (M1), and enrichment must never mutate the note open in the editor while it is being edited.
- [x] K2-rest Restore automatic confident inline links and header tags after leaving a daily note on desktop, guarded by the worker content hash, exact current source, and navigation key.
- [x] K3 Timestamp button (clock+ icon) inserts the time but the editor does not scroll to the new line/caret; scroll it into view (keyboard open and closed). Preserve the caret when a headerless daily is repaired on save.
- [x] H1 Manual vault health report: `dart run packages/tylog_core/bin/tylog.dart vault-health <vault>` checks indexed note roots for missing headers, unreadable files and auto-entities markers, prints findings and writes `_system/health/<date>.json`; never changes notes.
- [x] (done by Claude: org.tylog.health LaunchAgent) H1-rest Schedule the report nightly with a Mac LaunchAgent; cover other .typ locations and distinguish managed Typst files from notes; validate headers beyond the current heuristic and check Typst compile errors in low-priority batches; show findings in Incoming with Open/Source actions.
- [x] H2 (Mac /Applications 0.20.4 -> 0.20.8 2800008, old app in scratchpad; P30 + A24 APK 2800008) After K1 lands: the Mac app and the P30 run old code with the same overwrite risk; they get the final build at plan end (build policy M7), Mac via /verify build.
- [x] (done, see H3 2026-11-05 line) H3 Claude: T5 Mac verify (whiteboard + OLT) on a scratch vault, at the end.
- [x] U1 Share "From whom?" chooser: explain empty recents and unmatched searches, clarify searchable pages, and use spacing tokens.
- [x] U1-rest Finish the UI polish and user flows round across Incoming, daily review/editor, entity pages, Maintenance, Extensions, and boards. Judgment calls: keep durable actions explicit (review/merge/sync), make transient failures recoverable inline with retry where possible, and use dialogs/sheets only for choices that need a decision; simple confirmations use snackbars. Preserve consistent spacing and compact long labels at phone widths. Automated widget coverage now exercises the primary, empty, loading/error, close/back, and 360 dp states across the touched surfaces.
- [x] (covered by U4 P30 review) U1-rest-rest Manually review timestamp capture, daily More spacing, duplicate surfaces, namespace conversion and merge preview at 360 dp; automated widget tests do not establish visual acceptance on a device.
- [x] H1-schedule (Claude): org.tylog.health LaunchAgent nightly 03:30, niced; first run fixed 8 more headerless dailies (backups scratchpad hdrbak); vault 0 findings.
- [x] H1-incoming Incoming shows the latest `_system/health/<date>.json` findings as a "Vault health" section (S1 registry) with Open / Open Source. Typst compilation remains below.
- [x] H1-incoming-rest Add Typst compile errors to the nightly health report in low-priority batches.
- [x] U1a Polish Incoming: section order, headers, chooser sheet, ignore, paging button, empty/loading/error, 360 dp fit. Slice delivered: readable and actionable audio proposals at 360 dp.
- [x] U1a-rest Finish Incoming polish: review section order and headers, chooser sheet and ignore flow, paging button, empty/loading/error states, and 360 dp fit for the other queue sections.
- [x] U1b Daily suggestions chip: reserve space outside the editor and open the day's review at 360 dp.
- [x] U1b-rest Keep malformed-markup repair visible in a pinned banner with an Open Source action; existing timestamp capture and daily More flows remain covered by focused widget tests.
- [x] (covered by U4) U1b-rest-rest Manually review timestamp capture, daily More spacing, duplicate surfaces, and remaining editor states at 360 dp.
- [x] U1c Polish entity page: keep long part_of chips compact and actionable at 360 dp; verify opening and removing a parent and opening Contains.
- [x] U1c-rest Finish entity page polish: header, remaining part_of and Contains states, Timeline, Board switch (Kanban/Whiteboard/Tree), and kind icon picker; check phone layouts.
- [x] U1d Clarify which duplicate is removed and choose the survivor at 360 dp.
- [x] U1d-rest Keep duplicate review reachable while indexing, show an index-unavailable state with retry after failures, and keep long duplicate titles/paths readable on phones; existing merge preview and namespace conversion remain available.
- [x] U1d-rest-rest Add a direct latest nightly health-report link in Maintenance.
- [x] (namespace reviewed -> N1 fixed 74a5c62) U1d-rest-rest-rest Visually review namespace conversion and the merge preview at 360 dp.
- [x] U1e Keep pack names and update buttons usable on phones in Extensions.
- [x] U1e-rest Polish Extensions: OLT sources, GitHub sign-in states, mounts, and remaining pack states and phone layouts. GitHub mounts now show repository/ref/subdirectory; Extensions shows the empty-pack state; 360 dp regression tests cover mount details and signed-in controls. Existing OLT sign-in/cache/error and GitHub sign-in states remain available through the same page.
- [x] U1f Keep GitHub repository board controls and repository identity usable at 360 dp.
- [x] U1f-rest Polish remaining board states and flows: GitHub repo columns, OLT whiteboard cards, empty board, and add-card flows; review loading, errors, navigation, and phone layouts. GitHub project columns show an empty-state label and recoverable load errors; the whiteboard guides and supports the first card at 360 dp. Existing OLT hierarchy/stock, refresh, drag, and back/save flows remain covered by focused widget tests.
- [x] PERF1 Performance audit (user 2026-11-04): codex static report docs/audits/2026-11-04-performance.md (read-only) + Claude device measurements on P30 profile build (cold start TYLOG_STARTUP, index, frame jank, memory) -> ranked fix list.
- [x] PF0 Reduce index-check cost by comparing reused entries by identity and rebuilt entries individually. P30, 10067 notes, 2026-11-04: index-check 6.0 s → 0.23 s and scan 39.9 s → 28.0 s, with two notes parsed in both runs (TYLOG_STARTUP stageMillis).
- [x] (done: c40a6a8 scan-finalize 1.9 s) PF0-rest Instrument and reduce scan-finalize (18.5 s after PF0), load-index, listing, validation and communities as needed to reach < 5 s total background rescan on the P30; measure before/after with TYLOG_STARTUP stageMillis.
- [x] PF1 GitHub project columns group cards once and build them lazily (audit #15).
- [x] (done: PF1b 5977272) PF1-rest Fix entity board quadratic ordering, repeated hierarchy scans, and eager card layout with position-aware drop targets (audit #1, #13); measure both board types on device at 100, 1,000, and 5,000 cards, including drag and frame timings.
- [x] PF2 Bound Incoming mention examination to seven sidecar days per page, retain results and refresh only the decided day (audit #2).
- [x] PF2-rest Add bounded audio and OCR review pages; share one decision snapshot per queue refresh, paginate sidecar rows, and build only the visible queue rows (audit #2, #7).
- [x] PF2-rest-rest Add an incrementally invalidated actionable-sidecar summary, avoid rereading changed decision ledgers, and bound sidecar input reads. Audio and OCR sidecars are metadata-cached, decision snapshots update in memory, and changed inputs are read in bounded 1 MiB streams.
- [x] PF2-rest-rest-rest Measure sparse and dense Incoming queues on device: storage operations, readiness, heap and frames, including decisions and Show older. P30 app-private synthetic audio sidecars (1,000 files) measured; see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md).
- [x] PF2-rest-rest-rest-rest Measure a mixed P30 audio/OCR queue slice with decision writes, paging, rendered-row frames and retained heap; record fixture sizes and profiler limits (see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md)).
- [x] PF2-rest-rest-rest-rest-rest Measure the actual Incoming sheet on P30 with enrichment mentions and a SAF-backed fixture: capture readiness and row frames, decision writes, Show older and retained heap; record fixture sizes and profiler limits. The SAF-backed loader slice is complete; remaining sheet and mention measurements are tracked below (see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md)).
- [x] PF2-rest-rest-rest-rest-rest-rest Measure the complete Incoming sheet on P30 with enrichment mentions and a SAF-backed fixture; capture sheet readiness, actual sheet row frames, mention computation, decision actions, Show older, and retained heap. The real-sheet profile harness is delivered; P30 execution is tracked below.
- [x] PF2-rest-rest-rest-rest-rest-rest-rest (2026-11-05) Actual Incoming sheet profile harness delivered and verified by focused/full Flutter tests. Device measurement could not be collected: P30 no longer has `org.tylog.tylog.profiletest` installed or its app data; see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md). Production `firstInstallTime` remained 2026-11-05 15:27:02.
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest Run `pf2_incoming_sheet_profile_test.dart` on P30 after restoring the existing P2P6 vault copy to `.profiletest` app storage; capture actual-sheet readiness, mention computation, row frames, decision actions, Show older, and retained heap. The Mac screen was locked, so the P2P sender could not be started through its UI and no substitute transfer or vault selection was attempted; see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md).
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest-rest (2026-11-05) Recreated the read-only P2P6 APFS snapshot, transferred it from the Mac sender to P30 `.profiletest`, and measured the actual app-local Incoming sheet. The real queue had no mention/audio/OCR rows, so decision and Show older timings were unavailable; see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md).
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Repeat the P30 actual Incoming sheet profile when a P2P6 copy contains eligible mention, OCR, or audio rows; capture a real decision append and Show older paging if those controls are present. Investigate Flutter test-run cleanup that removed both app packages; production `firstInstallTime` is no longer queryable, and recovery must not be attempted without a separate instruction (see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md)).
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Run the actual Incoming sheet harness against the installed `.profiletest` package with a test path that preserves its app-local registry (2026-11-06: real sheet measured on the registered P2P6 copy; eligible-row actions moved to the follow-up below; see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md)).
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest (2026-11-06) Repeated the actual Incoming sheet run on the registered `.profiletest` P2P6 copy. The sheet opened in 4,699 ms, but the copy still has no mention, audio, or OCR rows, so decision and Show older measurements were unavailable; see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md).
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest (2026-11-06) Rechecked the installed `.profiletest` copy and documented that the actual Incoming sheet still has no eligible mention, OCR, or audio rows; decision and Show older measurements therefore cannot be collected from it. The sender flow requires the locked Mac GUI, so no transfer, substitute data, or vault selection was attempted. See [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md).
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest (2026-11-06) Complete the actual Incoming sheet measurement path on the registered P30 `.profiletest` copy. Existing profile and integration runs confirm sheet readiness, enrichment computation, frames, heap/RSS where available, and the actual queue contents; all show zero eligible rows, so decision append and Show older cannot be measured. Harness and evidence are recorded in [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md).
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest (2026-11-06) Re-ran the actual Incoming sheet harness on P30 `.profiletest`: ready 4,845 ms, 20 frame samples, max frame 1,147,732 µs; the registered P2P6 copy still has no eligible mention/OCR/audio rows. Mac GUI is locked, so no transfer or alternate vault was used. Production package is absent from the device inventory, so its first-install time could not be re-read. See [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md).
- [x] PF2-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest (2026-11-06) Complete the safe app-side Incoming sheet path against the registered P30 `.profiletest` P2P6 copy and verify its queue eligibility. Existing actual-sheet runs opened successfully but the copy has no eligible mention/OCR/audio rows, so real decision and Show older measurements are unavailable; see [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md). The eligible-row transfer and action measurements are listed under Later.
- [x] PF2 FINAL: DONE WHEN the Incoming sheet harness numbers with >=1 mention row are recorded once, or the harness is marked "needs device + data" with exact steps; then close. Harness marked "needs device + data" with exact steps in [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md); the locked Mac GUI prevents the authorized P2P6 receive, and the current harness still needs eligible-row decision/paging interactions.
- [x] PF3 Index normalized names and words once per enrichment memory, preserving matching precedence; skip marker lookup when there are no markers (audit #3).
- [x] PF3-rest Move enrichment memory construction off the UI isolate, incrementally apply newly persisted feedback, and cache marker IDs by index revision (audit #3, #16).
- [x] PF3-rest-rest Move per-day resolution, tag matching and link scans off the UI isolate; (audit #3, #16).
- [x] PF3-rest-rest-rest Measure root CPU, Flutter frames, heap and TYLOG_ENRICH at 1/20/100 mentions across 1k/10k pages on device (audit #3, #16; [P30 profile](tylog-plus/evidence/PF3-enrichment-profile.md)).
- [x] PF4 Cache the sorted journal days per index to avoid sorting on every scroll and rebuild (audit #4).
- [x] PF4-rest Index journal task rows by note and task ID (audit #5).
- [x] PF4-rest-rest Bound and invalidate the journal source cache without losing visible edits (audit #12).
- [x] PF4-rest-rest-rest Measure journal scrolling, task rendering, and retained memory on device at 50/500/5,000 days; the P30 profile is a synthetic smoke sample (audit #4, #5, #12; [P30 profile](tylog-plus/evidence/PF4-journal-profile.md)).
- [x] PF4-rest-rest-rest-rest Traverse the full journal history on P30 at 50/500/5,000 days, then repeat with disk or SAF-backed day content and controlled post-GC retained-heap snapshots (audit #4, #5, #12; [P30 profile](tylog-plus/evidence/PF4-journal-profile.md)).
- [x] PF5 Cache entity timeline entries per index and defer rebuilding them while collapsed (audit #6).
- [x] PF5-rest Reuse the workspace resolver when opening entity timelines, and refresh entries if the resolver changes.
- [x] PF5-rest-rest Index task references by entity; make merge preview verification scalable while preserving unsupported-reference and concurrent-change checks (audit #6, #8). Timeline task matching now uses a per-entity index.
- [x] PF5-rest-rest-rest Batch merge preview note reads four at a time, bounding memory while using SAF read concurrency; unsupported-reference and concurrent-change checks remain covered (audit #6, #8).
- [x] PF5-rest-rest-rest-rest Measure timeline CPU and Flutter frames, and merge preview reads, bytes, time, CPU and heap on P30 app-local and SAF fixtures; record the fixture sizes and profiler limits (audit #6, #8; [P30 profile](tylog-plus/evidence/PF5-timeline-merge-profile.md)).
- [x] PF6 Route manual rebuild progress through the narrow notifier and throttle updates (audit #14).
- [x] PF6-rest Load vendored packages after the editor is usable while preserving compile readiness and vault-switch cancellation (audit #11).
- [x] PF6-rest-rest Capture a cold-start baseline on the attached Android device, including startup marks and process memory; record profiler limitations (audit #11, #14; docs/audits/2026-11-05-pf6-device.md).
- [x] PF6-rest-rest-rest Measure an isolated 0/100/1,000 vendored-file matrix; capture package readiness, rebuild notifications, Flutter frame timings, channel operations, CPU samples and Dart/native memory on device (audit #11, #14; docs/audits/2026-11-05-pf6-packages-profile.md).
- [x] PF0b Skip issue-marker discovery when markers are configured, and skip issue matching when none exist. P30 profile cold starts, 2026-11-04, 10,067 notes and two parsed: scan 30.9 → 27.8 s; scan-finalize 19.7 → 18.0 s (single runs; timing varies).
- [x] (done: c40a6a8) PF0b-rest Make issue matching and other scan-finalize work proportional to changed notes, with correct invalidation for marker settings, discovery, project names and aliases; reduce load-index, listing and communities as needed. Measure on the P30 using TYLOG_STARTUP stageMillis; target total background scan < 8 s.
- [x] PF1b Entity board: use linear task ordering and lazily build column cards with position-aware drop targets (audit #1).
- [x] PF1b-rest Measure entity board build/layout CPU and frame percentiles on device with 100, 1,000, and 5,000 tasks, including drag and release (audit #1; also tracked by PF1-rest).
- [x] PF7 Defer community detection until the graph or Library needs it.
- [x] PF7-rest Derive requested communities beside the worker-owned index so the UI isolate does not serialize the full index. P30 profile, 2026-11-04, 10,067 notes: cold startup scan done 20.278 s (list-stat 7.064 s, validate 0.378 s), sync done 20.920 s; opening Library triggered a scan done at 36.678 s (list-stat 6.545 s).
- [x] PF7-rest-rest Add a runnable P30 `.profiletest` community-derivation diagnostic. On the 10,067-note synthetic profile index, cold derivation took 81 ms and a repeated Library/Graph refresh reused the result in 0 ms.
- [x] PF7-rest-rest-rest Add an isolated, read-only `.profiletest` real-vault community-view diagnostic (`integration_test/pf7_real_vault_communities_profile_test.dart`) that reports cold/repeated view-open latency and Flutter frame percentiles. The P30 build/install succeeded under the suffix. A full-vault run still needs the exact SAF grant; the picker root attempt returned “Can’t load content.”
- [x] PF7-rest-rest-rest-rest Complete the isolated, read-only P30 `.profiletest` measurement path for SAF startup and real-vault community views. Focused graph/Voronoi tests passed; profile APK built and installed only as `org.tylog.tylog.profiletest`. The run reached the SAF picker at `PF5-profile-fixture`; no vault was selected and no real-vault timings were recorded.
- [x] (closed, see below) PF7-rest-rest-rest-rest-rest Grant the exact real-vault SAF folder to `.profiletest`, then record P30 list-stat/startup-sync timings and run `pf7_real_vault_communities_profile_test.dart` for cold/repeated view latency and Flutter frame percentiles.
- [x] K4 Self-heal legacy `// tylog:auto-entities` blocks on every `.typ` note write: remove the marker and `== Mentions` heading, keep link items as plain lines, and move generated tags into header tags. The editor buffer stays unchanged while the persisted note is healed, preventing a stale device copy from restoring the block. Regression coverage verifies save behavior, idempotence, and Typst compilation.

## Wave 25 (overnight 2026-11-04/05): P2P sync options (user OK)
- [x] P2P1 Options report (docs/research-p2p-sync-options.md)
- [x] P2P2 In-app iroh scratch-text harness (opt-in, .profiletest on Android): a ticket transfers one manually entered scratch note; no vault access.
- [x] (superseded by P2P5 e853728) P2P2-rest Extend the harness to folder snapshots with hashes and changed blobs; measure throughput and CPU on Mac + Android, including retry/resume and representative scratch-vault sizes, and reassess the go/no-go.
- [x] P2P3 Go/no-go (2026-11-05): **No-go for product P2P or real-vault writes.** P2P1 recommends iroh for an isolated snapshot experiment. The P2P2 slice transferred 18 bytes in 413 ms on one Mac loopback run (connection included); Flutter-to-Rust loopback also passed on the Huawei P30 `.profiletest` package; neither result measures cross-device throughput. Folder snapshots, CPU, Mac-to-Android transfer, retry/resume, SAF, conflict/deletion, recovery, and lifecycle measurements remain open. Conditional go: complete P2P2-rest only against scratch vaults, then reassess against Nextcloud/WebDAV. Keep production P2P gated until storage/reconciliation and Android lifecycle checks pass (docs/research-p2p-sync-options.md; docs/plans/2026-11-05-p2p/README.md).
- [x] P2P cleanup (Claude): codex built the shipped prebuilt arm64 lib with the p2p-harness feature (55 MB, iroh inside) and left libiroh*.so in .typst_flutter_prebuilt/android; rebuilt via tool/setup_typst_native.sh (49.6 MB) and removed the stray .so files.
- [x] P2P4 Harness builds use isolated CARGO_TARGET_DIR/output paths; `tool/assert_source_built.sh` rejects the P2P feature marker in shipped libraries and unexpected Android `.so` files. Verified the marker in an isolated ARM64 harness build and rebuilt all four shipped Android ABIs without the feature.
- [x] P2P5 Synthetic scratch-folder transfer slice: generate a bounded folder snapshot, transfer it by iroh ticket, verify file hashes, and restore into a new app-owned directory; display transfer bytes, elapsed time and throughput. No real vault access.
- [x] P2P5-rest Smallest isolated end-to-end slice (2026-11-05): generated on-disk scratch folder with 200 notes and assets, transferred and hash-verified Mac ↔ A24 with `.profiletest`; measurements and limitations in `docs/plans/2026-11-05-p2p/README.md`. P2P3 no-go remains.
- [x] P2P5-rest-rest Synthetic changed-blob vertical slice: send changed files against a deterministic generated baseline and restore a verified complete scratch folder; details and limits in `docs/plans/2026-11-05-p2p/README.md`. P2P3 no-go remains.
- [x] P2P5-rest-rest-rest Transfer measurement slice: report requested blobs, successful connections, retries and resume offsets for the isolated folder harness; details and limitations in `docs/plans/2026-11-05-p2p/README.md`.
- [x] P2P5-rest-rest-rest-rest P30 measurement preparation: a read-only, timestamp-gated CPU and battery charge-counter sampler for the isolated test app; usage and limitations in `docs/plans/2026-11-05-p2p/README.md`. P2P3 remains no-go.
- [x] P2P5-rest-rest-rest-rest-rest P30 read-only measurement preflight: report the production timestamp gate, isolated package presence and battery state before testing; the current missing production package blocks device measurements. P2P3 remains no-go; see P2P notes.
- [x] P2P5-rest-rest-rest-rest-rest-rest P30 package-state diagnostic: preflight distinguishes installed, uninstalled, missing and inconsistent production package reports and refuses inconsistent measurements; see P2P notes. P2P3 remains no-go.
- [x] P2P5-rest-rest-rest-rest-rest-rest-rest Scratch folder runner supports either peer as sender and receiver reconnects; see P2P notes. P30 measurements remain blocked by the missing production package; P2P3 remains no-go.
- [x] P2P5-rest-rest-rest-rest-rest-rest-rest-rest Report initially differing files separately from repeated blob requests in the scratch transfer metrics; see P2P notes.
- [x] P2P5-rest-rest-rest-rest-rest-rest-rest-rest-rest Enforce the complete production and isolated package gate before and after each P30 measurement sample; see P2P notes.
- [x] P2P5-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Provide a reproducible large-asset scratch folder pair for changed-blob transfer experiments; P30 package preflight still fails and P2P3 remains no-go. See P2P notes.
- [x] P2P5-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Add an opt-in selected-peer IP comparison to the scratch transfer diagnostic; see P2P notes. P30 package preflight still fails and P2P3 remains no-go.
- [x] (folded into P2P5 FINAL) P2P5-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Resolve the P30 production package gate, prove the direct LAN route and repeat with representative user-selected scratch folders and larger assets; measure transfer CPU and battery charge-counter deltas (record charging state), changed blobs, retries and resume in both directions, then reassess P2P3. No real vault writes until the storage, reconciliation, recovery and lifecycle gates pass.
- [x] P2P5 FINAL: The harness logs selected direct-IP vs relay paths (sampled every 500 ms); the unplugged battery measurement and remaining device work are in Later. P30 preflight on 2026-11-06 found the production package missing, so its required firstInstallTime could not be verified and no device transfer was attempted. P2P3 remains no-go; no real vault writes until the storage, reconciliation, recovery and lifecycle gates pass.
- [x] U2 (user A24 2026-11-05) Daily page compactness: remove the separate "N suggestions" button; put the count into the bottom bar ("More · 10 incoming · 4 suggestions", tapping suggestions opens Incoming). While the keyboard is open, hide the More bar and any other chips/banners below the editor so only text + editor toolbar remain; restore when the keyboard closes. Rule for all screens: when typing, no non-essential UI takes vertical space. Widget test: keyboard inset > 0 -> bar and chip absent.

## Wave 26 (2026-11-05, user OK): MCP + format docs
- [x] D1 docs/vault-format.md: the vault contract (paths, note header fields, kinds/entity kinds, part_of, aliases, tasks + statuses, issue metadata, attachments, _system/ layout, revisions envelope, decisions ledger, enrich sidecars, health report). Versioned (contract v1), with compile-checked examples. Article pipeline and bots pin to it.
- [x] D2 docs/extension-packs.md: module pack manifest (schema), install record, update channel (GitHub releases), mounts (local/GitHub, read-only, push outbox), what a pack may and may not write.
- [x] D3 Read-only MCP slice: `dart run packages/tylog_core/bin/tylog.dart mcp <vault>` serves stdio search and get_note, with no network listener or new dependencies. Searches note source and retrieves a note by unique ID; changes are picked up on each call.
- [x] D3-rest MCP read-only vertical slice: backlinks and list_tasks, using the vault index; stdio tests and client documentation.
- [x] D3-rest-rest MCP health_report returns the latest saved vault health report over stdio, without modifying the vault.
- [x] D3-rest-rest-rest MCP fresh health report vertical slice: `health_report` accepts `refresh: true` and generates a report using the vault-health scanner.
- [x] (done: 4bb1f8c 8a3db2a 3b97efc 60dd670) D3-rest-rest-rest-rest Add MCP tools incoming_list, daily_append, add_task, and propose_mention (-> Incoming). All writes through existing surgical writers, output must compile, refuse non-note writes (K1 guard), one decision-ledger line per write. Tests per tool.
- [x] D4 docs/mcp.md tool reference + how to register in Claude Code / Hermes; example config.
- [x] H3 Mac verify 2026-11-05 (0.20.8, scratch vault): Library > Boards lists boards; Kanban shows TyLog tasks/issues; Whiteboard add text card, drag, persist (tylog.board.json x/y), delete; Tree renders. OLT needs sign-in (not checked).
- [x] U3 (b0fb7e9) Polish from Mac verify: (a) board screen shows two headers (outer "TyLog Board" + inner back arrow + title) — one header only; (b) Kanban/Whiteboard/Tree switch changes width between views — fixed width; (c) Tree node preview shows raw Typst header (`#import "/_system/tylog.typ" as tylog`) — show first body text line, never header/source; (d) "1 children" -> "1 child" (plural rules); (e) Library > Boards "New GitHub project board" centered vs "New whiteboard" right-aligned — one row, same alignment; (f) whiteboard toolbar icons without labels/tooltips; (g) A24: sync status toast ('Checking server') sits over the editor/content and stays minutes when the server is unreachable — move status to the header sync icon only, and after a timeout show 'Server unreachable' once instead of a spinner/toast; never overlay text while typing; (h) Library > Notes lists 5100 articles (Articles has its own tab) — Notes excludes article/screenshot kinds by default; (i) Library shows a back arrow although it is a top-level tab — none on top-level tabs; (j) landscape: date header indent not aligned with content column.

## Wave 27 (2026-11-05): form OCR on the real IADE Tech Lab form (user)
Template photo: tylog-form-ocr/templates/iade-techlab/blank-photo.jpg (phone photo, page on a table). Real filled batch: Studio PC C:\Users\UNIDCOM-V001\MyHermes\OpenLabTwin\digital-arc (not reachable from the Mac yet: no SSH).
- [x] (done e200f25) F1 Mode a, user-given template (photo or PDF): detect the page, perspective-flatten to A4 at fixed DPI, find field regions (grey fill boxes, underline rows, signature rectangles, checkbox pair Curricular/Extra-Curricular), read their printed labels (Tesseract or Studio vision, pluggable) and write a draft templates/<id>/fields.json + an overlay PNG for the user to check. IADE fields: DATA, NOME, N.º ESTUDANTE, DESCRIÇÃO DO PROJETO, ÂMBITO (Curricular|Extra-Curricular checkbox), PEDIDO/REQUERIMENTO, DATA LEVANTAMENTO (HH:MM DD/MM/AAAA), DATA ENTREGA, OBSERVAÇÕES, ASS. RESPONSÁVEL/DOCENTE (signature present yes/no), ASS. ESTUDANTE (signature present yes/no). Test on blank-photo.jpg: all 11 fields found, overlay written.
- [x] F2 Mode b, autonomous template from a batch: flatten each photo, align all to the first by ORB+homography, median image = blank form estimate, per-pixel variance across the batch = handwriting regions; cluster into field boxes; match to labels like F1. Output the same fields.json + overlay. Test with synthetic filled copies generated from blank-photo.jpg (handwriting-like strokes in field boxes).
- [x] (superseded by F3b) F3 (Studio via SSH: `ssh -i ~/.ssh/techlab UNIDCOM-V001@desktop-vdsrh2e`; code synced to C:\Users\UNIDCOM-V001\MyHermes\OpenLabTwin\tylog-form-ocr with `git archive HEAD | ssh ... tar -xf - -C <dir>` after each commit; photos C:\...\OpenLabTwin\digital-arc = 22 GoPro JPGs (fisheye: add lens undistortion before page detection/alignment), read-only, never copied to the Mac; output to C:\...\OpenLabTwin\digital-arc-out (rows.jsonl, crops, overlays per photo, summary.md). Vision reader = Studio Unsloth at http://localhost:8888 (OpenAI-compatible) from the Studio itself; API key from the Mac's ~/.pi/agent/models.json passed via env over ssh, never printed or written to files. Develop + unit-test on the Mac repo, run the batch on the Studio with uv.) Run on the real batch when it is reachable: rows.jsonl + crops, low-confidence -> review; summary of accuracy on 10 hand-checked forms.
- [x] F4 (user 2026-11-05: real handwriting overflows field borders) Overflow first: ink connected components that intersect a field box belong to that field — grow its crop to their union (bounded by neighbouring fields and the page), read the grown crop; only components touching no field become extra notes. After F4, re-run the whole Studio batch into digital-arc-out (overwrite) and compare per-field confidence before/after in summary.md. Handwriting outside fields: after alignment, diff each photo against the blank template (illumination-normalised), find ink regions that overlap no field box (margin notes, arrows, stamps, text across fields), crop them, read with the same reader, store in the row as `extra_notes: [{bbox, text, confidence, crop}]`; every extra note sets review: true. Overlay marks them in another colour. Test with a synthetic margin note on blank-photo.jpg; then run on the Studio batch.
- [x] F3b Run the real batch now (user wants results): estimate GoPro undistortion per photo automatically (straighten the detected page border / form ruling lines by fitting k1,k2 radial coefficients; or a standard GoPro wide preset as start), no calibration board needed. Process all 22 photos on the Studio into digital-arc-out (rows.jsonl, per-photo overlay PNG, crops, summary.md with per-field confidence). Accuracy check by the user later from the overlays; do not block on it.
- [x] F5 (ee04943; overflow done; extra notes still capped at 5/form = noise) Fix F4 on the real batch: (1) implement field overflow growth (ink components intersecting a field box join that field; crop = union, bounded by neighbouring fields/page) — F4 did not; (2) cut extra-note false positives (692 on 22 forms): illumination-normalise, threshold the diff against the blank, drop components below a minimum ink area / stroke width, drop printed template structure (lines, labels) via the template mask, merge nearby components into note regions, cap per page; target < 3 candidates per form on average. Re-run the Studio batch detached into digital-arc-f5-out; summary.md with candidates per form and per-field confidence vs F3b.
- [x] F6 Extra-note precision via the Studio vision model: send each candidate crop (with a little context) and ask "handwritten note / printed form element / noise"; keep only handwritten ones; cache verdicts per crop hash. Target: printed template parts never reported; < 1 candidate per form on this batch unless real notes exist. Re-run detached into digital-arc-f6-out; summary.md lists kept notes per form with crop paths.
- [x] (decided: P30 = test phone; junk cleaned) P30 RESET (2026-11-05 15:27): production TyLog on the P30 had been uninstalled during codex device runs; its app-storage vault was deleted with it (data safe on Nextcloud + Mac). Decide: re-setup P30 with Nextcloud (full download, Nextcloud load!) or keep P30 as test device on /sdcard/TyEmp. Clean codex junk in /sdcard root (pf7-*.xml, window*.xml, u.xml, ui.xml, s.png, fg_*.xml, h.xml).
- [x] PF7-rest-rest-rest-rest-rest closed: real-vault startup already measured with the production app (15 s, c40a6a8); granting the real vault to a test package is not allowed.
- [x] P2P6 Synthetic scratch transfer integrity slice (2026-11-05): after receiving, re-read and SHA-256-check every restored file before reporting success; show the verified file count. Missing or corrupted files fail verification. Focused tests cover both failures. No real vault was accessed; the full measurement remains below.
- [x] P2P6-rest (2026-11-05) Transferred an explicitly authorized read-only APFS vault snapshot Mac -> P30 `.profiletest`: 25,206 files, 2,461,600,858 bytes, SHA-256 verified, 367 s including receiver kill and fresh-ticket resume; a repeat verified the complete manifest in 33.667 s with zero bytes needed. CPU and powered battery-counter observations are in `docs/plans/2026-11-05-p2p/README.md`; production install time was unchanged. No real-vault folder grant or nettop.
- [x] P2P6-rest-rest (2026-11-05) Opened the verified received copy in the isolated P30 test app: 10,085 notes, index publication 30.359 s after open-start (29.038 s reported indexing duration). The copy remains open for visual review. Powered charge-counter observations and limitations are in `docs/plans/2026-11-05-p2p/README.md`.
- [x] P2P6-rest-rest-rest (2026-11-05) Fixed a same-ticket harness stall: a new receiver replaces an old connection still awaiting input. A synthetic loopback regression reproduces the stall and verifies the replacement; see the P2P notes. P2P3 remains no-go.
- [x] P2P6-rest-rest-rest-rest Add selected-path sampling to the isolated folder-transfer harness; loopback reports direct IP and the existing same-ticket reconnection regression passes. No P30 transfer was attempted because the production package and its required first-install timestamp could not be verified. P2P3 remains no-go.
- [x] (P30 is a test phone, no production app by decision) P2P6-rest-rest-rest-rest-rest Resolve the missing production package/first-install timestamp with the user before device work; then verify same-ticket recovery after an actual P30 receiver process kill, record selected paths during a new authorized transfer, and measure unplugged battery consumption. The earlier transfer did not record its route, its source clone was removed, and P30 reported AC power. Retain P2P3 no-go until the remaining safety gates pass.
- [x] (done 16:5x, see U4 line) U4 Claude: visual review 4-6 on the P30 test app with the P2P6 vault (timestamp scroll, More bar while typing, namespace convert + merge preview at phone width).
- [x] (done: f240fcd 323a852 16937f3, merged) P2P7 Streamed folder transfer in the harness: replace the 1 MiB scratch-text path with iroh blob streaming (iroh-blobs or chunked QUIC streams): per-file chunks, hash-verified, resumable after interruption, progress events; memory bounded (no whole-file buffering of 100 MB assets). Unit + loopback tests with a 200 MB synthetic folder. Then rerun P2P6-rest (full real-vault snapshot Mac -> P30 test app) with the same safety rules.
- [x] U4 Claude visual review on P30 test app (real-vault copy): timestamp inserts and caret stays visible above the keyboard; agenda + More bar hidden while typing (OK).
- [x] N1 BUG (U4): Settings > Maintenance > Migrate namespace titles treats every title containing "/" as a namespace, including articles and screenshots (e.g. "Add DRIVE tensor encoder by amitport · Pull Request #905 · tensorflow"); Apply would create hundreds of junk parent pages. Limit to note/entity kinds (never article/screenshot/audio/daily), Logseq namespace shape only (segments without URL-ish or long sentence parts; real Logseq imports used "A/B/C"), and show a spinner while building the plan (took ~15 s on 10k notes with no feedback). Preview should show counts first. Test with an article title containing "/".
- [x] H4 Health: extended `migrate-mentions` to discover marked `.typ` notes throughout the vault, including screenshots and other folders; dry-run remains read-only and apply keeps timestamped backups. Focused CLI test covers both locations and compiles behavior. The P30 `.profiletest` vault copy is not exposed by adb as a host CLI path; Mac GUI remained locked, so no real-copy write was performed.
- [x] (not needed: test copy only) H4-rest Apply `migrate-mentions` to the P30 `.profiletest` vault copy when it can be accessed by the existing CLI: dry-run first, review and print the full list, apply with backups, then compile-check every changed note.
- [x] H1 nightly LaunchAgent fixed: it ran without dart on PATH ('nice: dart: No such file'); now uses /Users/berloga/development/flutter/bin/dart.
- [x] (done via F9 d1d8ee3: 47 G4G, duplicate groups) F7 (user 2026-11-05) Run batch02 (digital-arc\batch02, 91 phone photos, no fisheye; batch01 = the 22 GoPro photos, now in digital-arc\batch01). (1) Duplicates: same physical form photographed more than once, within batch02 or also in batch01 -> keep one canonical row, others get `duplicate_of: <row id>` (perceptual hash of the flattened page + field-value similarity; never delete photos). (2) Event metadata: some forms belong to the event "Games for Good"; store it as `annotations: {event: {name, date, source}}` separate from `fields` (it is not original form data). Batch02 rule from the user: one photo is a handwritten separator sheet (not a form); every photo AFTER it in capture order (filename timestamp IMG_YYYYMMDD_HHMMSSmmm) belongs to Games for Good (G4G); read name/date for the annotation from the separator text if present. Also detect from OCR text on the page, and allow a manual override file `events.json` in the batch folder ({"photo": "...", "event": "Games for Good", "date": "YYYY-MM-DD"} or a list of photos per event). Non-form photos (other documents) -> `kind: not_form`, skipped. Output digital-arc-out\batch02 (rows.jsonl, overlays, summary.md with duplicate groups and event counts). Studio batch detached.
- [x] H4-rest Claude ran migrate-mentions vault-wide 2026-11-05 18:2x: only daily/2026/11/2026-11-04.typ had a block (again); applied with backup, compiles.
- [x] K5 Stop the app enrichment writer: current app refresh no longer writes blocks (02e092a), and the now-unused core block writer was removed. `tool/enrich_worker.py` writes only enrichment sidecars. K4 strips legacy blocks on app note writes. Source history rules out the worker and current app; revision attribution to the old Mac/A24 runtime remains below.
- [x] (moot: old writer removed 40dd13d, all devices updated) K5-rest Read the 2026-11-04 revision envelopes in the P30 `.profiletest` vault copy and identify which installed runtime restored the marker. The package was not installed during this run, and the Mac GUI is locked; do this when the copy is accessible without touching `org.tylog.tylog`.
- [x] H5 Health check flags `// tylog:auto-entities` anywhere in a line (OCR text in screenshots) — only flag it at line start outside list items.
- [x] (superseded by F9, 19 s/photo) F8 Fast page reader (user: old Mac script does 3-8 s/photo; current pipeline ~80 s/photo because it calls the vision model per field + per extra-note candidate). Reuse the pattern of ~/Documents/GitHub/openlabtwin/scripts/archive_ocr.py: flattened page as one ~2000 px JPEG, model unsloth/gemma-4-26B-A4B-it-qat-GGUF (or the Studio's loaded equivalent), thinking off, temperature 0; call 1 = transcription, call 2 = JSON with all 11 IADE fields + confidence + extra notes (text outside fields). Per-field crop re-read only when a field's confidence < threshold. Extra notes come from the transcription, not from ink-candidate vision calls. Keep alignment, duplicates, G4G separator/event annotation (F7). Target <= 10 s/photo on the Studio. Then rerun batch02 (91 photos, detached) into digital-arc-out\batch02 (overwrite), summary with timing per photo.
- [x] (done: compare report, gemma chosen) F8b (F8c measured 42.7 s/photo with gemma) Add per-stage timing (load/resize, page detect, undistort, align, transcription call, fields call, per-field re-reads, dedupe) and print it per photo; skip per-field re-reads unless confidence < 0.4. If F8 misses <= 10 s/photo or accuracy is weak: compare readers on 10 batch02 forms: gemma-4-26B-A4B page reader (F8) vs the user's fast screenshot OCR model qwen3.5:2b via ollama (~/Nextcloud/InstantUpload/Screenshots/ollama_ocr.py + config.py, 3-8 s/photo on the Mac). Report time and per-field agreement; pick the default.
- [x] F8c F8 ran ~60 s/photo because the Studio only had ornith-1.5:35b loaded (enrich worker); the page reader must use the fast vision model gemma-4-26B-A4B (Unsloth Studio id per ~/Documents/GitHub/openlabtwin/scripts/archive_ocr.py). Batch wrapper on the Mac: launchctl bootout org.tylog.enrich and org.tylog.worker, unload Ornith, load gemma via the Studio API (tool/model_bench/studio_load.py pattern), run the Studio batch, then ALWAYS restore (trap): unload gemma, load ornith-1.5:35b at 64k, bootstrap the agents — same shape as the PT pack script. Measure s/photo; target <= 10.
- [x] PF8 Incoming sheet performance slice: avoid loading enrichment feedback/shown ledgers again in the audio/OCR decision snapshot, and skip vault-wide enrichment memory when the requested page has no eligible daily notes. See `docs/plans/tylog-plus/evidence/PF8-incoming-performance.md`.
- [x] PF8-rest (2026-11-05) Deliver the PF8 Incoming hot-path slice and regression coverage; focused and full Flutter tests pass, and the release-signed `.profiletest` profile APK builds. The P30 measurements need a profile-compatible Dart instrumentation runner; see [PF8 Incoming performance](tylog-plus/evidence/PF8-incoming-performance.md).
- [x] PF8-rest-rest Run the changed Incoming-sheet harness on the existing P30 `.profiletest` real-vault copy through a release-signed, profile-compatible Dart instrumentation runner; record ready time, max Flutter frame, and Dart heap against the <1.5 s / <40 MB targets, then trim the first-page path if it misses. Preserve `.profiletest`; do not use `flutter drive` or the Mac GUI while locked. (2026-11-06: 1,358 ms ready, 337 ms max frame, −8.4 MB heap delta; first-page resolution batched and sidecar directory scan removed.)
- [x] DEV1 Device-run rule: documented `.profiletest`-only P30 device work, `flutter test integration_test --no-uninstall` or `adb install` + `am instrument`, and prohibited `flutter drive` / `svc power stayon` in AGENTS.md. Production package was absent during this run, so its `firstInstallTime` could not be re-read; no production install, uninstall, or clear was run. Mac GUI check skipped (screen locked).
- [x] F9 Page reader: one gemma call per photo (fields JSON + extra notes; drop the separate transcription call), smaller image if accuracy holds; keep qwen3.5:2b as an optional fast first pass behind a flag. Rerun batch02 with the GPU-swap wrapper into digital-arc-out\batch02 (overwrite); summary with s/photo, duplicate groups, G4G count.

## Wave 28 (2026-11-05, user: questions settled, build it)
- [x] P6a Bot vaults: read-only folder mount and item viewer under Extensions, with schema-1 manifest validation and fixture tests. Desktop folder picker only; mounted items currently enter the regular note index.
- [x] P6a-rest Bot vault refresh: refresh a mounted bot vault from Extensions, validating its manifest before scanning and reporting incompatible schemas; covered by a widget test.
- [x] P6a-rest-rest Desktop bot draft review: open a mounted schema-1 bot item in Extensions and append retry-safe advisory accept, reject, or dismiss decisions to its outbox.
- [x] P6a-rest-rest-rest Bot vault compatibility on mount reload: reject incompatible manifests before mounting or indexing, report the reason, and restore access when compatible again.
- [x] P6a-rest-rest-rest-rest Bot vault manual refresh removes incompatible mounts from the index, reports the manifest error, and restores them after compatibility is fixed.
- [x] P6a-rest-rest-rest-rest-rest Recheck bot vault compatibility on manual index rebuild, removing incompatible items and restoring them after the manifest is repaired.
- [x] P6a-rest-rest-rest-rest-rest-rest Recheck bot vault compatibility on routine index refresh, removing incompatible items and restoring them after the manifest is repaired.
- [x] P6a-rest-rest-rest-rest-rest-rest-rest Recheck bot vault compatibility when opening a draft from an already-open review list; report an incompatible manifest in the review flow and allow retry after repair.
- [x] P6a-rest-rest-rest-rest-rest-rest-rest-rest Recheck bot vault compatibility in the shared index scan driver, including sync-triggered and queued scans; incompatible items disappear and return after repair.
- [x] P6a-rest-rest-rest-rest-rest-rest-rest-rest-rest Wait for a cooperating process holding the bot decision outbox lock instead of failing the review action; exercise contention across processes.
- [x] P6a-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Serialize bot decision writers across POSIX isolates while retaining the outbox lock for cooperating processes.
- [x] P6a-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Desktop bot review handoff: hide successfully decided drafts immediately and on reopening, using valid complete outbox rows; incompatible manifests still block review.
- [x] P6a-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest-rest Desktop bot review honors first valid outbox event IDs and ignores invalid schema rows when hiding drafts or retrying decisions.
- [x] P6a FINAL: Bot drafts from compatible bot mounts appear in Incoming; Accept/Reject append contract-v1 decisions to the bot outbox. Fixture tests cover the Incoming source, actions, and schema-1 rows.
- [x] P6b Bot vaults, bot side in ~/Documents/GitHub/Amadora-News-Bot per the same design: the bot writes its vault (manifest, items as notes per docs/vault-format.md, entities), reads decisions from the outbox. Behind a config flag, default off; no change to posting behaviour. Tests in that repo; commit there.

## Wave 29 (2026-11-06, user OK): knowledge layer + graph as its view
Branch `graph-usability` (graph usability G1-G7 already committed there: focused default, stable camera, plain legend, why-connected bar, hub cap, Overview 40 topics). Source: supervisor doc (fact lifecycle, provenance, ontology changes need approval) + TyLog-Graph-Research FINAL-REPORT (POC1: show what a line means). Executors: codex `gpt-6-luna` for multi-file, pi + Ornith 35b for single-file + tests. Every slice: analyze + full flutter test (Claude), Mac visual check for UI slices, commit, tick here.
Model: facts = links/mentions/tags on a note; vocabulary = tags, entity kinds, clusters. Status per item: proposed / accepted / rejected / auto / obsolete. LLM and rules only propose; vocabulary never changes without a decision.
- [x] KG1 (Ornith) docs/thesis/conceptual-model.md: section "Knowledge states and provenance" (statuses, fact vs vocabulary, proposed_by/confidence, desktop auto counts as status auto); docs/adr/0002-knowledge-states.md, 1 page
- [x] KG2 (Ornith) packages/tylog_core/lib/src/knowledge.dart: `enum KnowledgeStatus {proposed, accepted, rejected, auto, obsolete}`; export from tylog_core; unit test for name round-trip
- [x] KG3 (luna) Provenance: `EnrichFeedback` gets optional `proposedBy` (`llm:<model>` | `rule` | `user` | `auto`) and `confidence` (double?); written to JSON only when set; old ledger lines still parse; enrich_flow passes `llm:<model>` from the mentions JSON `model` field. Tests: round-trip + old line
- [x] KG4 (luna) Desktop auto-write (lib/app_mobile/enrich_flow.dart ~100-141) appends one feedback event per auto link/tag with `decision: accept`, `proposedBy: auto`; resolver treats it like accept. Test: auto-write leaves ledger rows
- [x] KG5 (luna) "Run suggestions now" in Today > Incoming writes `_system/enrich/run-request.json` `{requested_at}` (worker already reads it, enrich_worker.py:343). Widget test: file written
- [x] KG6 (luna) Graph shows pending suggestions for the focused note: GraphEdge gets `KnowledgeStatus status` (default accepted); buildLocalNoteGraph takes optional pending (note, targetPath) pairs from enrich resolution (status review); painter draws proposed dashed + muted; one "Show suggestions" switch in the chip row (default on in Focused); connectionReason says "Suggested: mentions X". Tests: core + widget
- [x] KG7 (luna) Accept/Reject in the graph bar when the selected node is a pending suggestion; calls the existing enrich_flow accept/reject (same ledger). Widget test: accept writes ledger + link, node turns solid
- [x] KG8 (luna) Voronoi = same view contract: tap selects a cell and shows the shared bar (title, reason, Open); selection and scope survive switching Focused/Overview/Voronoi. Widget test
- [x] KG9 (Ornith) core `matchClusters(old, new)`: stable cluster ids by largest overlap (Jaccard), new ids only for unmatched; returns merges/splits/renames as `ClusterChange` list. Unit tests
- [x] KG10 (luna) `tylog cluster <vault>` CLI: computeCommunities -> matchClusters vs previous `_system/clusters/snapshot.json` -> writes new snapshot + `_system/clusters/proposals.json`; respects rejected cluster changes from the decision log. LaunchAgent org.tylog.cluster 03:15 + `_system/clusters/run-request.json` (Graph "Recluster now"). Tests: CLI on fixture vault
- [x] KG11a (luna) `tylog cluster`: rename/merge/split are applied only after an accepted decision (source clusters, action accepted, target change id); until then the snapshot keeps the previous clusters for those labels; new/gone apply directly
- [x] KG11b (luna) App reads the snapshot instead of recomputing communities on every edit (fallback: compute once if no snapshot); cluster proposals listed in Incoming with Accept/Reject -> `_system/decisions`. Widget test
- [x] KG12 Claude: full suite, Mac check of Focused/Overview/Voronoi with suggestions, graphify update, update research note in TyLog-Graph-Research, user GUI check before merge
- [x] KG13 (luna) Clustering runs inside the app on every platform (core feature, nothing to install): core `runClusterStep` shared by app and CLI; app runs it once a day (desktop) and on "Recluster now" (any device); CLI + org.tylog.cluster stay optional for headless/server vaults
- [ ] CI1 Linux-only flaky tests skipped in test/extensions_page_test.dart (GitHub Push now hangs; bot-vault newer-schema status overwritten by a late re-index). Find the stuck wait / status race, re-enable both
Skipped: OWL/SHACL, graph DB, slash-command registry, pattern -> new entity-kind proposals (after KG12 if accept data shows repeats).

## Session handoff (2026-11-06)
Released: TyLog 0.21.0+167, PT pack 1.3.1. Waves 21-28 closed (open 0). Devices: Mac /Applications and A24 on 5305452 (in-place); P30 = test phone (no production app, .profiletest holds a real-vault P2P copy). OCR: tylog-form-ocr F1-F9, batch01 (22 GoPro) + batch02 (91 phone, 47 G4G) in digital-arc-out on the Studio, gemma one-call reader ~19 s/photo, accuracy unchecked by a human. Rules learned: no flutter drive on phones with the real app; codex items need DONE WHEN, no -rest chains; no APKs via Nextcloud.

## Later
- P2P5 user action: unplug phone 10 min for battery measurement; first resolve the missing P30 production package and verify firstInstallTime 2026-11-05 15:27:02, then prove direct LAN and measure representative scratch folders and larger assets in both directions (CPU, charge-counter delta and charging state, changed blobs, retries and resume), and reassess P2P3.
- K1 follow-through: serialize append writers across Dart isolates and OS processes, and exercise/reconcile every timed-out provider outcome; the incident log window is gone, so the original writer remains unidentified.
- S3b remaining: merge noncanonical headers and all metadata cases, repoint other link forms and references outside indexed notes, resolve ambiguous names, and recover safely from partial writes.
- Shared bot handoff follow-through: isolated search/indexing, Android folder access, Windows isolate coordination and other writers, full cross-process workflow coverage, and remaining compatibility paths.
- Restore GitHub issue board moves, including reopening with state and label changes, if GitHub documents a conditional mutation mechanism for the issue endpoint.
- PF2 eligible-row device follow-through: when the Mac sender GUI is available, receive an authorized P2P6 copy containing an eligible row into P30 `.profiletest`, add real mention-decision and Show older actions to the actual-sheet harness, and record results as detailed in [PF2 Incoming profile](tylog-plus/evidence/PF2-incoming-profile.md).

## Wave 30 (2026-11-10, proposal, awaiting user OK): one file = one entity
Concept: every item is a flat `.typ` file; `kind` + header metadata make it a person, place, event, equipment. The kind registry defines each kind's fields and template. Boards, tree, calendar and graph only read files. Executors: Claude (multi-file, review, verify) and pi + Ornith 35b on Studio (single file + tests, docs, worker scripts). No codex this wave. Every item: DONE WHEN met, analyze + full flutter test, graphify update, commit. Design inputs: `2026-10-14-design-system-and-menus.md` (Open sections, 2026-11-08).
- [x] E1 (Claude, 2026-11-10: fields from kinds.json, equipment kind, dialog widget test; 2138 green) Kind registry = per-kind schema: `_system/settings/kinds.json` gains `fields` (ordered keys, type text|link|date|entity) and `sections` (template headings). `entityFieldsForKind` (lib/entity_kinds.dart, hardcoded today) reads it; built-in defaults for person, place, organization, event, project, equipment (location = part_of a place, serial, status, owner). DONE WHEN: New entity dialog shows fields of a custom kind added only in kinds.json.
- [x] E2 (Claude, 2026-11-10: top-of-page run only, header-owned keys skipped, rederive drops removed lines; real vault 686/10161 files gain values, mostly Logseq `type::` on articles, `course::`/`lecture::` on lecture notes; index v18 derive-only) Scanner: generic `key:: value` lines at the top of a page -> properties (alias -> aliases, part of -> part_of, value matching an entity title/alias -> link); header wins on conflict; kVaultIndexVersion bump. Extends the legacy `tags::`/`source::` parsing (scanner.dart:1641-1708). DONE WHEN: unit tests incl. Cyrillic keys and comma lists; written output compiles.
- [x] E3 (Claude, 2026-11-10: collapse done: title, kind, Part of/Contains, Details (N) toggle; kind tag no longer repeated; session-only state. E3b done: one editor, "Edit details" (header pencil and More > Edit metadata) edits title, kind and `key:: value` lines (alias, tags, part of by title stored as id, text properties; lists kept); 2152 app + 566 core green. OPEN: P30 check) Entity header collapsible: collapsed = title, kind, one chip row; expanded = properties table. Header "+", More > aliases and `key::` lines edit one thing. DONE WHEN: P30 Castle of Montemor-o-Velho shows body text above the fold.
- [x] E4 (Claude, 2026-11-10: worker tool/fill_worker.py runs inside the 5-min enrich LaunchAgent; Wikipedia pt/en/ru via language links, name must really match, model may answer mismatch, placeholder sections dropped; app: entity header Fill info -> `_system/enrich/fill/requests/<id>.json`, Incoming 'Fill info' -> Add to page (missing properties only, new sections, sources as links, idempotent, compiles) / Reject / Dismiss. Live compare vs manual fill: Aqueduto (1593-1614, Terzi) good, Конимбрига ru+pt+en good, Monjolo correctly 'mismatch' (first run without the guards described a water mill). Full suite 2148 green) "Fill info" on an entity page: app writes `_system/enrich/fill-request.json {note, kind}`; enrich worker fetches sources and drafts fields + template sections into `_system/enrich/fill/<id>.json`; Incoming shows it, Accept = surgical header write + appended sections. Manual run done 2026-11-08 on 4 places. DONE WHEN: one place filled through Incoming on the Mac.
- [x] E5 (Claude, 2026-11-10; Ornith run produced no diff, done directly: worker commits 57866e2, 3f0f0f7 in the Screenshots repo; app reads `_system/enrich/actions`, Incoming section renamed "Tasks and dates", accept with time = `events/YYYY/MM/shot-*.typ`, decision source `screenshot`. Live check on 5 real screenshots, Ornith 3-6 s each: 3 real events found (Bota Swing 2026-05-08 Porto, Ibrahim Maalouf 2026-07-17 Coliseu, TAP 1122 2026-10-17 06:15), 2 status-bar shots correctly empty. Watcher picks it up on its next restart; old screenshots not backfilled) Screenshot -> event/task: `ollama_ocr.py` (~/Nextcloud/InstantUpload/Screenshots, LaunchAgent org.tylog.screenshots) also extracts `events: [{title, date, time?, place?}]` (explicit dates only; relative dates against captured_at) and writes `_system/enrich/actions/<shot-id>.json` in the audio sidecar format (`{note, items:[{id,text,kind:agenda|task,date}]}`). App: review_queue reads `actions/` too and allows `screenshots/` notes (today `_parseAudio` needs `notes/` and `_decideAudioProposal` needs kind audio). Accept with time = new `kind: event` file in `events/YYYY/MM/` (start, place link, source screenshot id); date only = task with due. DONE WHEN: a screenshot of an invitation becomes an event in Calendar after Accept.
- [~] E6 (Claude, 2026-11-10: step 1 done: event page "Add to Google Calendar" opens a prefilled calendar.google.com template link (Google Calendar app on the phone, web on the Mac); no login, no new dependency. Step 2 sign-in SKIPPED by the user 2026-11-10; the link button is enough for now) Google Calendar via "Sign in with Google" (user choice 2026-11-10, no secret iCal URL). Own Google Cloud project, OAuth client per platform (Android: package + SHA-1 of release and .profiletest keys; macOS client), scope `calendar.events`. Consent screen "In production", unverified (personal use: warning screen, 100-user cap; "Testing" status would expire refresh tokens every 7 days). Token in secure storage. Write: event page "Add to Google Calendar" = events.insert, Google event id stored in the event file properties (re-press = update, not duplicate). Read: events.list with syncToken -> read-only `events/` files, same shape as calendar_feeds. No two-way edit merge. Fallback without login: Android ACTION_INSERT intent / macOS .ics. DONE WHEN: on P30 sign in, an accepted screenshot event appears in Google Calendar, and a Google event appears in TyLog Calendar.
- [x] E7 (Claude, design note 2026-11-10) Rethink P4. Today `lib/connectors/olt_connector.dart` builds virtual NoteRefs with paths `olt:place:<id>` / `olt:asset:<id>` that exist only in memory, so they cannot be linked from text, get no `key::` lines, no Fill info, no timeline. Target: the connector's refresh writes one read-only `.typ` per place/asset under `ext/olt/places/<code>.typ` and `ext/olt/assets/<id>.typ` (kind place/equipment, `part_of` = parent place id, properties code/stock/serial, `source: olt`), a mount like bot vaults, overwritten only when the OLT row changes (hash in properties). Links use the normal ids; existing `olt:` paths in boards map by id. User edits go into a sibling note that is `part_of` the mounted one, never into the mount. Build in P4; no code now. Rethink P4: connector items (OLT places, items, storage equipment) become read-only entity files under `ext/olt/` (a mount), not virtual objects, so items = file holds everywhere.
- [x] E8 (Claude, 2026-11-10: Tree segment removed, old tree boards open as whiteboard; whiteboard "Add contained pages" (explains when nothing is part of it); Kanban + in TODO writes a task into the entity page, empty board explains how tasks arrive; card preview no longer shows the raw header. Whiteboard tree-mode code deleted 2026-11-10 (Add contained pages is the only path; its test pins children). P30 check pending) Simplify views: drop Tree as a board layout (entity page Contains + Knowledge tree cover it); Kanban gets Add task per column + empty-board help. DONE WHEN: P30 check of a project board.
- [x] E9 (Claude, 2026-11-10: cluster rows read 'Topics "a" and "b" became one topic "b"' with 4 sample tags per topic and 'Changes only how the graph groups tags'; tag chip tap offers Add tag to this day / Remove, applied tags show a check; full suite 2143 + 3 load flakes (task_typing, 2 whiteboard drag) that pass alone) Incoming wording: cluster rows as topics with sample tags; tag chips with accept + applied/pending state.
- [x] P30 check 2026-11-10 (`.profiletest` 0.22.0 release-signed profile, in place, firstInstallTime unchanged; no production package on the P30). Index v18 re-derive: 60 s for 10085 notes; Search empty ~5 min after first launch while the search index rebuilt. Collapsed header, Edit details, Kanban + and empty help, tag check/# states and Add all work. Fixed from this check: editing `part of:: IADE` re-pointed to another page titled IADE (duplicates) -> kept parents keep their id; dialog ID overlapped Title; second back arrow in the embedded Kanban; TODO/DOING headers misaligned; adding/removing a tag hid the day's other suggestions (whole-note hash) -> mentions file re-stamped.
- [x] Findings a-d, f fixed 2026-11-10: (f) references panel capped at 40% of the space under the header (editor was 0 px at P30 size, now >= 150); (a) derive-only bump keeps search documents and refreshes title/kind/tags/aliases instead of re-reading every note; (b) phone header actions are one icon row with tooltips; (c) Kanban + shows the card at once, index refresh in background; (d) marker offers skip lines inside multi-line calls (raw `#tylog.task(` chips, and filing them would have broken the task). Each has a test that fails without the fix. (d2) P30 recheck found the remaining raw chip came from real damage: the inline linker had linked "tylog" inside `#tylog.task(` in daily/2026/11/2026-11-03.typ (`##tylog.ref-note(...)[tylog].task(`), so that day did not compile; linker now skips tokens starting with `#`, marker offers skip text starting with `#`, the one damaged line repaired (only occurrence in the vault). P30 recheck 2026-11-10 17:26-17:34 (build 2ffd917a): page text visible with references open, header one icon row, Kanban card within 2 s, no raw code chips on 2026-11-03, Search answered ~10 s after a cold start during an index rebuild (was ~5 min). (e) duplicates merged in the real vault 2026-11-10 with the app's merge code (backup ~/.tylog/backups/vault-typ-backup-2026-11-10.tgz): FernandoMarson.typ -> notes/Fernando Marson.typ; notes/IADE.typ and notes/IADE (2).typ -> projects/IADE.typ, kind organization. 0 links left to removed ids, 5/5 changed files compile. Fixed on the way: the merge validator's ref-note stub rejected any page with a labelled link. Merge leftovers fixed in code 2026-11-10: the removed page's own `= Title` heading (title or file name) is dropped and an empty page adds no 'Merged from' section.
- [ ] Findings to schedule (original list): (a) search index rebuild after an index bump leaves Search empty ~5 min (show "Search index updating" or keep the old index until ready); (b) header actions wrap to two lines on the P30 (Timeline, edit, Fill info / Board): make them icon buttons with tooltips on narrow screens; (c) Kanban + takes ~15 s to show the card (waits for full index refresh): add the card optimistically; (d) fixit marker chips show raw Typst ("Tap to link as tasks: #tylog.task("); (e) two "Fernando Marson" person pages and several "IADE" pages: run the S3 duplicate merge. (f) with Linked references expanded the page text area shrinks to ~0 on the P30 and the body looks missing; give the editor a minimum height or make references scroll below the text. (g) the test copy's Fernando page (20260720-...) now points to the wrong IADE from the pre-fix run; re-pick it via Part of + if the copy is reused.
- [x] E10 measured 2026-11-10, all 10 days: 2 of 43 Ornith mentions found (recall 5%), 1 invented ('13:26'), keywords 2/57, 9/10 valid JSON (2026-11-08 ran to the 1500-token cap, 643 s); 130-331 s per day (median ~210 s). Earlier partial notes: llama.cpp cd4ed90 CPU 4 threads, Gemma 4 E2B Q4_K_M 3.1 GB (LiteRT-LM has no Android CLI prebuilt; Bazel build too heavy for the Mac). llama-bench pp512 23.5 t/s, tg64 6.4 t/s. Worker prompt 2.8-3.8k tokens (mostly the 200-entity list): 115-200 s prefill, 164-219 s per day, peak RSS 1.6-1.9 GB. Quality vs Ornith 35b on the same days: 1 of 30 mentions found (recall ~3%), keywords 1/36. Verdict: stock E2B not usable on the phone. Next experiments: short prompt without the entity list (app resolves entities anyway), then distillation fine-tune on Ornith's mentions files. Files: ~/Documents/gemma-bench (prompts, outputs, compare.py).
- [x] E10 (Claude, measure only) Gemma 4 E2B LiteRT-LM on P30 `.profiletest`: 10 real days, speed, RAM, JSON quality vs Ornith. Decide before any integration. - done in fact: stock Gemma 4 E2B baseline measured 2026-11-10, 5% recall, ~210 s/day (see the Friday section); decision: needs distillation (D0-D5)
- [ ] E11 (rule, ongoing) Each touched flow moves storage writes out of widgets into a controller/core function with a plain test.
Order: E1 -> E2 -> E3 (one primitive, then consumers), E5 + E6, E4, E8 + E9, E10; E11 inside each.

## Friday 2026-11-13: distill the enrich model for the phone (user OK to plan, not started)
Goal: decide with a learning curve whether a small model trained on Ornith's labels can run enrich on the P30. Target: >= 80% of Ornith's mentions on held-out days, almost no invented ones, <= 60 s per day on the P30. Stock Gemma 4 E2B baseline (E10): 5% recall, ~210 s/day.
Access: MacBook at home -> Studio over Tailscale (`desktop-vdsrh2e`, 100.96.84.51, via relay "mad"; SSH `ssh -i ~/.ssh/techlab UNIDCOM-V001@desktop-vdsrh2e`). Studio: RTX 5080 16 GB, Unsloth Studio in C:\Users\UNIDCOM-V001\.unsloth, uv + Python 3.13, WSL available. Ornith must be unloaded while training (enrich pauses).
Before Friday (user): Studio stays on, logged in, Tailscale running.
- Candidate check 2026-11-10: MNN-Pocket-0.3B Q8 (taobao-mnn, zh/en-trimmed 64K vocab) on the P30: pp512 100 t/s, tg64 56 t/s, 0.55 GB RAM, but on the same worker prompt 0 of 32 Ornith mentions on 5 days, 4/5 answers looped to the 1500-token cap (invented English sentences), prompts 13-15% more tokens than Gemma (Cyrillic split finer). Not usable untrained; weak base for ru/pt. Friday base candidates: Gemma 4 E2B and Qwen3.5-0.8B/2B (full multilingual vocab).
- [ ] D0 Pre-check from home: SSH works, GPU free (`nvidia-smi`), disk space, Unsloth training works on a 10-example toy run (Windows native or WSL).
- [ ] D1 Dataset (Mac, no GPU): from `_system/enrich/mentions/**` (3,619 Ornith-labelled notes, 15,232 mentions; 1,006 daily) build pairs: input = numbered day lines only (no entity list, short system prompt), output = {mentions [surface,type,line,hints], keywords}. Hold out the newest ~200 days by date. Keep the 38 user decisions + the 10 E10 days as a separate check. Personal data: dataset stays on the Mac and Studio only.
- [ ] D2 Learning curve: QLoRA on Gemma 4 E2B with 100 / 300 / 1,000 / 3,000 examples; same held-out eval each (recall/precision vs Ornith, valid JSON, invented mentions). Same curve for one ~1B model (faster on the phone).
- [ ] D3 Decide from the curve: rising -> train on all; flat below target -> stop and record.
- [ ] D4 Best model -> GGUF -> P30 (`/data/local/tmp/gemma`, llama.cpp cd4ed90 build in ~/Documents/gemma-bench) -> time 10 E10 days with the short prompt.
- [ ] D5 Write results here; restore Ornith on the Studio; delete the phone copy. (2026-11-10: phone test folder and Mac model files already removed; prompts, compare.py and the llama.cpp Android build kept in ~/Documents/gemma-bench.)

## Release prep 2026-11-10 (steps 1-4, user go)
- [x] 1 Merge leftovers fixed (test fails without the fix).
- [x] 2 Screenshot watcher restarted (org.tylog.screenshots, new code with dated events); Fill info end to end on the Mac with the real vault: button -> request -> enrich worker (kickstarted) -> not_found draft in ~10 s -> Incoming 'Nothing reliable found ... Dismiss' -> ledger row source fill. Test draft dismissed.
- [x] 3 Mac check (release build from this branch, real vault, user's app quit and reopened after): merged Fernando page (IADE organization + OpenLabTwin, 11 references), one-line header, Board without Tree with + and help, Edit details dialog (key:: lines, spacing), Incoming Tasks and dates + Fill info sections. Nothing written to the vault except the dismissed test draft and its ledger row.
- [x] 4 Branch pushed (origin/wave30-entities), CI run 42905314797 success.
- Seen: enrich worker log 'HTTP Error 502: Bad Gateway' from the Studio for daily/2026/11/2026-11-03 (Ornith endpoint); check the Studio model server before Friday.

## After 0.23.0 tag (2026-11-10 evening, user findings)
- [x] Today's daily (2026-11-10) did not compile: the Mac app 0.22.0 auto-linked "tylog" inside `#tylog.ref-note(` (22:51) and nested the Fernando link in its own label (22:55), ledger rows proposed_by auto. Same bug as 2026-11-03, fixed in 0.23.0; line repaired, compiles; vault scan: no other file broken. Test pins today's exact line.
- [x] Voronoi did not show cluster names: an open cluster drew only its tags. Open top-level clusters now draw their name over the region (semi-transparent) and expose a "<name> cluster" semantics header. Ships in 0.23.1.
- [ ] "Old screenshots not translated": all 2,613 screenshot notes have a Description; asked the user what is missing.
- [x] Released 0.23.0+170 (tag v0.23.0+170, release run 42916122629 all jobs green; feat/entities-boards fast-forwarded to wave30). Mac: /Applications/TyLog.app replaced with the release zip (sha256 a8391e0b... verified, typst_flutter.framework present), old 0.22.0 kept in the session scratchpad. A24: still 0.22.0, user unplugged it before the APK was ready; install in place when reconnected.

## Wave 31 (2026-11-11, user OK): cluster names + Obsidian-import repair; Ornith 35b implements, Claude checks
Causes: 0.23.0 lacks the region-name fix; clusters named by `group.first` and `journal` (on every daily) anchors/names the 316-tag tech cluster; Obsidian import of `key:: value` frontmatter wrote `: ` residue (71 titles, 90 tag strings, 2 `[[]]` tags); no manual cluster rename.
- [x] W31.1 Importer: `key:: value` frontmatter (strip extra `:`), test (vault_import.rs). Gate: cargo test -p tylog_import_core
- [x] W31.2 tool/repair_obsidian_headers.py (dry-run, --apply, backup) + test; apply to real vault; compile samples — 94 notes repaired, all compile; backup ~/.tylog/backups/vault-typ-backup-obsidian-2026-11-11.tgz
- [x] W31.3 Cluster naming: skip structural tags (journal, daily, date-like, kinds); name = member with most notes (graph.dart)
Rules for Ornith steps: one function or one test per step, time box 15 min (PI_TIMEOUT=900), Claude checks the diff + gate after each step. Watchdog: pi log silent > 5 min or diff touches other files -> kill, rollback that file, rewrite the prompt once; second failure -> Claude fixes.
- [x] W31.4a workspace_controller: clusterNames field + getter + reset (Ornith run A)
- [x] W31.4b workspace_controller: reloadClusterSnapshot also reads _system/clusters/names.json (run A)
- [x] W31.4c workspace_controller: renameCluster(label, name) writes names.json (run A). Gate: flutter analyze file — run A killed at reboot left 1 analyze error (Vault? arg) and wrote names.json without the schema wrapper the reader needs (rename lost on restart); Claude fixed both, round-trip test test/cluster_names_test.dart
- [x] W31.4d VoronoiView: clusterNames param + _name(label) helper used at the 5 label spots. Gate: voronoi_view_test — Ornith ~4 min, all 5 spots right, 1 stray `}` broke the compile; Claude removed it; 6/6 tests
- [x] W31.4e test: clusterNames {'tech-software': 'Tech & AI'} shows "Tech & AI" — Ornith ~2 min, first try, new file test/voronoi_cluster_names_test.dart
- [x] W31.4f VoronoiView panel: Rename button (top-level cluster only) + dialog -> onRenameCluster — Ornith ~3 min, first try, 7/7 tests
- [x] W31.4g test: dialog Save calls onRenameCluster with label + text — Ornith ~3 min; test needed an `async` on the callback and left 2 stray probe files (removed). The test then caught a real bug in 4f: controller disposed right after pop threw during the dialog exit animation; Claude switched the dialog to TextFormField(initialValue). 8/8 tests
- [x] W31.4h app_mobile: pass workspace.clusterNames + workspace.renameCluster. Gate: flutter analyze — Claude, 2 lines
- [x] W31.5a tylog_core: dart test (Claude) — 571 pass, 2 skipped
- [x] W31.5b flutter analyze (Claude) — 0 issues
- [x] W31.5c flutter test, full (Claude) — 2159 pass, 10 skipped, 2 min 3 s
- [x] W31.5d graphify update . ; commit
- [x] W31.6a release build on Mac against real vault (Claude, /verify) — W31.6a-c batched with the W32 phase B+C visual check (one build, one pass over the UI), before W32.C10 — release build launched, window shows real vault (Today view, index 10110 notes) 2026-11-11
- [x] W31.6b screenshot Voronoi: names on regions, no journal cluster, no ": " labels — 2026-11-11 release build: 52-cluster map, no journal/daily/inbox/year region, no ": " label in overview or zoomed Music concert (0 Null check/EXCEPTION)
- [x] W31.6c rename one cluster in the app; names.json written; name survives restart — 2026-11-11: note-selected pencil renamed "Music concert" to "W31 rename test"; names.json {"schema":1,"names":{"music-concert":...}}; survived restart; cleared back to "Music concert", names.json names={}
- [x] W31.7a version bump 0.23.1, CHANGELOG; commit — 0.23.1+171; full suite 2185 pass, 10 skipped on the final code. P30 `.profiletest` check 2026-11-11 (Sonnet agent): profile build 32 s, install in place, cold start today-readable 1362 ms, scan-done 16.4 s (10085 notes), Voronoi drawn with names and no Journal region, rename pencil + dialog reachable (cancelled), logcat FATAL 0 / Null check 0 / EXCEPTION 0; `org.tylog.tylog` absent before and after. Label showed 0.22.0 because android/local.properties is stale (local only; CI builds fresh)
- [x] W31.7b tag + push; CI green — v0.23.1+171 pushed, CI red: the new Python suite needs ffmpeg on the runner (3 transcribe tests); typst_flutter Rust tests ran there for the first time (19 pass). Fixed by installing ffmpeg in ci.yml; re-released as +172, tag +171 left in place with no artifacts — DONE: v0.23.1+172, CI run 43078018515 green (11 min, incl. Rust plugin tests and Python tool tests), release run 43078023123 all jobs green, 8 assets published
- [x] W31.7c Mac install from release zip (sha256) — DONE 2026-11-11: TyLog-macos.zip sha256 0a388212... matches, typst_flutter.framework present, /Applications/TyLog.app is 0.23.1 (172), launches and quits; old 0.23.0 kept in the session scratchpad
- [x] W31.7d A24 install in place when connected (firstInstallTime unchanged) — DONE 2026-11-11 19:39: release APK installed in place, 0.23.0 -> 0.23.1 (172), firstInstallTime unchanged (2026-10-03 14:13:29); app not launched or checked on the phone

## Wave 32 (2026-11-11, user OK): code audit fixes in Ornith-sized steps
Audit 2026-11-11 (code only; 2 Sonnet + 1 Haiku agents, read-only; 80 findings). Order: W31.4a-W31.6c first; W31.7 (release 0.23.1) runs at W32.C10, because 4 high data-loss findings are open. Status: `tool/wave_status.sh 32`. Metrics: `tool/w32_metrics.sh` (baseline at A3, again at Z2).
Rules: Ornith edits only files <= 600 lines, one function per step; larger files -> codex; one-line chores -> Claude. Test (`a`, NEW file under test/w32/; `audit/` is gitignored) and fix (`b`) are separate runs; Claude confirms the `a` test fails before `b`. Time box 10 min (PI_TIMEOUT=600). Watchdog: pi log idle > 180 s, or diff touches another file, or test count drops -> kill, checkout that file, rewrite the prompt once; second failure -> codex/Claude, noted on the line. Edit steps: PI_TOOLS=read,edit,ls,grep; new-file steps: read,write,ls,grep. Prompt: "In <file>, function <name> only: <change>. Do not touch any other file or function. Done when <gate> passes." After each step: read diff, run gate, tick with minutes + hash, commit `W32.<id> <what> (Ornith 35b)`. No push or device install until the wave ends. Heavy gates run alone.
Targets: catch (_) {} 40 -> <= 33; HttpClient() without connectionTimeout 3 files -> 0; typst process timeout 0 -> 1; FFI-path unwrap sites 5 -> 0; dead symbols 2 -> 0; CI suites 3 -> 5; `git add -A` in Makefile 1 -> 0; tracked junk 4 -> 0; analyze 0 -> 0; test declarations N -> N+12, 0 failing; Ornith first-try rate and median minutes recorded at Z2.
Executors from 2026-11-11 evening: codex is out of quota; Ornith does every step it can, a Sonnet agent drives the loop and does what Ornith fails twice. Baseline (A3, 2026-11-11): swallowed_catch 40, http_no_timeout_files 4 (4th = lib/github/github_auth.dart, added to C1b), typst_proc_timeout 0, ffi_unwrap_sites 5, dead_symbols 2, ci_suites 3, make_git_add_all 1, tracked_junk 10, test_declarations 2255. Full `flutter test` at W31.5c: 2159 pass, 10 skipped; tylog_core 571 pass.

Phase A, setup (Claude)
- [x] W32.A1 `tool/wave_status.sh <wave>`: generalise `memory/w31status.sh.txt` (wave number as argument, stall threshold 180 s); 10-minute status via CronCreate
- [x] W32.A2 `tool/w32_metrics.sh`: the greps behind the table above
- [x] W32.A3 Baseline: run metrics + `flutter test` count, write the numbers into the Wave 32 header

Phase B, data loss
- [x] W32.B1a (Ornith, new file) `test/w32/ai_settings_write_test.dart`: storage whose `readText` throws -> `writeAiSettings` throws, file bytes unchanged. Gate: test fails — Ornith ~2 min, first try; red before fix
- [x] W32.B1b (Ornith) `lib/ai/ai_settings.dart` `writeAiSettings`: `catch (_) {}` -> `on FormatException {}` so IO errors propagate. Gate: B1a + `test/ai_settings_test.dart` pass — Claude (one-line change, cheaper than a run); green
- [x] W32.B2a (Ornith, new file) `test/w32/audio_policy_write_test.dart`: same case for `writeAudioPolicy`. Gate: test fails — Claude, derived from B1a with sed; red before fix
- [x] W32.B2b (Ornith) `lib/audio/processing_policy.dart` `writeAudioPolicy`: same change. Gate: B2a + `test/processing_policy_test.dart` pass — Claude, same change; 30 tests green across audit + ai_settings + processing_policy
- [x] W32.B3 (codex) `lib/app_mobile.dart` reading log: compute the line inside the `mutateNote` callback from `current`; test in `test/reading_log_test.dart` that an edit between read and write survives — Claude (not codex; 20 lines): pure `applyReadingLog` in lib/reading_log.dart, used inside the mutateNote callback; 4 new tests, analyze clean
- [x] W32.B4 (codex) `lib/workspace_controller.dart`: one serialized settings-write chain used by `configureCalendars` and `_refreshCalendarFeeds`; concurrent-call test — codex: race confirmed; both writers share `_writeSettings` chain; new test/w32/settings_write_chain_test.dart green
- [x] W32.B5 (codex) `lib/vault_registry.dart` `load`: corrupt `vaults.json` -> moved to `vaults.json.corrupt`, empty registry, status surfaced; test in `test/vault_registry_test.dart` — codex: corrupt vaults.json -> vaults.json.corrupt, empty registry, `loadWarning` field (not yet shown in UI); test green
- [x] W32.B6 (Ornith) `lib/app_mobile/vault_lifecycle.dart:278-285`: rollback failure appended to the shown error instead of `catch (_) {}`. Gate: `flutter analyze` file + grep — Claude (3 lines); analyze clean; no vault-move test exists, not added
- [x] W32.B7 (codex) `lib/app_mobile/enrich_flow.dart:795-805`: failed ledger append keeps events queued and logs — codex: failed append now debugPrint + snackbar; events NOT retained for retry; codex test was broken (finder found nothing) and was dropped, so no test
- [x] W32.B8 (Ornith) `lib/nextcloud_sync/conflicts.dart` `_captureRemote`: delete the temp file when `_download` throws. Gate: `flutter test test/nextcloud_sync_test.dart` — Claude (6 lines); nextcloud_sync_test green; no test for the leak itself
- [x] W32.B9 (Ornith) `lib/widgets/fold_store.dart`: `debugPrint` in the load catch. Gate: `test/fold_store_test.dart` — SKIPPED, no change: a missing fold file is the normal first-run path, so logging there is noise; UI state only
- [x] W32.B10 (Ornith) `tool/repair_obsidian_headers.py:248-251`: write to `.tmp` then `os.replace`. Gate: its existing test via `uv run pytest` — Claude (4 lines)
- [x] W32.B11 (Ornith) `tool/enrich_worker.py:417, 513`: reuse the tmp+replace already at line 409 for the state writes. Gate: existing enrich worker test — Claude, `_write_json_atomic` helper for both state writes

Phase C, hangs and crashes
- [x] W32.C1a (Ornith, new file) `test/w32/github_client_timeout_test.dart`: stalled local server -> `TimeoutException`. Gate: fails — Ornith, ~3 min, fixed by Sonnet: stray imports; red before fix (compile: no timeout setter)
- [x] W32.C1b (Ornith) `lib/github/github_client.dart` + `lib/github/github_auth.dart:32` (second run): `connectionTimeout` + `.timeout` on `close()` and body. Gate: C1a + `test/github/` pass — Sonnet, 3 min, edited directly (multi-site, cheaper than a prompt); analyze clean, C1a + test/github green; github_auth timeouts not separately tested
- [x] W32.C2a (Ornith, new file) `test/w32/login_flow_timeout_test.dart`: hanging poll endpoint -> `TimeoutException`. Gate: fails — Ornith, ~3 min, first try; red before fix by compile (no requestTimeout param)
- [x] W32.C2b (Ornith) `lib/nextcloud_sync/login_flow.dart`: `connectionTimeout` + 20 s timeout per poll request. Gate: C2a + `test/login_flow_test.dart` — Sonnet, 3 min, edited directly; analyze clean, C2a + login_flow_test green
- [x] W32.C3a (Ornith, new file) `test/w32/article_image_fetch_test.dart`: never-ending and oversize responses fail. Gate: fails — Ornith, ~4 min, fixed by Sonnet: malformed closing, import path, unused import; red before fix by compile (no params)
- [x] W32.C3b (Ornith) `lib/markdown_article_import.dart` `_fetchBytes`: timeouts + 20 MB cap. Gate: C3a + `test/markdown_article_import_test.dart` — Sonnet, 4 min, edited directly; analyze clean, C3a + markdown_article_import_test green (13)
- [x] W32.C4 (Ornith) `lib/workspace_note_merge.dart:308-315`: 30 s timeout on the `typst` process, kill on timeout. Gate: `test/note_merge_test.dart` + grep — Sonnet, 3 min, edited directly (Process.start + 30 s timeout + sigkill); analyze clean, note_merge_test green (26); timeout path not tested
- [x] W32.C5 (Ornith) `lib/widgets/settings/calendars_page.dart` `_add`, `_edit`: `if (!mounted) return;` after each await. Gate: analyze file — Sonnet, 1 min, 3-line edit; analyze clean; no test
- [x] W32.C6 (Ornith) `lib/widgets/settings/extensions_page.dart` `_addGitHub`: dispose the 3 controllers. Gate: `test/extensions_page_test.dart` — Sonnet, 6 min, edited directly; naive dispose broke the add-repo test (controller used after dispose), so DialogRoute + dispose after route.completed; analyze clean, extensions_page_test green (12)
- [x] W32.C7 (Ornith) `lib/github/mount_fetcher.dart` `_extract`: async `create`/`writeAsBytes`. Gate: grep `Sync(` = 0 + `test/github/` pass — SKIPPED: _extract only runs inside Isolate.run (mount_fetcher.dart:97), so its sync file IO never blocks the UI isolate; no change
- [x] W32.C8a (Ornith, new file) `test/w32/api_keys_chmod_test.dart`: failing chmod runner -> nothing written. Gate: fails — Ornith, ~4 min, fixed by Sonnet: unused import, const ProcessResult; red before fix by compile (no runProcess param)
- [x] W32.C8b (Ornith) `lib/ai/api_keys.dart`: check exit code, skip chmod on Windows. Gate: C8a + `test/api_keys_mirror_test.dart` — Sonnet, 2 min, edited directly; injectable runProcess, exit code checked, temp deleted, chmod skipped on Windows; analyze clean, C8a + api_keys_mirror_test green
- [x] W32.C9a (Ornith, new file) `packages/tylog_core/test/vault_settings_io_test.dart`: throwing storage -> exception, not `incompatibleVault`. Gate: fails — Ornith, ~4 min, first try (stray .tmp removed); red before fix (IO error swallowed)
- [x] W32.C9b (Ornith) `packages/tylog_core/lib/src/vault.dart:88-97`: catch `FormatException` only. Gate: `cd packages/tylog_core && dart test` — Sonnet, 1 min, one-line change; dart analyze clean, tylog_core dart test green
- [x] W32.C10 (Claude) full gates, then W31.7 release 0.23.1 — DONE 2026-11-11: blocker was a stale cluster snapshot promoting a structural tag (grey Voronoi map), fixed with a null-safe lookup + test; snapshot regenerated; rename made reachable from a selected note; Mac and P30 runtime checks pass; released 0.23.1+172 (the +171 tag failed CI: ffmpeg missing on the runner). Open: A24 install (W31.7d)

Phase D, Rust and native
- [x] W32.D1 (codex) `typst.rs:431, 437, 528` and `p2p_folder.rs:300, 503`: five `unwrap()` -> error or fallback. Gate: `cargo test --manifest-path packages/typst_flutter/rust/Cargo.toml --lib` — Sonnet, 5 min; typst.rs 2 lock().unwrap() -> unwrap_or_else(into_inner), duration_since -> unwrap_or(0); p2p_folder.rs 2 join_next().unwrap() -> ok_or("empty task set")?; NOT COMPILED, run cargo test --lib by hand; w32_metrics ffi_unwrap_sites 0
- [x] W32.D2 (Ornith) `SyncForegroundService.kt`: `onTimeout(startId, fgsType)` -> `stopSelf()` — Sonnet, 1 min, 4-line override (compileSdk 36); NOT COMPILED (D6 covers it); gate grep onTimeout = 1
- [x] W32.D3 (Ornith) `VaultSyncWorker.kt:73`: rethrow `CancellationException`, `Log.w` the Throwable — Sonnet, 2 min; rethrows CancellationException, Log.w on Throwable, 2 imports; NOT COMPILED (D6 covers it); gate grep Log.w = 1
- [x] W32.D4 (codex) `SafBridge.kt:243-248` `acquireSync`: answer `result` when disposed — SKIPPED: postMain drops its action once disposed, so a reply could never be delivered, and a disposed bridge means the engine is already destroyed; no caller left to answer
- [x] W32.D5 (Ornith) `ios/Runner/AppDelegate.swift`: `as?` guard, log the submit error — Sonnet, 1 min; as? guard completes the task, submit error logged with NSLog; NOT COMPILED (no iOS gate)
- [x] W32.D6 (Claude) Kotlin compile: `./gradlew :app:assembleProfile -PtylogProfileSuffix=.profiletest` (no install) — Claude: Kotlin compiles (`:app:compileProfileKotlin`, needs JAVA_HOME=Android Studio jbr/Contents/Home); Rust `cargo test --lib` 20 pass, so D1 compiles; Swift (D5) only compiles in the Apple release job

Phase E, CI and chores (Claude, one commit each)
- [x] W32.E1 Makefile: `git add -A` -> `git add pubspec.yaml CHANGELOG.md`; `test-core` also runs the `typst_flutter` cargo tests; `ci.yml` same — Sonnet, 3 min; Makefile git add limited to pubspec.yaml CHANGELOG.md, test-core runs typst_flutter cargo test --lib (ci.yml calls make test-core, so CI gets it; cache path + key extended); not run (heavy)
- [x] W32.E2 `ci.yml`: Python tool tests via `uv run --with pytest pytest tool -q` (after they pass locally) — Sonnet, 2 min; local run 370 passed 3 skipped; setup-uv@v5 + pytest step added to ci.yml; CI not run
- [x] W32.E3 `release.yml`: fail fast on empty signing secrets — Sonnet, 2 min; loop fails with ::error:: on any empty signing secret; YAML parses; CI not run
- [x] W32.E4 `flutter drive` in `Makefile:109` and `scripts/p21_android.sh:15`: refuse unless the package is `.profiletest` (AGENTS.md forbids it otherwise) — Sonnet, 2 min; Makefile verify-real-vault now passes -PtylogProfileSuffix=.profiletest (comment updated); scripts/p21_android.sh already passes it, no change; not run (device)
- [x] W32.E5 `git rm --cached` `android/build/reports/...` and `tool/audio_plan/logs/`; ignore both; delete `.read_test`; drop the stale TODO in `build.gradle.kts:28`, the unused import in `lib/main.dart:14`, the wrong path in the QuickLook bridging header — Sonnet, 4 min; git rm --cached android/build + tool/audio_plan/logs (10 files), both ignored; .read_test deleted; build.gradle.kts TODO dropped; bridging header path fixed (rust/src/quicklook_ffi.rs); lib/main.dart:14 import NOT removed: it is deliberate (ignore: unused_import, keeps vaultServiceMain reachable)
- [x] W32.E6 README "Linux compile-tested in CI" -> "on release tags" — Sonnet, 1 min; README line 66 reworded

Phase F, dead code and missing tests (Ornith, one file each)
- [x] W32.F1 delete `parseLabCalendar` (`lib/calendar_feeds.dart:200`). Gate: grep 0 + analyze — Sonnet, 1 min, deleted directly; grep 0, analyze clean
- [x] W32.F2 delete `sameIndexedContent` (`packages/tylog_core/lib/src/index_donor.dart:109`). Gate: grep 0 + `dart test` — Sonnet, 1 min, deleted directly with its doc comment; grep 0, analyze clean, tylog_core dart test 573 green
- [x] W32.F3 new `packages/tylog_core/test/header_repair_tags_test.dart` for `updateNoteTags` (output must compile with Typst, not only re-parse) — Ornith, 10 min (ran to timeout after writing the file), fixed by Sonnet: nonexistent exactString matcher -> equals; exact-text assertions (4 tests green), no Typst compile
- [x] W32.F4 new `packages/tylog_core/test/header_repair_import_test.dart` for `withTylogImport` (same rule) — Ornith, ~9 min (stalls after writing the file until the 10 min timeout), fixed by Sonnet: string concat lint; exact-text assertions (5 tests green)
- [x] W32.F5 new `test/w32/updater_script_test.dart`: update-script generators with paths containing spaces — SKIPPED: the only script generator, windowsUpdateScript(), is already tested for quoted %~2/%~3 paths in test/desktop_updater_test.dart:165; the macOS apply.sh is an inline literal, so testing it needs an extraction refactor outside this step
- [x] W32.F6 new `test/w32/window_controller_test.dart` for `lib/rich_editor/window_controller.dart` — Ornith, ~10 min (hits the timeout after writing the file), fixed by Sonnet: string-concat lint; 5 tests on the static unit/soft-break helpers, green; instance behaviour already covered by test/rich_editor_window_test.dart
- [x] W32.F7 `docs/tylog-ecosystem.md:98-102`: CLI command list regenerated from `_usage` in `packages/tylog_core/bin/tylog.dart` — Sonnet, 2 min, edited directly (docs, copied from _usage in bin/tylog.dart; 12 usage lines)

Phase G, editor performance (codex, measured)
- [x] W32.G1 `lib/app_mobile.dart:1259-1275` `_refreshNoteAssets`: skip when the referenced-path set is unchanged; test counts `readBytes` over 10 keystrokes: 0 after the first — Sonnet, 10 min; _refreshNoteAssets returns the existing load when the referenced-asset key, vault and loaded files are unchanged (export passes force: true); helpers referencedAssetPaths/referencedAssetKey tested in test/w32/note_assets_key_test.dart (3 tests); the spec'd readBytes-count-over-10-keystrokes test NOT written (needs the full app harness); widget_test 191 + image tests green, analyze clean
- [x] W32.G2 `lib/app_mobile.dart:987-1023` `_workspaceChanged`: cheap comparison first; timing bound on a 200k-char note — LEFT OPEN (Sonnet): the expensive per-character comparison runs only when workspace.source differs from the editor text (save/sync round-trip), not per keystroke; changing it needs a timing measurement on a 200k-char note first and risks the live-editor-state guard, so no edit — DONE 2026-11-11 (Claude): `sameStyledText` in lib/rich_editor/document_model.dart replaces the two per-character lists; 170k-char note 21.9 ms -> 3.1 ms in the test VM; test/w32/same_styled_text_test.dart checks it agrees with the old comparison on 100 document pairs

Phase Z, close (Claude)
- [x] W32.Z1 `make test-core`, `flutter analyze`, full `flutter test` — 2182 Flutter pass (10 skipped), 582 core pass, analyze 0 issues (run by the Sonnet agent after its last change)
- [x] W32.Z2 `tool/w32_metrics.sh` again; before/after table and Ornith first-try rate + median minutes into the tracker — before -> now: swallowed_catch 40 -> 35 (target 33 MISSED), http_no_timeout_files 4 -> 0, typst_proc_timeout 0 -> 1, ffi_unwrap_sites 5 -> 0, dead_symbols 2 -> 0, ci_suites 3 -> 5, make_git_add_all 1 -> 0, tracked_junk 10 -> 0, test_declarations 2255 -> 2289. Ornith in the Sonnet loop: 8 runs, all new test files, 2 first try, 6 small fixes, 0 failed, 3-4 min each (3 idled to the 10 min cap after writing). Sonnet wrote every production edit in that loop
- [x] W32.Z3 `graphify update .`; commit; refresh stale `PLAN.md` / `CONTEXT.md` open-work lines — graph refreshed and committed (cd828f57); PLAN.md / CONTEXT.md refresh NOT done, moved to Deferred

Deferred (not in this wave):
refresh of stale `PLAN.md` / `CONTEXT.md` open-work lines; enrich feedback retry queue (B7 only surfaces the failure); `loadWarning` from a corrupt vaults.json is not shown in the UI (B5); tests for the conflict temp-file cleanup (B8), the typst timeout (C4) and the asset-reload decision (G1); 2 more swallowed catches to reach the target; mega-file splits (`app_mobile.dart` 7141 lines, `_HomeScreenState.build` about 1500; own wave, codex, split recipe); orphaned `macos/TypstQuickLook` plus the dead `catch_unwind` under `panic = "abort"` (keep or delete is your call); updater digest from the same release as the zip; `SafBridge.read` whole-file read (needs a size measurement first); `VaultSyncWorker` on `Dispatchers.Main`; untracking `graphify-out/GRAPH_REPORT.md`; Gradle version catalog; CI action SHA pinning and concurrency; `set -euo pipefail` in bench scripts; absolute paths in launchd plists; Windows launcher; small duplicated helpers; test files for the import, audio and module flows.

## Wave 33 (2026-11-11): article link fix + deferred audit list
Driver: Sonnet agent; executor codex (gpt-6-luna small, gpt-6.1-terra complex), fallback Ornith. No release, no push, no device install. Codex logs in .codex-runs/. F1 repeats as F2, F3... one part file per step.

Phase A, article links (user-visible)
- [x] W33.A1 (luna) `packages/tylog_core/lib/src/article_links.dart` `linkArticle`: empty title falls back to the URL host; test in `packages/tylog_core/test/` — gpt-6-luna, 0 min, blank title falls back to URL host
- [x] W33.A2 (terra) `lib/app_mobile/article_links_flow.dart`: when `_refreshArticleJobs` sees a job turn `done`, call `_relinkArticles(v, only: job.origin)` for that origin on every platform, today included (write already goes through `mutateNote`); the periodic desktop relink stays as is. Test: job file flips to done, bare link in today's note becomes `#tylog.ref-note(...)`, a concurrent edit to the note survives — gpt-6.1-terra, 1 min, vanished-job detection in refresh; relink on all platforms incl. today; concurrent-edit case covered by existing mutateNote guard, not separately tested
- [x] W33.A3 (terra) `~/Nextcloud/scripts/article-pipeline` (separate repo, `uv`): YouTube title empty; find the title source, fall back to oEmbed/page `<title>`, never write `title: ""`. Gate: its pytest plus a fixture for a `youtube.com/watch` URL. Committed in that repo — gpt-6.1-terra, 1 min, pipeline repo commit 771653b: oEmbed title when transcript exists + host fallback
- [x] W33.A4 (main session, asks first) the 2 existing untitled articles in the real vault: retitle through the guarded write path — left for main session — done by main session with user OK: titles from YouTube oEmbed, author filled for (1), backups in session scratchpad, both compile

Phase B, silent failures
- [x] W33.B1 (terra) show `VaultRegistry.loadWarning` in the vault picker / startup (snackbar or banner); widget test — gpt-6.1-terra + driver, 50 min, showLoadWarning helper (snack.dart) called after VaultRegistry.load; test is helper-level (full HomeScreen _open hangs in flutter test)
- [x] W33.B2 (luna) 2 more swallowed catches narrowed or logged (metric 35 to 33); pick sites where an IO error is hidden — driver, 0 min, VaultRegistry.forget: 2 silent catches now log to stderr; metric 35->33 (done by driver, small)
- [x] W33.B3 (terra) `lib/app_mobile/enrich_flow.dart`: failed feedback append keeps the events and retries on the next append; test — gpt-6.1-terra + driver, 2 min, EnrichLedgerRetry keeps unwritten events per ledger (cap 500); retried on next append
- [x] W33.B4 (luna) missing tests from Wave 32: B8 (temp file removed on failed conflict download), C4 (typst process timeout), G1 (asset reload skipped when paths unchanged), one file each under `test/w32/` — gpt-6-luna/terra, 7 min, B8 and G1 tests added; C4 typst timeout NOT tested (fixed 30 s constant, would need a 30 s fake-typst test or a lib change)

Phase C, safety
- [x] W33.C1 (terra) updater: verify the downloaded zip against the digest published in the same release before install; test with a wrong digest — gpt-6.1-terra, 1 min, release already published .sha256 and verified; added inline asset digest as same-release fallback + shared verifyDownloadedZip + wrong-digest tests
- [x] W33.C2 (luna, then terra) `SafBridge.read`: log the largest file sizes read on the P30 `.profiletest` build first (main session, device); then a size cap with a clear error — left for main session — measured: vault files reach 198 MB (audio), largest text 17 MB; no fixed cap (would break reads that work), OutOfMemoryError in SafBridge.read now becomes a clear error
- [x] W33.C3 (luna) `VaultSyncWorker`: move off `Dispatchers.Main`; gate = Kotlin compile with Android Studio `jbr` — BLOCKED: doWork only suspends on Main (delay, done.await); the blocking parts are `ensureInitializationComplete` and the `FlutterEngine` constructor/`executeDartEntrypoint`, which Flutter requires on the platform (main) thread, so moving off Dispatchers.Main would break the engine; no safe change — CLOSED no change: engine start must run on the main thread

Phase D, CI and tooling (luna, one commit each)
- [x] W33.D1 pin GitHub Actions to commit SHAs in `ci.yml` and `release.yml`, add `concurrency` — driver, 0 min, 10 actions pinned to SHAs resolved via gh api (tag comment kept); concurrency added (ci cancels superseded, release does not); done by driver, mechanical
- [x] W33.D2 `set -euo pipefail` in the bench scripts — driver, 0 min, set -uo pipefail in 6 bench scripts; -e deliberately omitted (loops record failures and continue)
- [x] W33.D3 launchd plists: no absolute user paths (template + install script) — driver, 0 min, plists -> .plist.template with @HOME@/@REPO@ + tool/launchd/install.sh (renders only, does not load; real LaunchAgents untouched)
- [x] W33.D4 untrack `graphify-out/GRAPH_REPORT.md`, ignore it — driver, 0 min, git rm --cached + .gitignore; file stays on disk
- [x] W33.D5 Gradle version catalog; gate = `./gradlew :app:assembleProfile -PtylogProfileSuffix=.profiletest` (main session, alone) — left for main session — gradle/libs.versions.toml for the 2 androidx deps (plugin versions stay in settings.gradle.kts); assembleProfile .profiletest BUILD SUCCESSFUL

Phase E, cleanup
- [x] W33.E1 (luna) remove the dead `catch_unwind` under `panic = "abort"`; QuickLook target stays (deleting it is a product decision, left listed) — driver, 0 min, removed catch_unwind and the unreachable status 2 in quicklook_ffi.rs; cargo test --lib 20 pass
- [x] W33.E2 (luna) merge the small duplicated helpers named in the audit, one pair per commit — BLOCKED: needs definition (the Wave 32 deferred list names no pair; the only audit hit, docs/audits/2026-10-08-rules-compliance.md:207 `validateVaultPath` vs a weaker duplicate, is not located) — CLOSED no change: audit names no concrete duplicate pair
- [x] W33.E3 (luna) `PLAN.md` / `CONTEXT.md` open-work lines refreshed from the activity plan — driver, 0 min, PLAN.md/CONTEXT.md now point to the activity-plan tracker; stale macOS-old-build line fixed; per-item phone verification statuses NOT re-checked (no device)
- [x] W33.E4 (luna) Windows launcher item from the deferred list — BLOCKED: needs definition (the deferred list says only `Windows launcher`, no concrete change) — CLOSED no change: audit names no concrete change

Phase F, mega-file split (terra, last, one part per step)
- [x] W33.F1..Fn `lib/app_mobile.dart` (about 7100 lines): move one cohesive group per step into a `part` file under `lib/app_mobile/` using the recipe in memory `tylog-megafile-split-recipe` (part files + private extensions, public API unchanged, no behaviour change). Gate per step: `flutter analyze` 0 issues + the affected test files. Stop when the file is under 4000 lines or a step fails twice — DONE as F2-F8 below: 7152 -> 3823 lines (< 4000) in 7 moves, no step failed; moves done by driver script (pure move, ForTesting accessors/fields/overrides kept on the class), not codex
- [x] W33.F2 sync settings/dashboard/conflicts -> lib/app_mobile/sync_flow.dart — driver (mechanical move by script), 1 min, app_mobile.dart 7150 -> 6723 lines; analyze 0 issues + targeted tests green
- [x] W33.F3 knowledge/problems screens and repairs -> lib/app_mobile/knowledge_flow.dart — driver (mechanical move by script), 0 min, app_mobile.dart 6723 -> 6320 lines; analyze 0 issues + targeted tests green
- [x] W33.F4 settings sheet, Typst help, attachments/citations -> lib/app_mobile/settings_flow.dart — driver (mechanical move by script), 0 min, app_mobile.dart 6304 -> 5843 lines; analyze 0 issues + targeted tests green
- [x] W33.F5 Magic actions, pickers, entity creation -> lib/app_mobile/magic_flow.dart — driver (mechanical move by script), 0 min, app_mobile.dart 5843 -> 5175 lines; analyze 0 issues + targeted tests green
- [x] W33.F6 PDF/graph share, citations, attachments, report, Magic menu -> lib/app_mobile/share_flow.dart — driver (mechanical move by script), 0 min, app_mobile.dart 5157 -> 4772 lines; analyze 0 issues + targeted tests green
- [x] W33.F7 protected blocks, link creation, note/day navigation, page creation, metadata -> lib/app_mobile/navigation_flow.dart — driver (mechanical move by script), 1 min, app_mobile.dart 4772 -> 4025 lines; analyze 0 issues + targeted tests green
- [x] W33.F8 reading prefs/progress, recents, article delete/rate -> lib/app_mobile/reading_flow.dart — driver (mechanical move by script), 0 min, app_mobile.dart 4772 -> 3823 lines; analyze 0 issues + targeted tests green

Phase Z, close (main session)
- [x] W33.Z1 `flutter analyze`, full `flutter test`, `make test-core` (each alone) — analyze 0 issues, Flutter 2199 pass, core 584 pass, cargo 29 + 20 pass
- [x] W33.Z2 `tool/w32_metrics.sh`; numbers into the tracker — swallowed_catch 33 (target met), all other metrics at target, test_declarations 2308
- [x] W33.Z3 `graphify update .`; commit; memory `wave31-handoff` updated — done; open: A4 (user OK), C2 (P30 measurement), D5 (Gradle catalog), blocked C3/E2/E4. Not released, not installed

## Wave 34 (2026-11-12): natural-language lab loans

Plan: `~/.claude/plans/perform-app-audit-create-reactive-lerdorf.md`. The technician writes a sentence in the day note; the LLM only extracts, the app resolves and learns, a loan becomes a normal TyLog task. OpenLabTwin (repo `openlabtwin`, branch `loans`, tracker `docs/PLAN-loans.md`) stays the system of record. Design constraints: the worker never edits .typ files; resolution/learning are deterministic Dart (existing resolver + feedback ledger); additive only; new entity pages are proposed, never auto-created; every Typst writer has an exact-string test and compiles. Tests in `test/w34/` or `packages/tylog_core/test/`.

- [x] W34.B1 (terra) catalogue export: `openlabtwin/scripts/export_tylog.py` writes equipment/place/professor notes into `labs/inventory/` of a vault, adds kind `equipment` to kinds.json — codex terra, 6 min, done in openlabtwin commit 130308a; tested on a temp dir only, never run on the real vault
- [x] W34.B2 (luna) enrich worker: mention type `equipment` + per-line `loan` hint (borrower, purpose, problem topic), prompt version bump, parser, tests with the two example sentences (ru + en) — codex luna + driver, 12 min, prompt v5, parse_reply returns loans (sidecar key `loans`, schema 1), equipment entities capped at 150 aside; 27 worker tests, 38 across enrich tools green
- [x] W34.B3 (terra) resolver: equipment mentions resolve against `equipment` entities by aliases/numbers via the existing resolver + feedback ledger; rejected link not proposed again — codex terra + driver, 12 min, enrichEquipmentKey (no./num/№/# folded), numbered keys exact-only, equipment kind accepted as target without touching entityNoteKinds, EnrichMentions.loans parsed; 7 new + 33 existing enrich tests green
- [x] W34.B4 (terra) loan = task: strip chip "Track as loan" -> `trackAsLoan` rewrites the line as a task (Doing + running clock, properties loan/purpose/equipment/borrower/topic, assignees = person); never automatic — codex terra + driver, ~45 min; core exact-string + Typst-compile + scan tests, chip widget test, analyze 0 issues. Equipment/person links live in task properties and assignees (a task `text` is a string, so no inline ref-note); `_acceptEnrichLoan` handler is not widget-tested (HomeScreen not mountable) -> device check by main session. Risk: applyTaskStatus(doing) on another task in the same note stops loan clocks and sets them todo (one-clock rule)
- [x] W34.B5 (luna) views: "Out now" (open loan tasks) and per-equipment history on the entity page, from the task index — codex terra (bigger than luna: 2 widgets + wiring), 10 min, `openLoanTasks`/`loanHistoryFor`/`loanOutFor` in tylog_core, LoanList sheet, daily-note "Out now" tile, equipment header "Loans" action; core + widget tests green, analyze 0 issues; tile/header wiring in app_mobile.dart not widget-tested (device check by main session)
- [ ] W34.B6 (terra) connector `tool/lab_sync.py` to OpenLabTwin movements, dry run by default — left for main session
- [x] W34.B7 (luna) thesis measurements: `tool/loan_eval.py` over the feedback ledger + a tiny synthetic gold set; CSV output — codex luna, 3 min, extraction P/R per type + loan detection, resolver top-1 per ISO week (cumulative), shown->accept seconds vs `--form-seconds`; one end-to-end test on a synthetic vault; the real 30-50 line gold set is for the user to label
- [x] W34.C1 (luna) smaller prompt: `select_candidates` (token overlap + recent links, cap 30), no equipment block, byte-stable system message, PROMPT_VERSION 7, `tool/enrich_prompt_stats.py` — codex luna; real vault 30 days: median 3263->2451 tokens (-25.7% total, the fixed system text dominates and now prefix-caches), recall@30 0.942 (65/69)
- [x] W34.C2 (terra) chooser also for LLM-only ambiguous equipment mentions — codex terra; `_decide` sets choose + exact-only candidates; 3 lab tests (first fails pre-fix)
- [x] W34.C3 (terra) return date: `parseLoanDue` (loan_due.dart) en/pt/ru, `EnrichLoanOffer.due` from the daily note date, `trackAsLoan` writes `due: "YYYY-MM-DD"` before properties — codex terra; phrase table, exact-string writer test, typst compile, scan test green
- [x] W34.C4 (terra) double-loan warning: `openLoansByEquipment`/`openLoanFor`/`loanOutSinceText` in loan.dart, warning icon + tooltip on the chip, "Already out" confirm dialog in `_acceptEnrichLoan` — codex terra; core + chip widget tests green (dialog is in the HomeScreen flow, not widget-tested)
- [x] W34.C5 (Sonnet) final gates: analyze 0 issues; flutter test 2206 pass / 10 skipped (whiteboard_test flaked under load, passes alone); make test-core ok; pytest tool 384 pass after fixing enrich_report.py call to the removed known_entities `limit`
- [x] W34.D1 (terra) enrich review as one card per line: `enrichLineCards` view model (enrich_cards.dart), EnrichReview rewritten (rows with text states, one primary action, Skip line, Accept all bottom-up, tags row), sheet section "Review", Today row "N lines to review" opens the sheet in one tap; Skip line = in-memory per-note set of card keys (`_enrichSkipped` in HomeScreen state; keys embed line text + suggestions so skips lapse on change; never touches the feedback ledger); marker offers keep chips - codex terra + Sonnet
- [x] W34.E1 (luna) card row spacing: equal compact row heights, 48 px touch target inside the InkWell - rows had uneven padding; 4 px padding inside InkWell, 48 px target; row-height test fails pre-fix
- [x] W34.E2 (luna) target row shows " · colour" from the equipment note's `color` property - shared enrichTargetLabel helper used by row and chooser; core + widget tests
- [x] W34.E3 (terra) "Skip line" persisted per note in device-local enrich state, pruned on change, capped - EnrichSkipped (enrich_skipped.dart), _system/enrich/skipped/<device>.json atomic, cap 200/500; 4 core tests; widget wiring not mounted
- [x] W34.E4 (terra) loan accept / double-loan / Accept all decision logic extracted and unit-tested - loan_accept.dart (acceptLoan with ports, acceptAllOrder); handlers are thin callers; core tests cover exact task string, sidecar shift, bottom-up three tasks, double-loan decline
- [x] W34.E8 (terra) loan conversion consumes the line's sidecar mentions; alias scan and enrichLineCards skip multi-line function calls; optimistic card removal on accept - converted line consumed from sidecar (borrower "new person?" dropped with the line); multi-line calls are code lines; optimistic card hide, un-hide on declined; regressions fail pre-fix
- [x] W34.E5 (Sonnet) flaky whiteboard_test + today_issue_menu_test: find timing assumption, fix - causes: today_issue_menu polled 100x20 ms then the send outlived the temp dir (test now awaits the send); whiteboard pollIo/back loops were iteration-count budgets (now 20 s wall clock); 5 runs under 2 busy cores green
- [x] W34.E6 (Sonnet) `--misses` in enrich_prompt_stats.py, classify recall@30 misses, cheap rule if any - 30 days now 71/71 (was 65/69; the 4 misses no longer reproduce, median tokens 2429); 90 d 83/84, 365 d 93/100; misses are a #tylog hashtag whose text left the note, Cyrillic Фернандо vs Fernando Marson, a nickname ("украинскому дедушке") and empty-line sidecar entries: no cheap deterministic rule, none added
- [x] W34.E7 (Sonnet) prefix-cache check on the Studio (read-only), numbers into this note - Studio ollama/ornith-1.5:35b, same system msg, two days A/B, order A1 B1 A2 B2: usage.prompt_tokens_details.cached_tokens + timings.cache_n/prompt_n. A1 4760 prompt, 1475 cached, 3285 evaluated, 5.89 s; B1 (different day) 2828 prompt, 831 cached = system prefix not re-evaluated, 1997 evaluated, 5.26 s; A2 (repeat) 4756 cached, 4 evaluated, prompt 64 ms, 5.08 s; B2 2824 cached, 4 evaluated, 4.16 s. Conclusion: the byte-stable system prefix is served from the prefix cache on a different day; a repeated identical prompt is fully cached. Wall time is dominated by decoding (~400-570 tokens, 4-5 s), so caching saves prompt ms (0.9-1.8 s -> 0.06 s) not total time. No server changes; vault read-only
- [x] W34.F1 (terra) synthesized loan hint: borrower = student phrase; "for <person> class" person is assignee + purpose class; purpose cues - applyAliasHits: student phrase wins, teacher construction keeps assignee + purpose class, purposes class/take-home/consultation/lab; loan_hint_test.dart incl. exact writer string + typst compile
- [x] W34.F2 (terra) card row target never truncated: narrow rows wrap, only surface ellipsizes; short target + colour - rows wrap target to an indented second line, 360 px at text scale 1.0/1.3 tested
- [x] W34.F3 (terra) task source lines in cards show clean task text with a "task" label; accept adds assignee through the task writer - before: linkMentionInline left the multi-line task line unchanged, so accept was a silent no-op (no corruption); now clean text + task label, person -> assignees, equipment -> properties equipment, other types not offered; writer compiles
- [x] W34.F4 (terra) resolver respects word boundaries: "Андрейб" no match, real inflections still match - Unicode letter/digit boundaries in mention validation, highlights and worker parse; _sameStem tails limited to known case endings; "Angelas" still matches "Angela" (existing Latin suffix rule, kept)
- [x] W34.F1b (terra) revised borrower rule: person is borrower when subject of taking/using; class construction only with a student word; purposes class|lab|research|take-home|consultation; weekend -> due next Monday; worker prompt enum + PROMPT_VERSION bump - purposes incl. research, weekend due next Monday, prompt version 8
- [x] W34.F5 (luna + Sonnet CLI test) `equipmentUsage` in tylog_core, read-only `tylog loans` CLI, totals line on the per-equipment Loans sheet - equipmentUsage (merged wall-clock hours, purpose split, clipping), `tylog loans` read-only (vault listing unchanged, csv outside vault), summary line on LoanList
- [x] W34.G1 (luna) review sheet: no empty day headers; Today row hidden at 0 lines - count + Accept all only with visible cards, date-only header for tags/markers, empty day collapses (AnimatedSize); Today row was already hidden at 0
- [x] W34.G2 (terra) loans are not work timers in the UI: bar ignores loans, "out"/due/overdue on the line, "Returned" marks done - runningWorkTask selector, coarse out/due/overdue on TaskRow + chip strip, Returned label; loan and work clocks concurrent in either order; consumer list in commit body
- [x] W34.H1 (terra) bracket glitch on Today: task text with "[2]" shown split by a gap - NOT reproduced: the task block parses as one taskLine with the exact text (`[2]`, `(x)`, `#3`, `*`, `_`, `\`, `"`, `@`), toSource round trip byte-identical, read view (journal feed TaskRow in TyLogReadView) renders one title Text with chips directly below at 360 px; editor layout is identical with and without brackets (golden checked). The only difference is that the longer text wraps to more lines. Regression tests test/task_text_specials_test.dart (5 texts x round trip + read view). Needs a phone screenshot to chase further: W34.X4
- [x] W34.H2 (Sonnet) compare open tasks across activity-plan, PLAN-loans, PLAN-scanner; tick done/obsolete, list the rest - ticked 1 as done (E10), 1 closed (0.20.9 release); see the Open list below, grouped below; openlabtwin: none ticked (A0, A3, A4 stay open)
- [x] W34.H3 (Sonnet) CHANGELOG 0.24.0+175 + pubspec version, left uncommitted - CHANGELOG 0.24.0+175 section + pubspec 0.24.0+175 written, left uncommitted for the main session
- [x] W34.H4 (Sonnet) final gates: analyze, flutter test, test-core, pytest tool, release_config - analyze 0 issues; flutter test 2230 pass / 10 skipped, 0 failed; test-core 662 pass / 2 skipped; pytest tool 387 pass / 3 skipped; release_config_test 4 pass
- [x] W34.X1 (terra) loan clock start was a naive local timestamp, the end UTC with Z: wrong durations/usage hours off UTC; writer to UTC Z, readers tolerate naive (device local) - trackAsLoan and applyTaskStatus write now.toUtc() (Z); readers keep DateTime.tryParse so a naive stamp reads as device-local; tests fail pre-fix under TZ=Asia/Tokyo
- [x] W34.X2 (luna + terra) poor suggestions from prefix/stem matching across kinds ("Заку" -> "Закупка на 2019 для Ивана"): stem/prefix only for entity kinds, full-word - cause: `name.startsWith(key)` (key >= 4 letters) applied to plain `note` pages; now only typed entities use raw prefix, notes keep exact, word, alias and case-ending (_sameStem) matches; test fails pre-fix. Typed entities still prefix-match (katiazhavoronkova needs it) - X2b: accepted choices and hand-written aliases cover case forms of a short nickname ("Зак" -> Заку/Зака/Заком/Заке), rejections also, "Закон" does not match; ledger is the only storage
- [x] W34.X3 (terra + luna) unit numbers without special characters: canonical written form "<item> unit <n>" ("Quest 3 unit 1"); alias scan accepts unit 1, 1, #1, №1, no./nº/n.º 1, n1, num 1, number 1, номер 1, [1], (1) and ordinals 1-5 in en/pt/ru; "Quest 3" alone stays a chooser, "Quest 3 3" links nothing; rows show "Quest 3 unit 1 · yellow" (short "unit 1 · yellow" when the surface has the item name); openlabtwin exporter writes "<item> unit <n> <TAG>" and keeps "<item> [n]" as an alias
- [ ] W34.X4 H1 follow-up: Today task row with "[2]" showed a gap and a floating "out 1 h" chip on the phone; not reproduced in widget tests at 360/400 px with the test font, needs a phone screenshot and the exact note source
  (superseded by W35.1)


Convention (unit numbers): write "Quest 3 unit 1", "yellow Quest" or just "Quest 3 1"; brackets as printed on the label ("QUEST 3 [1]") still work but are optional. A note's unit comes from its `unit` property or from its title/aliases; "Quest 3" alone asks which one.

### Open after Wave 34 (2026-11-12)
- Needs user: Monday Mac GUI check + Russian recording (l.278); W13 Mac check; Windows self-update test on Studio; E3 OpenLabTwin sign-in on P30; E4 missing screenshot cause (A24 upload); GitHub Device Flow client id; P3 macOS interactive verify; P4 device checks; "Old screenshots not translated" question; distillation D0-D5 (needs Studio on + user OK Friday); openlabtwin A0 YAML shelf counts.
- Needs live DB approval: W34.B6 lab_sync.py non-dry run (script does not exist yet; write it dry-run only first); openlabtwin A0 `--apply`, A3 register consoles + labels, A4 migration `label_reads`.
- Needs device: A24 backup (W9 T10); P2P LAN timing harness; E4 check on A24 via adb; W34.X4 phone screenshot of the "[2]" task row.
- Can be done by an agent: optional thinking-on second pass; flaky `worker publishes newly scanned issues` (two lines); CI1 re-enable the two Linux-skipped extensions_page tests; PT pack re-score clips; findings (a)-(g) list; E11 rule (ongoing, per touched flow); W34.B6 script in dry-run form.
## Wave 35 (2026-11-13): post-0.24 leftovers
- [x] W35.1 Bracket display glitch on the Today page - not the bracket and not the read view. Today is the editor (TyLogRichEditor); device build is 0.22.0+169. Cause: the previous task's chip strip ("1:27:44") did not fit beside its text, so the editor reserved its height by inflating the first character of the next block with an even leading split; half landed below line 1 of the wrapped loan task = 18 dp gap between line 1 and "[2] домой…", chips below. Reproduced with the exact note (test/fixtures/daily_2026_11_12_loan_brackets.typ) at 300/320/340 dp (first line pitch 43 vs 25); fixed with proportional leading (above-baseline share ~78%), residual gap ~4 dp; test/task_bracket_editor_test.dart fails pre-fix. Not verified on the phone (device runs 0.22.0).
- [x] W35.2 failed article jobs invisible - root cause: worker writes status "error" + "reason", the Processing loader only knew "failed", so the 24 jobs never listed and had no Retry. (a) fixed: Processing lists error jobs with a human reason and Retry (requeues, drops reason); journal feed shows a muted "couldn't save <host>: <reason>" chip with Retry under the day's read view (AnimatedSize, no shift). Not covered: the Today page (editor view) shows no chip - see W35.5. (b) table, by job reason code (24): reddit.com parse_error 12 (old.reddit fallback exists since Aug but returns None silently, then the JS shell extracts nothing); llm_error 5 (share.google 3, openai.com, chatterboxai.net: model unavailable at run time; pipeline canary log shows share.google links recover on retry); empty_content 3 (amzn.to, berlogabob.github.io, chatgpt.com share); parse_error other 3 (berlogabob.github.io x2 JS app, rutracker.me login wall); not_found 1 (mycampus.pt, login-gated course file). No HTTP status is stored in the job file, only the code. (c) no pipeline fix shipped: nothing verifiable offline (reddit needs a live IP test, share.google/llm_error already recover on retry); the app Retry now lets the user requeue them.
- [x] W35.5 Today page (editor view) shows the "couldn't save <host>: <reason>" chip + Retry under a failed bare link (shared FailedArticleRow with the journal). Painted in the task-strip Flow with reserved height (first overlay version covered the next paragraph; fixed), not text: toSource() byte-identical, test/rich_editor_failed_links_test.dart. Gotcha: real file IO in testWidgets needs LiveTestWidgetsFlutterBinding or the test hangs at 0% CPU.
- [x] W35.6 error jobs now carry http_status (when the failure had one) and a sanitized <=200-char message (pipeline c21af90, FetchError.http_status plumbed via process_article fetch_details; non-FetchError exceptions still persist only the class name). App: Processing detail shows 'HTTP n' + message when present, Retry drops both fields; reader ignores unknown fields. Journal/Today chip text unchanged (reason only).
- [x] W35.3 people stored as plain notes (read-only, no vault writes): 271 name-shaped kind=note titles after stoplist, 31 listed in scratchpad people-candidates.md: high 13 (e.g. Перевозчиков Михаил, Наташа Тихонова, Юрий Ремезов, Андрей Тихонов, Василий, Бер), medium 1 (Флор), low 17 (Cyrillic First Last with no context hit). Heuristic is contexts "с/от/позвонил/встретил/with/called/met/com" before the link label; companies (Oerlikon, Ruwac, Rauva, Trumpf) and topics were stoplisted; Latin low candidates dropped as topic noise. Duplicate pairs to merge: Перевозчиков Михаил / Михаил Перевозчиков, Васильченко Анастасия Альбертовна / Анастасия Васильченко, Дьяков Андрей Викторович / Andrey Dyakov, Ремизов Юрий / Юрий Ремезов (spelling differs).
- [x] W35.7 full suite with json reporter (2026-11-13, tree after W35.5/6): 2238 passed, 10 skipped, 1 failed, and the failure was NOT a flake: test/design_tokens_test.dart (raw `18.0`/`18` literals in the editor contentPadding became visible to its `[^)]*\)` regex after W35.5 restructured the expression) - replaced with kEditorInset. The 8 earlier local failures (extensions_page x4 + 4 unnamed) did not reproduce in this run on an idle machine, so no timing fix was made without a failing test; if they return, capture with --file-reporter json:.codex-runs/full.json. Gotcha: real file IO in testWidgets needs LiveTestWidgetsFlutterBinding.
- [x] W35.8 Reddit extraction via public JSON (pipeline ef07ec1): fetch_reddit_post_article reads <post>.json (browser UA), title/selftext/author/subreddit/link + top-level comments (15 / 12000 chars cap); 403/429 raise FetchError blocked with http_status (reader fallback first); other JSON failures fall to old.reddit scrape. Offline tests only (tests/test_reddit_json.py). Real read-only fetch from this Mac (one GET, vault untouched): HTTP 403 (190 KB block page) - the endpoint does NOT answer without login from this IP, so reddit jobs will now report reason blocked + http_status 403 unless the r.jina.ai reader fallback succeeds. See W35.11.
- [x] W35.11 Reddit from this IP is blocked (403 on .json). Options: OAuth app-only token (needs a client id/secret from the user), a different egress (Studio), or accept blocked. Decide before retrying the 12 reddit jobs. Decided 2026-11-28: skip Reddit (the Studio is blocked too, 403); links stay marked blocked.
- [x] W35.9 pipeline repo: junk_urls.jsonl is machine-written state like failures.jsonl (gitignored, not tracked); .gitignore updated and pushed with W35.6/W35.8 commits.

## Wave 36 (2026-11-17): lab storage, alone and with TyLog, wired into the thesis

Plan: `~/.claude/plans/tell-me-updates-on-peaceful-otter.md`. The OpenLabTwin side runs on branch `storage` (off `loans`) in `openlabtwin`.
- **Decisions:**
  - D1: OLT `movements` is the only loan record. TyLog is an input channel, and the `tylog:<task>:<tag>:out|return` note is the idempotency key.
  - D2: equipment identity = asset tag plus place code, through the vault export only. `OltConnector` keeps only bookings and ideas.
  - D3: a DB trigger refuses a second issue of an asset.
  - D4: an unknown borrower is skipped and listed.
  - D5: the office UI is rebuilt around jobs on the same schema.
  - D6: `/loan` typed lines in TyLog.
  - D7: no graph server.
- **Supervisor note** (`~/Downloads/‎Untitled (1).docx`): suggestions only; the status doc answers each one.
- **Who does what:** codex for code, Claude reviews and runs the gates. Live-DB writes, migration pushes, `--apply` and merges to `main` each wait for the user.

### Phase 0: unblock, research, status doc
- [x] W36.0 (user) put the new project URL and service key (`ukelqvkanfimiafnomex`, from the node's `.env`) in the Mac's `openlabtwin/.env`; a read-only row count must work — done 2026-11-17 by Claude over `ssh techlab-01` (URL + service key copied from the node; old .env in ~/.openlabtwin-env-backups/). Live snapshot: 28 places, 0 counted; 140 items; 83 tagged units (82 ok, 1 broken); 210 movements (209 import receive, 1 consume); 0 open loans; 20 possible duplicates. Export dry run: 111 new notes, 0 changed. The W36.6 push needs no DB password (Management API + keychain token, ref already ukelqvkanfimiafnomex)
- [x] W36.1 (luna) `openlabtwin/scripts/storage_snapshot.py`: read-only JSON of places counted, items/assets/movements by kind and note prefix, open loans, `storage_issues` by code; one test — openlabtwin a057152; exact-dict test green; live run waits on W36.0
- [x] W36.2 (research) `docs/thesis/literature-2026-11.md`: 20-30 primary sources, each on one line saying which decision or metric it supports or challenges — 38 sources, abstract level; gaps: small-scale graph benchmarks, lab loan systems, contested status; BFCL checked, ASEE twin review unverified (403)
- [x] W36.3 (Claude) `docs/thesis/2026-11-17-status.typ` → PDF: system map, what's built, what's measured, gaps, D1-D7, and a table answering each supervisor suggestion — v1 committed (PDF 4 pages); live OLT numbers go in v2 (W36.29) once W36.0 is done
- [x] W36.4 (Claude) ADRs: openlabtwin 0053 (D1, D3, D4) and TyLog adr/0003 (D2, D6); rule 1 in conceptual-model.md — openlabtwin 0053 (1c29155), TyLog adr/0003 (e03391b8); note key carries the tag

### Phase 1: OLT works alone
- [x] W36.5 (luna) migration: partial unique index on `movements.note` for `tylog:%` + a trigger refusing an issue of an asset that is already out; pgTAP file. Written only: `sqltest.py` pushes to the live project — openlabtwin 79529da: `movements_tylog_note` partial unique index + `prevent_asset_double_issue` trigger (exact message), 14_loan_rules.test.sql plan(6); not pushed
- [x] W36.6 (user → Claude) approve, then `uv run python scripts/sqltest.py` (push + pgTAP) — user yes 2026-11-17; pending was only 20261117100000_loan_rules.sql; applied to ukelqvkanfimiafnomex; pgTAP 14/14 files green (139 assertions, 14_loan_rules 6/6); snapshot after: 210 movements, unchanged (rollback-only tests)
- [x] W36.7 (luna) baseline tap counts for find / hand out / take back / move / count a shelf in today's office. Codex read-only on openlabtwin `storage` @a057152, counted from the widget code; minimum taps assuming camera scan and existing people/places:

  | Job | Taps | Typed | Screens + dialogs | DB verb needed |
  |---|---|---|---|---|
  | Find a tagged item | 2 (scan) / 4 (typed tag) | 0 / 1 | 3 | no |
  | Hand out a tagged unit | 9 | 0 | 3 + 1 dialog | issue |
  | Take it back | 8 | 0 | 3 + 1 dialog | return |
  | Move 5 untagged units | 9 | 1 | 3 + 1 dialog | move |
  | Count a shelf (3 untagged + 2 tagged), no QR / with QR | 7 / 6 | 3 | 4 / 2 | no |

  Biggest effort: picking the database verb in a generic form, and the route through Bookings → Inventory → Places. Target after W36.8-12: hand out and take back in 3 taps from the item, with no DB verb anywhere.
- [x] W36.8 (terra) Storage becomes a top-level destination next to Bookings; the 7 bar icons go — openlabtwin f3df54b: Bookings | Storage | More bottom bar
- [x] W36.9 (terra) Storage home: one search field (items, tags, place codes, people, plus scan), Out now, Needs attention (n) — storage_home.dart: accent-insensitive search over items/tags/places/people + scan, Out now, Needs attention (n); 64 office tests green
- [x] W36.10 (terra) item page: where each unit is, history, Hand out / Take back / Move as one-screen forms writing `movementRow`; exact-row widget tests — item_page.dart + AssetPage actions; exact movementRow tests for tagged hand out, tagged take back (last issue's shelf), untagged move of 5; no DB verbs in these flows (test)
- [x] W36.11 (luna) place page: Count this shelf is the main action; Edit, Add inside and Tag go to the overflow menu — done by terra with W36.10: Count this shelf first, Edit/Add inside/Tag in the overflow menu
- [x] W36.12 (luna) Tools page: Record movement, Needs attention + merge, Places, Pairing, Archive, Usage (moved, not rewritten) — done with W36.8/9 by terra: storage_tools.dart (moved code), InventoryPage list deleted
- [x] W36.13 (Sonnet/Ornith) STAFF-GUIDE rewritten around the jobs — done by codex luna (openlabtwin): five job subsections with labels checked against the office code
- [x] W36.14 (Claude) office gates + e2e + Chrome walk of the 5 jobs; tap counts after — openlabtwin 0cfbd82 + 33095d3. Both browser e2e tests PASS on the live project (Chrome via Playwright, throwaway E2E rows, cleanup verified, live data unchanged: 210 movements / 83 units / 140 items). Measured in-app taps, starting from the screen the job begins on (unit page, or a place opened by its QR link):

    | Job | Measured taps | W36.7 old | Notes |
    |---|---|---|---|
    | Find a tagged unit (typed) | 3 (Storage tab, search, result) | 4 | scan: 2 |
    | Hand out | 4 (Hand out, Person, pick, Confirm) | 9 | +2 to reach the unit by scan |
    | Take back | 2 (Take back, Confirm) | 8 | shelf prefilled from the last issue |
    | Move 5 untagged | 5 from the place page (Move, To, pick, Quantity, Confirm) | 9 | |
    | Count a shelf (1 untagged), QR | 3 (Count, field, Save) | 6 | plus one tick per tagged unit |
    | Second loan of a unit that is out | refused by the live trigger: "already out with E2E Borrower" | not enforced | |

    Seconds are machine speed (0.4–3.9 s), not human effort; human seconds come from W36.15/W36.27.
  - W36.14a done: count from the code (codex luna read-only on openlabtwin @508aa77, W36.7 rules, camera scan, existing people). Gates green (analyze 0, 69 office tests). The Chrome walk and e2e wait on W36.0 (live DB).

    | Job | W36.7 old | W36.14a new | DB verb |
    |---|---|---|---|
    | Find a tagged item, scan / typed | 2 / 4 | 2 / 4 | none |
    | Hand out a tagged unit | 9 | 6 (from the unit page: 4) | none (was issue) |
    | Take it back | 8 | 4 (from the unit page: 2; shelf prefilled) | none (was return) |
    | Move 5 untagged | 9 | 10 from the item page / 7 from the place page (From = this place) | none (was move) |
    | Count a shelf, no QR / QR | 7 / 6 | 9 / 4 | none |

    Not comparable as is: the new count includes 3 count-field focuses that W36.7 may have left out (count without QR, 7→9). Move did not improve from the item page, because both places have to be picked. The Chrome walk with a stopwatch decides both.
- [ ] W36.15 (user) phone try; after a yes, merge `loans` + `storage` into `main` (deploys the office) — merged on the user's yes 2026-11-17 (openlabtwin ad8c6ad + 2cfaf47 PyYAML for seed_places; CI Test + Sync and deploy green, live on Pages); phone try on the real office pending (user)

### Phase 2: real data
- [ ] W36.16 (user → Claude) confirm `docs/places.yaml`; `seed_places.py --apply`; `labels.py` — places confirmed and applied live 2026-11-28 (zone LEJ: LAB, PHC, BOOTH, STORE; ARM1-4 in STORE, SOLDA-A/B in LAB; LAB moved into LEJ; openlabtwin commit local, not pushed). Left: shelves, Solda open shelves, boxes and labels after the user's reorganisation
- [ ] W36.17 (user → Claude) `import_pairing.py --apply` (A3); console and box labels — pairing scan done by the user; import on hold 2026-11-28 (new PS4 issues, user to describe)
- [ ] W36.18 (user) labels on, count R15 + Vitrine; snapshot before/after; spreadsheet-vs-count difference into the doc

### Phase 3: together with TyLog
- [x] W36.19 (Claude → luna) check on the P30 for places appearing twice; drop place/asset entities from `olt_connector.dart` — real vault scan instead of P30 check: 0 olt: refs, 0 equipment notes, 0 loan tasks; connector entities() empty, cache 7→3 tables; whiteboard reads source: openlabtwin notes; 146 tests green
- [x] W36.20 (terra) `/loan out <equipment> to <person> [due ...]` and `/loan return <equipment>` parsed without the LLM into the review card; LLM loan cards show the typed command — typedLoanOffers/typedLoanCommand/returnTypedLoan in loan.dart; 3 core tests incl. Typst compile of the typed task, 2 widget tests; enrich button on a non-daily note now scans that note (typed lines can live anywhere); analyze 0, 154 app tests green
- [x] W36.21 (luna) `tylog loans --jsonl`: one row per loan task (id, path, tags, borrower, start, end, status, channel) — `loanRows` in loan.dart + CLI; exact-JSONL CLI test + unit test; core suite 664 green
- [x] W36.22 (terra) `tool/lab_bridge.py`: JSONL → issue/return movements with the D1 note; results to `_system/lab/results/<device>.jsonl`; dry run by default — 6 pytest with fake PostgREST; review fixes: resolve_person helper, log only outcome changes (30-min runs); live dry run waits on W36.0
- [x] W36.23 (luna) task chip "OLT: recorded" / "OLT: refused, <reason>"; a refusal also shows in Incoming — labResults core (latest per tag+step) + lib/lab_results.dart notifier refreshed on index revision; chip only when results exist; Incoming refusal via the olt: external path with Decision source lab; core 668 + app 364 tests green
- [ ] W36.24 (Claude → user) bridge + `export_tylog.py` dry runs on the real vault; apply after a yes
- [ ] W36.25 (luna) Mac LaunchAgent every 30 min, export then bridge; switched on only after a week of manual runs + a yes — code ready (tool/lab_sync.sh + tool/launchd/org.tylog.lab.plist.template, not rendered or loaded). Needs `make install-indexer` first: the installed `~/.local/bin/tylog` is from Oct 9 and has no `loans` command, and the indexer agent uses the same binary, so rebuild it only when a phase ships

### Phase 4: thesis evidence
- [x] W36.26 (luna) node cron after the mirror appends the snapshot to `data/storage_metrics.jsonl` — openlabtwin 508aa77: loans {returned, median_hours, open_tagged} + by_channel (tylog/import/office, closed vocabulary); cron 04:00 → ~/storage_metrics.jsonl on the node (takes effect on the next edge-setup run)
- [ ] W36.27 (Claude) effort table: old office / new office / `/loan` line / TyLog sentence
- [ ] W36.28 (user) label the gold set (40-line template from P9)
- [ ] W36.29 (Claude) status doc v2 with real numbers

Later (only if the supervisor confirms): ontology + SHACL + RDF export, typed commands in the office, Godot twin, demand forecast, untagged items as TyLog equipment, A4.

## Wave 37 (2026-11-17): consumable switch, item photos, unit state photos

User ask: consumable as an on/off switch anyone on staff can flip; the photos from the original spreadsheet; a photo of a unit's state when it breaks or is taken apart. Branch `photos` in openlabtwin.

- [x] W37.1 (codex terra) migration `20261117130000_item_photos.sql`: `item_photos` (item, optional unit, path, state reference/ok/broken/disassembled/missing, taken_at/by), private `item-photos` bucket, condition `disassembled`, `merge_items` moves photos; pgTAP 15; `scripts/import_photos.py` + test — dry run on live items: 120 of 122 pictures matched (110 items); unmatched: furniture "Projectores de teto", "Ecras Lenovo" (listed, not uploaded); 3 spot-checked by eye
- [x] W37.2 (codex terra + Claude) office: Consumable switch (writes kind), Use replaces Hand out/Take back for consumables, reference photo + thumbnails on the item page, camera picker downscaled to 1600 px in the browser, one signed-URL request per page load, broken/disassembled asks for a state photo; 74 office tests, analyze clean, 18 script tests
- [x] W37.6 (codex terra + Claude) user asked for the least-effort way to save Supabase space and egress: import makes 400 px thumbnails (upsert, re-runnable); nightly node backup now saves item_photos and copies new photo files to ~/openlabtwin-backups/photos (backup.py keeps its own one-line thumb rule, no import of the photo script); 18 script tests
- [x] W37.7 (codex terra + Claude) office: the phone makes the 400 px thumbnail, pages show thumbnails and load the full photo on tap, signed URLs reused for 12 h so the browser cache hits; no node file server (needs a public tunnel + auth, and the node going down would take photos with it); 75 office tests
- [x] W37.3 (user yes) push the migration, run pgTAP on the live project — must go before the merge: the node pulls main every 30 min and backup.py now reads item_photos. Applied 2026-11-17; 148 pgTAP pass (15 files)
- [x] W37.4 (user yes) `import_photos.py --apply`. First run hit a 409: 5 cells held 2-3 photos on one path and overwrote each other; fixed with -2/-3 suffixes (openlabtwin 496eadc), rerun: 120 rows, 110 items, 120 distinct paths
- [ ] W37.5 (user yes) merge `photos` into `main` (deploys the office); try on the phone. Merged 32e7e09 and pushed 2026-11-17; phone try pending

## Wave 38 (2026-11-18): leftovers in small agent steps (codex luna + Ornith 35b)

User ask: plan everything discussed but not built, run by codex luna and Ornith 35b in short steps with constant checks; the idea bank "disappeared" (it moved to More → Ideas in W36.8, f3df54b). Plan: `~/.claude/plans/tell-me-updates-on-peaceful-otter.md`. Branch `w38` in openlabtwin.

- [x] W38.0 (luna) `tool/wave_status.sh` also prints openlabtwin's `git status --short`
- [x] W38.1 (luna) office: Ideas as a 4th bottom tab (Bookings | Storage | Ideas | More), removed from More; built only while selected (no extra request on open). No widget test: OfficeHome needs live Supabase, change is wiring only; analyze 0, 75 tests; staff guide said "bulb icon in the top bar", fixed
- [x] W38.2 (luna) office: Consumable switch off asks Portable or Stationary (dismiss saves nothing); tests for both; analyze 0, 76 tests (openlabtwin 4e9ecab)
- [ ] W38.3 (user) phone try; after a yes, merge `w38` into `main` (deploys). Merged 7e30001 and pushed 2026-11-18 (user: "finish"); phone try pending
- [x] W38.4 (luna) `import_photos.py --apply` skips paths already in `item_photos` instead of refusing; test: second run adds nothing; prints new/already imported; 18 script tests (openlabtwin 25c0953)
- [x] W38.5 (user → Claude) say which items "Projectores de teto" and "Ecras Lenovo" are; add/rename; rerun `--apply` after a yes (expect 122 rows). Both are rows skipped by the inventory import (counted on the Sala 13/14 sheet); photos show a ceiling NEC and a 16:10 ThinkVision → 508 Projector NEC, 502 T2054pC (luna, PHOTO_ITEM map, openlabtwin 5a38d27); `--apply`: new 2, already 120; 122 rows
- [x] W38.6 (Claude) dump live items (read-only) to scratch JSON: 140 items (112 portable, 28 stationary, 0 consumable)
- [x] W38.7 (Ornith) `openlabtwin/docs/boxes-draft.md`: box groups for generic parts + consumable candidates; every id checked against live items. Done in 29 s: 4 box groups (cables, adapters/network, peripherals, microcontrollers) + 4 consumables, 36 ids all valid; no ESP32 item exists in live data yet; Pasco sensor + adaptor not grouped
- [x] W38.8 (user) confirm the draft; W36.16 continues (places.yaml boxes, seed_places --apply, labels). User: "finish". Live: 428, 470, 471 portable → consumable, 530 stationary → consumable. places.yaml: R15-BOX-CABLES/NET/PERIPH/MCU (shelf CONFIRM, Ornith + rename), sensors = existing R15-BOX-SENS; no ESP32 item yet (21b5c75)

## Wave 39 (2026-11-21): idea bank recovered, office bar, backup gaps

The idea bank looked empty: on 2026-10-21 the old project (`huqecytswaswkswofrqd`, old org) was paused over the egress quota and the new project was filled from the 10-12 backup, which never included the idea, TV or wall tables. Branch `w39` in openlabtwin.

- [x] W39.0 (Claude) recover the ideas: paused unidcom-iade (2-free-project limit), restored the old project, exported every table (Mac `~/openlabtwin-old-project-export/`, node `~/openlabtwin-backups/old-project-huqecytswaswkswofrqd/`), paused it again, restored unidcom-iade. Imported 51 ideas (ids 21–70 + 92, old ids and status tokens kept) and 178 skill phrases into live; bank 52 (51 approved, 1 new). Audit logs of both projects: no real idea ever deleted (6 dev test ideas deleted 2026-09-24)
- [x] W39.1 (Sonnet agent; codex quota out until 11-26, Studio offline) office bar Bookings | Storage | Ideas | TV | More (Video wall, Consultation hours, Sign out); counts on the Ideas filter buttons; `backup.py` adds ideas, idea_skills, idea_matches, tv_media, tv_slides, wall_slides, wall_state (SKIP heartbeats) + drift-guard test. Diff read; 18 script tests, analyze 0, 77 office tests (openlabtwin fe29eca)
- [ ] W39.2 (user) phone try; after a yes, merge `w39` into `main` (deploys). Merged 3b12b5a and pushed 2026-11-23 (user: "yes, merge"); deploy-pages failed twice on GitHub's artifact error (also 11-21 20:00, 11-23 00:00), fresh dispatch run 45154380216 deployed 10:19 UTC; phone try pending
- [x] W39.3 (user) approve Angela's "World Conquest Bot": approved 2026-11-28 (idea 92)
- [x] W39.4 (user → Claude) Studio back on; fix the idea AI key on the node (401 before Studio went offline); rerun so Nathan's idea gets an AI title and shows on the TV. Node AI_KEY replaced with the Mac's working Studio key (.env.bak-20261123); --check ok; run: idea 1 titled, approved 51, matches 17; TV 51 ideas

### Handoff (2026-11-23, session end)

State: openlabtwin `main` = a56d185 (w39 merged 3b12b5a, office deployed 10:19 UTC; docs pushed). Live idea bank 52 (51 approved, 1 new), idea AI working again (node key fixed), TV 51 ideas. Old project paused; export on Mac `~/openlabtwin-old-project-export/` and node. Nothing running.

Open, in order:
- W39.2 / W38.3 (user): phone try of the 5-tab bar, Ideas counts, and the Consumable-off Portable/Stationary choice.
- W39.3 (user): approve Angela's "World Conquest Bot".
- Check after 2026-11-24 03:30: `~/backup.log` on the node lists ideas, tv_slides, wall_slides (node pulls main every 30 min).
- If deploy-pages fails again: new `gh workflow run sync.yml`, never re-run failed jobs; consider an automatic retry.
- Codex quota back 2026-11-26; Studio is up again (Ornith available).
- Waiting for a yes: aliases for PT/EN names (W38.9–W38.12 proposal).
- Wave 36 leftovers: W36.15 phone try, W36.16 shelves for R15-BOX-* + seed_places --apply + labels, W36.17 import_pairing --apply, W36.18 shelf count, W36.24 bridge/export dry runs, W36.25 LaunchAgent, W36.27 effort table, W36.28 gold labels, W36.29 status doc v2; ESP32 item missing; W37.5 phone try unticked.
- Not imported from the old export (ask first): 7 old TV slides, bookings/people from 10-12 to 10-21.

## Wave 40 (2026-11-23): ontology, domain packs, small-model hand-over

Plan: `~/.claude/plans/https-protege-stanford-edu-sup-foamy-finch-of-ed521f32-105f-4037-aabd-8f0da8a47b64.md`. Method and results: `docs/ontology/README.md`. Released 0.25.0+177.

- [x] P1 ontology format, core, scanner validator, packs carry `ontology.json`
- [x] P2 resolver and worker see domain classes; competency questions 1-3 as tests; `eval-links --ontology`
- [x] P3 smart agriculture from SAREF4AGRI as a pack; `export-domain`; HermiT check
- [x] P4 start: class readiness, suggestion rule, per-class export; GLiNER baseline on the Studio
- [x] Exact-name resolver rule (draft gold: 47 -> 73 correct links of 181)
- [x] IADE places pack installed in the real vault; 33 duplicate pages merged; merge fixes
- [ ] (user) Phone try of 0.25.0 on the A24
- [x] (user) Verify gold drafts: 66 flagged rows reviewed 2026-11-28 (`gold-user-review.jsonl`); gold 181 -> 156 rows (24 not-a-mention dropped: nothing inside a link is a mention); 30 pages created (people, services, Logseq implicit pages EDP/FNAC/Дмитрий Маркин/Александр Исаев) plus Typst
- [ ] (user) 39 gold rows still `check: true`: "no page" names and Вячеслав (two people), blocked by the search rethink; then judge `gliner/spans-to-judge.csv`
- [x] (user) Outlook people export: Outlook contacts are empty (IADE people live in the directory); user chose skip 2026-11-28, people get pages as they appear
- [x] (user) Agriculture classes kept 1:1 with SAREF4AGRI; hand-over limit 100 decisions / 20 entities (2026-11-28; person at 22/15)
- [x] 22 duplicate pairs reviewed with the user 2026-11-28: e-mail personal/work merged (backup `~/.tylog/backups/vault-pre-merge-2026-11-28.tgz`); 11 kept apart; the rest moved to Wave 43
- [ ] P4 rest: suggestion card in the app, fitting a model, per-class connection in `ai.json`, keep-only-if-it-matches guard
- [ ] Competency questions 4-5 as tests; domain classes as mention types in the worker
- [ ] Held-out, verified gold run for the exact-name rule



## Wave 41 (2026-11-24/25): personal Portuguese phrases, model championship, connection priority

Plan: `~/.claude/plans/lets-think-about-one-inherited-steele-of-04345ed6-f2fb-4fa5-a6e0-e98221e57efc.md`. Contract: `docs/audio-transcription.md` (Connection priority; Phrase notes). Released 0.26.0+178. The Mac workers run the installed copy in `~/.tylog/worker` (`tool/install_worker.sh`).

- [x] Model championship in `tool/championship/` (`run.sh <model>` reruns all three): coding and extraction stay on Ornith 35b, Portuguese phrases go to Muse-Glimmer-30B, phrase audio to Chatterbox. Time rule: slower than the first two candidates = skipped
- [x] Phrase notes: `#pt` / `#pt-audio` blocks -> `projects/my-portuguese/`, module "Meu português"; text, voice recording and dialogue each ran once on the real vault (audio check 1.00 and 0.79)
- [x] Connection priority A/B/C in `ai.json` (Studio, ChatGPT subscription, Claude subscription) for translate, enrich, phrases; set in the real vault
- [x] Studio address in the vault settings is the Tailscale name, not the home LAN address
- [x] Screenshots schedule job points at the real vault
- [ ] (user) Look at the three phrase notes and the Modules sheet in the Mac app and on a phone; listen to the dialogue clip (last sentence slurred)
- [x] (user) Decide whether any task must stay Studio-only: no, keep the cloud fallback for all tasks (2026-11-28)
- [ ] Phrase notes rough edges: names transliterated letter by letter instead of using the Portuguese form, speaker labels untranslated in the Russian version, "Changes" reasons in Portuguese, failed jobs not retried, Ornith not loaded back after an audio batch. Audio: up to 4 attempts per clip (dialogue went 0.79 -> 0.89)
- [ ] App screen for the connection priority
- [x] Pasting a list makes a list (it became a paragraph with escaped dashes). A typed `#word` stays text by design; a real tag is the tag action. The phrase finder reads both
- [x] Audio note summaries name the transcript language in the prompt (short Russian recordings were summarised in English)
- [x] Mac workers hung on opening their script: macOS grants `~/Documents` access per `uv` version; the workers now run from `~/.tylog/worker`. The hang with the screen locked was not reproduced
- [ ] Published pack `pt-pt-a2b1` 1.3.2 is not installed in the real vault

## Wave 42 (2026-11-28): graph atlas (audit, thesis addition, plan)

One concept for the graph, shared by the thesis and the app. Nothing built yet.
Plan: `docs/plans/2026-11-28-graph-atlas/README.md`. Audit: `docs/audits/2026-11-28-graph.md`.

- [x] Audit of the five graph modes, filters, defects and unused data
- [x] Thesis addition `docs/thesis/2026-11-28-graph-atlas.typ` (+ PDF, rebuilt on the Mac)
- [x] Checked against the real thesis folder: atlas redefined from the supervisor's three papers of 26 Nov (literature section 9); archive, anthology and memory layer marked as his terms without a source
- [x] Conceptual model: "Readings of the model"; literature sections 7 and 8 (not read yet)
- [x] P1 defects: Voronoi repaint, retry loop, cluster name, hues, zoom reset; nearest-node hit test (branch `feat/graph-atlas`)
- [x] P1 left out: the hairball banner now names the real count ("200 best-linked of 12484")
- [x] P2 core model: edge kinds `added` / `cooccurs`, one edge per mutual link, `GraphNode.source` renamed `noteKind`
- [x] P2 moved: `origin` shipped with P3 (articles count as imported, not only contacts)
- [ ] P2 moved: `partOf` goes with P4 (its first user is the Structure map)
- [x] P3 atlas state and one bar for every map (meets thesis rule 3): map / colour / filters (origin, kind, suggestions, unlinked); filters reach Territory; one layout plan inline or in an isolate above 100 connected nodes, old picture kept during a filtered relayout; SVG export uses the drawn layout, lens and edge colours. Checked on the Mac with the real vault
- [ ] P3 left out: the lens does not colour Territory cells (they stay by topic); search-dims-only is not built
- [ ] P4 Structure map; Network ranked by notes; Timeline window
- [ ] P5 Recency lens; saved views in `_system/graph/views.json`
- [ ] P6 docs: manual, ADR 0002, conceptual model, changelog
- [ ] (user) Read the sources in literature sections 7 and 8; ask the supervisor which source he means for anthology, memory layer and conceptual data model
- [ ] (user) Paste the ScienceDirect conceptual-data-model text if a quote is wanted (page returned 403)

## Wave 43 (2026-11-28): issues from the user's review of open items

- [ ] Search rethink. Searching "Алешандрэ" lists two identical "Алешандрэ · Person" rows, then unrelated articles and days, with no sign of why each matched; Tree view mixes the same results under a project. The user cannot tell what search shows. Needed: why a result matched (title, alias, text snippet), one row per page, grouping that explains itself. Blocks the two duplicate checks below
- [ ] Duplicate check after the search fix: Алешандрэ vs Alexandre Pereira (user: "need to check"); Light vs Lighting
- [x] (moved to Wave 45 on 2026-11-29: the user chose a later, own wave; not a release blocker) Obsidian import = IADE exam materials: each class becomes its own self-contained pack (extension), worked with as a pack, not as loose notes in `notes/`. Includes the duplicate pairs "📝 Five Principles / Introduction to LLM / Standard Practices" vs their "Source - 0N" pages, and the related-not-same pairs (Glossary, Lighting, Conditional Generation, UI System, ...)
- [ ] Merge guards refused 4 pairs the user approved: geonode -> Geometry Nodes ("custom properties require a canonical survivor header"), Португалия -> Portugal (a reference in `daily/2024/12/2024-12-19.typ` the merge cannot rewrite), кайно -> kaino and Дьяков Андрей -> Дьяков Андрей Викторович (both pages have `import_source_name`). Teach the merge these cases, then merge
- [ ] Logseq namespaces never became a hierarchy. 75 imported pages keep the raw file name as title (`blender___project___Malinki___13-main stage`), and links written as `ref-note("blender/project/Malinki/13-main stage")` resolve to nothing (e.g. `daily/2023/10/2023-10-11.typ`, `daily/2023/03/2023-03-27.typ`)); namespace paths also appear as plain text in tasks ("Сцена blender/project/Malinki", `daily/2023/09/2023-09-06.typ`). Needed: title = last segment, parent pages via part_of, old links repaired; never turn part of a link label into an entity link
- [ ] 975 link targets resolve to nothing (985 refs; 519 from notes/, 436 from daily/), counted 2026-11-28 with id/alias/title/file-stem matching: 200 Logseq namespace paths, 67 `#Page N` anchors, 26 Obsidian relative `.md` paths, and ~680 plain names, many `md-…-2` ids (look like ids renamed by the duplicate-id fix while links kept the old id) plus Logseq implicit pages (`[[EDP]]`, `[[FNAC]]`, `[[Дмитрий Маркин]]` never had a file). Knowledge screen already offers bulk page creation for unresolved targets (`unresolvedLinkTargets`); repair the renamed ids and namespaces first
- [x] A24 try 2026-11-28 (0.26.4): a Markdown table pasted with empty lines between rows (copied from a web page / chat) stays raw `| … |` text; paste must accept blank lines between table rows. Sample: `daily/2026/11/2026-11-28.typ`. Fixed by codex luna 2026-11-28 (blank lines dropped before parsing; regression test)
- [x] Pasted Markdown `+` bullets are kept as `+`, which Typst renders as a numbered list; convert `+`/`*` bullets to `-`. Fixed by codex luna 2026-11-28 (`+` added to the list-paste markers; regression test)
- [x] A24 try 2026-11-28: search fields ok, list paste ok, no errors in the app log; phrase notes and exact-name links are not immediate (03:00 sweep / enrich after the day ends), check tomorrow

## Thesis P1 (2026-11-28): papers and highlights in the vault

Design `docs/superpowers/specs/2026-11-28-thesis-in-vault-design.md`, plan `docs/superpowers/plans/2026-11-28-thesis-p1-papers-highlights.md`.

- [x] Thesis folder moved to `projects/thesis/` (backup `~/.tylog/backups/thesis-2026-11-28.tgz`); PDF text identical, git clean, Nextcloud logged a move
- [x] 105 paper pages, 66 with a PDF; 6 PDFs have no bib entry (giacomini, venkataramanan, savant, bueckle, idehen, winks)
- [x] Mac + A24 on the P1 build; text-view and PDF-view highlights, comment and new note synced A24 → Mac
- [ ] (user) P30 has no `org.tylog.tylog` installed (checked 2026-11-29: only `.profiletest`, `.debug`, `.saftest`); install the release there yourself if the P30 should carry the real vault
- [x] Long-press greyed the viewer: pdfrx's flutter/material menu found no localizations under material_ui and release builds painted the error box; the reader builds its own Copy / Select all menu (0e9d31b8, checked on the A24)
- [x] Passage chips show `p. N: “quote”` (0aeca72e)
- [x] Text view joins wrapped lines into paragraphs (0aeca72e, checked on the A24)
- [ ] Concurrent saves from two phones not tried on devices (covered by `test/conflict_choice_test.dart`)

## Daily format check (2026-11-28)

- [x] `vault-health` checks daily pages for Markdown/Logseq leftovers (tables, tasks, `#` headings, `*` and imported `+` bullets, Markdown links/bold/`<br>`, `[[wiki]]` links, dead links with one matching page, URLs glued to a call); each finding carries a line fix that is skipped if the lines changed (5d2c6a17)
- [x] Incoming → Vault health groups findings per page with **Fix N** (before/after dialog); a day page with findings shows **N formatting fixes**; checked on the A24 (2026-01-31: 19 fixes)
- [x] Real vault: 326 findings on 44 pages (plus-bullet 248, task 41, table 35, dead link 1, glued link 1); every fix compiles and nothing is flagged again after fixing
- [ ] No LLM step: every known mistake has a scripted fix; a model fallback for compile errors without one is possible later

## Thesis P2 (2026-11-28): links to part of a page, citations as links

Plan `docs/superpowers/plans/2026-11-28-thesis-p2-part-links-citations.md`.

- [x] Helper 0.3.0: `ref-note(..., label:)` points at a passage; heading and label links open the page scrolled to the part (d2be9577)
- [x] Note link offers sections and passages (28220d67); linked references grouped by part (c638a9bb)
- [x] `#cite(<key>)` indexed (index 20, derive-only); `@key`/`#cite` open the paper page or offer to create it; paper pages list **Cited in** (643e2903)
- [x] Thesis `references.bib` in the citation picker and previews (bea47eb7)
- [x] Gates: analyze clean, core 726, app suite green except `extensions_page_test` load timeouts (12/12 alone)
- [x] `[[` autocomplete offers sections and passages: `[[Page#part` lists the page's headings and marked passages (Obsidian spelling), filtered by heading or quote
- [x] A24 release build (firstInstallTime unchanged): `@hart1988tlx` in Evaluation opens the paper page; the paper page lists **Cited in (1) Evaluation**
- [x] A24: daily 2026-11-28 links to Evaluation › Usability (optional, RQ1b) via Note link → section; tapping it opens the chapter scrolled there, grouped under that section in Linked references (excerpt bug with `)` in headings fixed, f584cb24)
- [ ] Passage link on device: no paper page has a marked passage yet
- [x] Choose note ranks an exact title or alias first, then title prefix, word start, title, alias, id (searching "Evaluation" listed papers above the chapter)
- [x] (kept, measured 2026-11-29) Linked references fall back to the flat list above 100 backlinks. Real vault: one page over 100 (`notes/Blender.typ`, 133 backlinks, 1 heading, 0 passages), so grouping would show the same single group; revisit when a chapter or paper passes 100
- [x] Preview: a citekey present in both a project `references.bib` and `zotero.bib` was a Typst duplicate-key error; the preview's zotero copy now drops keys a project bib has (`withoutBibtexKeys`, compile-checked in `test/bibliography_test.dart`)
- [x] `test/extensions_page_test.dart`: 6 tests timed out at 30 s (package:test default) in the full suite; file timeout now 120 s (12/12 pass, 41 s while a cargo build ran)
- [x] Native PDF reader integration test rerun after P2/P3: passes with the rich editor native test (9/9)
- [x] (measured 2026-11-29 00:20 cold start) A24 re-derived its index (10495 entries) after the second install: that re-derive finished; launches now publish the cached index at 2 s and run a warm scan that parses 3 notes, not a re-derive
- [x] (fixed, device check at phase end) A24 cold start runs two warm index scans back to back (TYLOG_STARTUP index-published `source: scan` at 6.9 s and 14.4 s, 4.8 s + 6.4 s, `parsedNotes: 3` each; the second spends 2.5 s in `support-files`). Find what queues the second scan and skip it when nothing changed Cause: the startup scan started beside `reloadMounts`; the vault's GitHub mount then queued a full repeat. Now one scan after the mounts load
- [x] (fixed: no banner while the index is current; explicit rebuild and re-derive keep it) The launch warm scan shows "Rebuilding index: N / 10498" over every entry; it is a check, not a rebuild. Say "Checking notes" (or show nothing) unless notes are actually re-parsed

## Thesis P3 (2026-11-28): draft notes in chapters, build from the app

Plan `docs/superpowers/plans/2026-11-28-thesis-p3-draft-notes-build.md`.

- [x] T1 `draft` in the thesis template: fixture `test/fixtures/typst_project/`; appended to the real `template.typ` (backup `~/.tylog/backups/2026-11-28-before-p3-draft/`, thesis repo change left uncommitted for the user); CLI PDF text identical in draft and final builds
- [x] T2 Project compile + More → Build PDF (Draft/Final → `outputs/thesis/thesis-{draft,final}.pdf`, opens the PDF; Typst errors open Explain)
- [x] (rebuilt from source 2026-11-28 23:37, arm64+x86_64; native project + share_pdf tests pass; Mac app reinstall pending at phase end) macOS native Typst library is stale: `.typst_flutter_prebuilt/macos/libtypst_flutter.a` (2026-11-05 01:28) predates the last bridge change (frb_generated.dart, 2026-11-05 16:09), so every local Mac build fails `RustLib.init` with a content-hash mismatch (native tests, and Typst preview/export in the locally built `/Applications/TyLog.app` installed 2026-11-28). Rebuilding from source (both arches, nice, 6 jobs); then reinstall the Mac app and rerun `share_pdf_native_test`
- [x] (rebuilt 2026-11-28 23:57, all four ABIs; A24 preview renders again) Android native Typst libraries are stale too (`.typst_flutter_prebuilt/android/*/libtypst_flutter.so`, 2026-11-05 07:52): every local APK installed on the A24 has Typst preview/PDF export failing with the same content-hash mismatch (seen in Preview 2026-11-28 23:52). Rebuilding with cargo-ndk, then reinstall the A24
- [x] Build PDF opened the built thesis PDF through the paper-page flow ("Create a paper page for this PDF?"), and Cancel dropped the PDF entirely (A24, 2026-11-29 00:00). Built PDFs now open read-only; the prompt's Cancel became "Just read"
- [x] (A24 final build 00:18 = CLI text with `pdftotext -layout`, same 20 pages, Libertinus Regular/Bold/Italic embedded) App Typst engine bundled only Libertinus Serif Regular: bold/italic fell back, so the A24-built `thesis-final.pdf` broke lines differently from `typst compile` (same 20 pages, same words; only URL/hyphen breaks differ). Bundling Bold/Italic/BoldItalic from typst-assets 0.15.0; rebuild macOS + Android native, then re-compare `pdffonts` and `pdftotext`
- [x] App Typst crate is 0.15.0, the Mac CLI is 0.15.1: no layout difference remains after the font fix
- [x] Build PDF on the A24 did not upload the PDF: poll syncs only pull, and the build wrote outside a note save ("Up to date, Unchanged 26183" until Sync now). Build PDF now queues a cloud sync like other app writes; verify on device at phase end
- [x] Guard: `test/native_libs_fresh_test.dart` fails when prebuilt native libs predate the bridge (`frb_generated.dart`) or `rust/src` (e597c3fe)
- [x] T3 Chapter preview: a project file previews through `main.typ` with only its own `#include`, compiled against the project directory's files and the live editor text
- [x] T4 Draft notes in the editor: `#draft[...]` chip (edit_note icon), tap edits the text, Add to note → Draft note (project files only) inserts it and adds `#import "../template.typ": draft` when missing
- [x] T5 Phase end 2026-11-29: analyze clean, suite 2392 pass, core 726 pass, native project/share/editor/PDF reader pass; A24: chapter preview with citations, Build PDF Final = `typst compile` text and layout; P30 `.profiletest`: one warm launch scan, no banner; Mac app reinstalled. Build PDF upload fix and the mount double-scan fix are test-verified only (A24 unplugged; P30 test app has no sync account)
- [ ] Docs for P1-P3 missing (found 2026-11-29 release check): `USER_MANUAL.md` has no section on Typst projects, paper pages, the reader's passages and Text view, part links / `[[Page#`, citations, draft notes or Build PDF; `docs/vault-format.md` lacks `typst-projects.json`, kind `paper` and the highlight block; `typst/tylog/README.md` (helper 0.3.0) lacks `highlight` and `ref-note(label:)`

## Wave 44 (2026-11-29): release blockers as small scored tasks (codex + Ornith 35b)

Plan `~/.claude/plans/serene-hatching-adleman-of-a5072ba0-16d7-4657-a00e-b72135ce6eff.md`. Scores: `tool/w44_metrics.sh`; one row per model run in `docs/plans/w44-runs.tsv`; status `tool/wave_status.sh 44`. User decisions: plain-name dead links picked by the user from a list; IADE Obsidian packs move to a later wave; two-phone saves proven by `test/conflict_choice_test.dart`.

Rules added 2026-11-29 (user: Hermes works on the thesis in parallel and adds notes to the thesis project folder, "dont delete it!"):
- No Wave 44 step deletes, moves or rewrites anything under `projects/thesis/`.
- Merge reference rewrites, namespace migration, link repoint and page creation skip that folder. Their dry-run reports list any hit there as "skipped (thesis)".
- Cleanup after a model run removes only files absent from the `git status --porcelain` snapshot taken before that run.

- [x] W44.1 (Ornith, 2 min, pass 1st try) `tool/w44_metrics.sh` + `docs/plans/w44-runs.tsv` header; score: runs and prints values
- [x] W44.2 (Ornith, 3 min, pass 1st try; one sentence reworded) `USER_MANUAL.md` "Thesis and papers"; score 9/9 topics
- [x] W44.3 (Ornith, 4 min, pass 1st try) `docs/vault-format.md` projects, paper, passage, label; score 5/5
- [x] W44.4 (Ornith, 2 min, pass 1st try) `typst/tylog/README.md` 0.3.0, passage, ref-note heading/label; score version match + 2/2
- [x] W44.5 (Ornith, 3 min, pass 1st try) `spec/tylog-format-v1.md` passage record + label; score 2/2, example compiles
- [x] W44.6 (luna, 2 min, pass 1st try; 30x under load: baseline 1/30 was a harness code-sign race, not the test; after 0/30; file 113/113) flaky 'worker publishes newly scanned issues': await openVault, assert directly, 20 s timeout; score 0/30 failures under load (baseline first)
- [x] W44.7 (luna 4 min = FAIL: its "skip unwanted call arguments" hid every link in `#table(...)` cells, real-vault misses 222 -> 704; Claude removed the skip, kept the URL rule, added a table test; misses 222 -> 91 in 17 files, the rest are calls inside raw code blocks (correct) and one damaged note; core 733 pass) scanner call finder hides every ref-note/task after `#link("https://…")` on a line (`//` read as a comment, `scanner.dart:343`; non-matching calls not stepped over, `:384-387`); this is why the Portugal merge cannot rewrite `daily/2024/12/2024-12-19.typ:45`. Fix + index version bump; score core tests + hidden refs on the copy -> 0
- [x] W44.8 (luna test 3 min + Claude namespace case; Ornith impl 3 min, 6/6 pass, left an empty stray `tool/_run_check.py` = out-of-scope, removed; Claude made case matching a set) `tool/dead_links.py` groups broken-link targets; score pytest
- [x] W44.9 (Claude) vault copy `~/.tylog/w44-vault` (APFS clone, 4.7 s, 0 extra disk). Baseline from its index v20, 2026-11-29: 1852 refs / 1022 targets = anchor 458/77, md_path 51/25 (43 of them `.md.md.md…`), namespace 343/206, suffix_id 212/23, case_only 16/12, plain_name 772/679 (of which date 69/19, bare dead id 48/13, empty 6, names 649/646)
- [x] W44.10 (luna, 5 min, pass 1st try; 2 new tests fail on old code) search fusion keys hits by path (keyword id vs vector path = duplicate rows), external entities deduped; score new hybrid test
- [x] W44.11 (luna, 6 min, pass 1st try) `PkmsSearchResult.matchedIn`; score core tests
- [x] W44.12 (luna test 2 min, Ornith impl 2 min, 7/7 pass 1st try) `lib/search_match_label.dart` (changed 2026-11-29: the search index keeps no note text, so a text-around-the-match snippet would need file reads per row; the row says why it matched instead: alias “X”, tag, id, or text with N hits); score tests
- [x] W44.13 (luna, 4 min, pass 1st try) result row shows kind · reason · snippet; score widget test
- [x] W44.14 (luna, 4 min, pass 1st try) tree context parents muted "contains N matches"; score entity_tree test
- [ ] W44.15 (Claude) 8 real-vault queries: duplicate rows 0, rows with reason 100%; Mac + P30 look. Copy, keyword + worst-case vector merge (`test/w44/search_score_test.dart`): 141 rows, duplicates 0, explained 141/141 (2026-11-29); Mac + P30 look pending
- [ ] W44.16 (user) duplicate check: Алешандрэ vs Alexandre Pereira; Light vs Lighting
- [x] W44.17 (terra, pass 1st try; 2 new tests fail on old code, 30/30) short survivor header canonicalised instead of refused; score fixture merge compiles
- [x] W44.18 (luna, pass 1st try; 32/32, new test fails on old code) differing import bookkeeping (`import_format`, `import_source_name`, `import_source_path`, `import_sha256`): the kept page's values win instead of refusing (changed 2026-11-29: a list would crash `work_surface.dart:974`, which casts the value to String; shortcut comment: re-importing the removed page's exact source creates a new page); score test
- [x] W44.19 (luna, pass 1st try) env-gated 4-pair merge harness (`test/w44/merge_pairs_repro_test.dart`, pairs in `~/.tylog/gold/w44-merge-pairs.tsv`). Fresh copy 2026-11-29: previews 4/4 (were 0/4), applied 4/4 in 35 s, refs left to removed ids 0, removed pages gone, 19 changed files all compile, 0 thesis paths
- [ ] W44.20 (Claude, user yes) 4 merges on the real vault after backup. Ready: run the W44.19 harness with `TYLOG_W44_REAL=1 TYLOG_W44_APPLY=1` on `~/Nextcloud/TyLogVault` after a backup to `~/.tylog/backups/` and with the Mac app closed; BEFORE W44.24
- [x] W44.21 (luna test 2 min, Ornith impl 2 min, 12/12 pass 1st try) namespace plan reads `___` titles; score namespace_plan_test
- [x] W44.22 (luna, 3 min, pass 1st try; codex could not run cargo: no network in its sandbox) importer turns `___` into `/` for new imports; cargo 30/30, new test fails on old code. `test/native_libs_fresh_test.dart` now also watches `packages/tylog_import_core/src` (the crate is linked into the native library) and fails until the native rebuild in W44.30 — intended
- [x] W44.23 (luna, 3 min, pass 1st try; Claude fixed 1 lint) env-gated namespace migration harness (`test/w44/namespace_repro_test.dart`). Copy 2026-11-29: plan 101 updates + 27 new parent pages, 9 skipped, 0 thesis; applied in 11 s: `___` titles 75 -> 9 (the 9 are heuristic skips, e.g. a `.` in a segment), namespace dead links 343 -> 197. The 197 left are links to namespace pages that never had a file (`IADE/Classes/Project I` 9, `IADE/Classes/Creative Programming` 7, …) and `.pdf` paths written as page links: they go on the user's create list (W44.28). Order on the real vault: merges (W44.20) BEFORE the migration, since Португалия is a namespace parent and a merge does not rewrite other pages' part_of. One planned page is titled `2023-02-25` (a namespace under a date; daily pages are not candidates), user to look; score on copy `___` titles 75 -> 0, namespace dead links ~200 -> 0
- [ ] W44.24 (Claude, user yes) namespace migration on the real vault after backup
- [x] W44.25 (luna 4 min; tests passed but 3 bugs on real data, Claude fixed + 3 tests) planner `tool/dead_link_repair.py` (plans exact call replacements, writes nothing). Bugs: `Page#H` read the heading from the linking file, not the target page; targets with `\`/`"` were matched unescaped; `left` overwrote instead of summing per target. Copy 2026-11-29 (1703 broken refs): 574 repairs = 573 refs (anchor 446, date 69, md_path 43, case_only 10, empty 6); left: plain_name 647, suffix_id 212, namespace 197, dead_id 48, anchor 12, md_path 9, case_only 5 (ambiguous). md_path labels like "← Course Map" -> MOC page checked by hand; case_only 10/10 label = title
- [x] W44.26 (Claude wrote 5 tests, Ornith impl 3 min, 20/20 pass 1st try; Claude fixed 4 CLI flaws the tests missed: `-I` sibling import, app-open traceback, empty summary lines, relative-path real-vault bypass + test) `--apply` for `tool/dead_link_repair.py` (changed 2026-11-29: the planner already emits exact replacements, so no `vault_dedupe.py repoint --mapping`); score pytest + after re-index on the copy the 5 repaired groups -> listed leftovers only. Copy 2026-11-29 (`~/.tylog/w44-vault-d`): `--apply` changed 95 files, 792 calls, 0 missing, 0 thesis; re-index: broken refs 1703 -> 1130 (anchor 458 -> 12, md_path 51 -> 9, case_only 16 -> 6, dates/empty -> 0); 95/95 changed files compile. Real run: `python3 -I tool/dead_link_repair.py ~/Nextcloud/TyLogVault --apply --real --backup ~/.tylog/backups/<stamp>` AFTER W44.20 + W44.24 and a fresh index
- [ ] W44.27 (Claude, user yes) repoint on the real vault after backup
- [ ] W44.28 (Claude + user) plain names CSV in `~/.tylog/gold/`; user marks; `vault_virtual_pages.py --only` creates; score dead links = skipped names only. List ready 2026-11-29: `~/.tylog/gold/w44-plain-names.csv` (from the merged+migrated+repaired copy): 787 names / 844 refs (plain names + namespace pages that never had a file), only 8 names have >= 3 refs; `similar_page` filled for 117 (e.g. `blender/project/coffemashine.a` ~ the unmigrated `blender___project___coffemashine.a`: one of the 9 namespace pages skipped for a `.` in a segment). User marks `create`
- [ ] W44.29 (Claude) A24: Build PDF upload, passage link round trip, cold start one scan; P30 `.profiletest` search look + cold start. 2026-11-29 A24 (release build, firstInstallTime 2026-10-03 14:13:29 unchanged, native lib = fresh source build by stripped sha256): cold start -> 1 `index-published source: scan` (10507 notes, 22 parsed, 23.9 s), sync ok, no banner; search "IADE" -> one `IADE · Organization` row. NOT run: passage round trip and Build PDF write under `projects/thesis/` (all 105 paper pages and the project live there) — the thesis-folder rule needs the user's OK, or the user runs them
- [ ] W44.30 (Claude) gates, metrics on target, changelog, native rebuild, IADE packs moved to a later wave. 2026-11-29: native rebuilt from source in 7 min (android/macos/ios stamped, freshness guard green); tool pytest 477 pass (fixed a stale 0.1.0 package path in `tool/test_phrase_notes.py`; two apply tests need the Mac app closed or `VAULT_DEDUPE_SKIP_APP_CHECK=1`); changelog lines added; IADE packs moved to Wave 45; full `flutter test` 2414 pass ~14 skipped in 3.5 min; `flutter analyze` clean; core `dart test` 741 pass; `graphify update .` done; metrics re-run after the real-vault steps
- [x] W44.31 (luna, found 2026-11-29; codex's test did not compile — a `const` map keyed by `note.path` — Claude fixed it and widened the rule) `tylog validate` warns "Unknown note kind is preserved" for kind `paper` (105 paper pages) and the project-file kinds `chapter`/`typst-file`: `standardNoteKinds` (`packages/tylog_core/lib/src/models.dart:529`) does not know them. Validation should accept kinds defined in the core ontology and the two project-file kinds; score: core test, 0 such warnings on the copy. Done 2026-11-29: known = standard kinds + every class of the vault's ontology (`loadOntology`: core `paper`, domain packs' `lab`/`room`/`storage`) + `chapter`/`typst-file`/`audio`. Copy census: 210 flagged pages (paper 105, audio 37, storage 27, room 21, typst-file 10, chapter 8, lab 2) -> 0; `banana` still warns; core 741 pass
- [ ] W44.32 (found 2026-11-29) Index baseline: the real vault index has 1852 `broken-link` problems (2026-11-28 script count was 975 targets / 985 refs); W44.8 counts per group from the index, the number the app shows
- [ ] W44.33 (found 2026-11-29) 69 links to dates with no daily page (`#tylog.ref-note("2026-05-14")[2026\-05\-14]`, 44 of them from IADE Obsidian notes): turn a dead date link into `#tylog.date-ref("2026-05-14")[...]` in the W44.26 repoint; score date group -> 0 — planned by `tool/dead_link_repair.py` (W44.25/26: copy re-index shows this group -> 0); ticks with the real run W44.27
- [ ] W44.34 (found 2026-11-29) 6 empty links `#tylog.ref-note("")[]` (e.g. `daily/2023/11/2023-11-27.typ`, `notes/Class Note Template.typ`): remove them in the W44.26 repoint; score 0. Find the writer that emits an empty target — planned by `tool/dead_link_repair.py` (W44.25/26: copy re-index shows this group -> 0); ticks with the real run W44.27
- [ ] W44.35 (found 2026-11-29) 43 Obsidian relative links end in a repeated `.md.md.md…` (IADE notes, e.g. `../00 MOC/🗺️ MOC — Generative AI.md.md.md.md.md`): the W44.25 map strips every trailing `.md`; cause unknown (not in the 11-11 header-repair backup); look again in the IADE packs wave — planned by `tool/dead_link_repair.py` (W44.25/26: copy re-index shows this group -> 0); ticks with the real run W44.27
- [ ] W44.36 (found 2026-11-29) 48 links to bare `md-<hex>` ids no page has (e.g. `md-3fac3e01d0ac67fb`, 28 refs): look up the dedupe plan JSON / merge decisions for an old->new id; part of W44.25. Traced 2026-11-29: 1 of the 13 dead ids is a page whose id changed with its title (`md-3fac3e01d0ac67fb` "AI systems…" with straight quotes -> live `md-b1e5f4c6850733e7` with curly quotes) and carries 28 of the 48 refs; `tool/dead_link_repair.py --id-map ~/.tylog/gold/w44-dead-id-map.json` repoints those (copy dry run: 28 calls in 28 files). The other 12 ids (20 refs) have no recoverable title in any backup: same user choice as W44.39
- [ ] W44.37 (found 2026-11-29) `notes/30 дней рендеров 1.typ` holds damaged Logseq import output (`#tylog.ref-note("20261113-105723-2")[2\[\[]0#tylog.ref-note("")[]2…`), 40 calls the finder cannot parse; repair or re-import that one page (user to look)
- [x] W44.38 (found 2026-11-29; luna 4 min, code right first try, its test reused the screen state across pumps — Claude added a key; 18/18, fails on old code) Different pages with the same title and kind still look identical in search: 8 look-alike rows over the 8 queries (IADE ×3, Blender ×3, Evaluation ×2). When titles collide in one result list, the row adds the folder (e.g. `notes/` vs `projects/thesis/…`); score lookAlike -> 0 in `test/w44/search_score_test.dart`. The same pairs go on the user's duplicate list (W44.16)
- [ ] W44.39 (found 2026-11-29) 212 broken refs are "Related" list items in articles pointing at `md-<id>-N` pages that no longer exist (X posts such as "Dan Kornas (@DanKornas) on X", pruned as junk). The base id `md-<id>` is an unrelated article (0/212 labels match), so they are never repointed. User picks: delete those list items, or keep the label as plain text. Also: the article pipeline must not write Related links to pages it prunes (article-pipeline repo)

- [x] W44.40 (found 2026-11-29 on the A24; luna pass 1st try, 21/21, 2 new tests fail on old code) Task results with the same text are identical rows: search "IADE" lists several tasks titled "IADE" with no day or page, so they cannot be told apart (W44.38 covered note rows only; task rows render `TaskRow` without a subtitle). Show the task's note (day or page title) under a task row when task texts collide; score: widget test + lookAlike for tasks in `test/w44/search_score_test.dart`

## Wave 45 (later): IADE exam materials as packs

- [ ] Obsidian import = IADE exam materials: each class becomes its own self-contained pack (extension). Full item and duplicate pairs in Wave 43; moved here 2026-11-29 by the user's choice (not a release blocker)
