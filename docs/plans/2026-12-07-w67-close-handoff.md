# Handoff 2026-12-07: Wave 67 closed, 0.35.0+198 published

State: 0.35.0+198 released (run 47785302510, 8 assets). main = w59-heal = w64-diagrams. Wave 67: 203 rows, all code rows done; status in docs/plans/w67/STATUS.md, rows in docs/plans/activity-plan.md (## Wave 67).

## Open, in order
1. W67.F-13 (user on P30): share a Telegram voice message to "TyLog Test". Sender sheet already confirmed (person linked). Check `source_app: "Telegram"` in the new `notes/Audio *.typ` header in /sdcard/Documents/TyLogCopy-2026-12-05; logcat line `TyLog: share referrer=... authority=...` shows what Huawei's HwChooserActivity passed. If still empty: ask the app in the sender sheet.
2. W67.REL-1: P30 smoke on .profiletest (A2-39 stop/tab race, Blocks sheet), Mac install of 0.35.0 (read Info.plist, never run the binary).
3. W67.A2-13: Mac task-drag retest on 0.35.0. W67.E-13: tasks.articles.mode still "watch".
4. W67.E-16: remaining ~730 article re-fetches need user yes (~3 h). List ~/.tylog/gold/w67-refetch-list.txt, script ~/Nextcloud/scripts/article-pipeline/scripts/refetch_lost_images.py `--from-list N --apply`, back up first to ~/.tylog/backups/w67-refetch/<date>/. Sample of 20 done + repaired (evidence/E-refetch-sample.md). Known: the "Verification" paragraph is regenerated.

## Dated / waiting
- 2026-12-08: ask once about deleting ~/.cache/huggingface (14 GB).
- 2026-12-11: prune stale worker heartbeat files.
- Thesis folder conversion (W66.N47): waits for user approval of the T-1 dry run (evidence/thesis-conversion.md); never write under projects/thesis before that.
- Parked ideas (no work): docs/research/ideas.md gated lessons (+ VentureBeat "one-time safety review is no longer enough" coverage), AI diagrams.

## Device notes
P30 (XPH0219904001750) holds only org.tylog.tylog.profiletest now; launcher label "TyLog Test" since X-7. Build: `cd android && ./gradlew :app:assembleProfile -PtylogProfileSuffix=.profiletest`; APK at build/app/outputs/apk/profile/app-profile.apk.
