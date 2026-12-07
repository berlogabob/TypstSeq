# Handoff 2026-12-07: Wave 68 closed, 0.36.0+199 published

State: 0.36.0+199 published 2026-12-07 ~18:17 UTC (Release run 47875564879, 8 assets: apk, macOS zip, Windows exe, AppImage, Linux tar, iOS unsigned). main = w59-heal = w64-diagrams, all pushed. Wave 68 (fixit audit 11-02..12-07): all code rows done; rows in docs/plans/activity-plan.md (## Wave 68), evidence docs/plans/w68/evidence.md, layout audit docs/plans/w68/layout-audit.md, frames design/render/w68/ (specs in design/figcraft/specs/alternatives/). CHANGELOG 0.36.0+199 lists the changes.

Activity plan: 42 old rows were verified done in code and ticked this session; 39 unticked remain (W65 wave, manual, parked, 2 proposals).

Vault: notes/TyLog fixit report 2026-12-07.typ ("Released in 0.36.0" = done, "Check now" = user check); notes/Other projects fixit 2026-12-07.typ (FlowGroove metronome help text, OLT.7 kit date inputs; both parked).

Devices: test app 0.36.0 on P30 (XPH0219904001750) and the Nothing phone (000251565001005, user calls it "A24"; holds prod org.tylog.tylog 0.35.0, firstInstallTime 2026-10-03, plus Telegram web). Prod not updated on any device or the Mac: user decides.

## Open, in order
1. Install 0.36.0 where the user wants (prod phones, Mac). Then W67.E-13 (Mac: Info.plist version, tasks.articles.mode still watch) and W67.A2-13 / W66.N21 (Mac task-drag retest).
2. User check: board shows one card per issue, no "Issue line changed" (report "Check now").
3. W68.15 / W68.16: release-speed proposals (skip duplicate local tests; CI builds in parallel with tests), need user yes.
4. Wave 69: MCP upsert_record for the Amadora News bot (rows W69.1-4; reply to that session with schema + commit when done). Then W65.1-7 proposed entities, step by step with the user (user chose: after this release).
5. Carried from docs/plans/2026-12-07-w67-close-handoff.md, not rechecked: W67.E-16 (~730 article re-fetches, needs yes), HF cache ask 2026-12-08, stale worker prune 2026-12-11, thesis T-1 approval.

## Decisions this session
- Kanban "+" task: stays in the entity note; today gets "- Added task @Entity: text" (W66.N24).
- Telegram share never names the sender: "From whom?" = one-tap last sender per app + up to 5 recents; accepted as final.
- Review card: one primary + ⋮ beside it; Choose equipment stays visible (it unlocks Track loan).

## Notes
- Unsloth Studio may still hold flint-v1.1 UD-IQ2_XXS (tool/studio_ensure.py, 3rd arg = gguf variant).
- tool/mac_drive/hclick: optional 5th arg = hold ms (long-press) or `r` (right-click).
- Gradle-only APK builds read the version from android/local.properties (stale after a bump): update flutter.versionName/Code there or the APK reports the old version.
- assert_source_built.sh takes a platform name (`android`), not an APK path.
