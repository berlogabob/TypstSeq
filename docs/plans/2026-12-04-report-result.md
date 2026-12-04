# Session state 2026-12-04 (evening): handoff

Branch `w59-heal` = `main` @ HEAD (both pushed; main follows w59-heal, workflow_dispatch needs files on main).
Last release: 0.33.0+193 (A24 real app updated). Unreleased since: Wave 63 work below.
No release until the user asks; splits run one at a time and no release mid-split.
Plan: `docs/plans/activity-plan.md` (Wave 63 section, Future NC section, OLT.1-4 lines at the end).

## Next for Claude (ready, no decision needed)
1. W63.12 split `lib/rich_editor/editor_widgets.dart` (3,871 lines), same recipe as W63.11:
   Sonnet agent does a pure move into part files (public on the class, private extensions,
   setState shim, statics qualified, boundary asserts); Claude reviews, runs
   `flutter test` (full, behind `/tmp/tylog-flutter-gate.lock`), commits, pushes both
   branches, dispatches `gh workflow run integration.yml --ref main`; tick when CI + Integration green.
   ETA ~45-60 min. Then W63.13 `lib/app_mobile.dart` `_HomeScreenState.build` (~1,600 lines).
2. OLT.1 (openlabtwin office): Take back on an untagged item should preselect the single holder
   (`apps/office/lib/item_page.dart:58`).
3. OLT.2 CSV export of loans + movements on demand; OLT.3 nightly backup cron on techlab-01
   (check existing node crons first); OLT.4 RIMS-style filtered report. Not started.

## Waiting on the user
- W36.27: during the test period the spreadsheet runs in parallel with the office app; time the same
  loans both ways (office hand-out measured: ~19 s). Then fill `docs/thesis/2026-12-04-status-v2.typ/.pdf`.
- Lab: W36.16 shelves/labels, W36.17 import_pairing (on hold), W36.28 gold labels, W36.25 LaunchAgent yes.
- Thesis literature sections 7-8.

## Parked (user decisions 2026-12-04)
- W36.18 shelf count: parked, shelf names/connections are part of the move redesign.
- macOS signing/notarization: Apple ID ~3 months away; README documents right-click Open / xattr.
- Onboarding screen: later, with Apple ID + 1.0.
- Russian UI: not now.
- Natural capture write-back (#56, NC.1-5, `docs/plans/2026-12-04-findings-natural-capture.md`):
  sentences in notes must reach OpenLabTwin/GitHub; one primitive later. Never offer `/loan` syntax to the user.
- Older parked: W60.54/55 IADE classes, W48.36/W51.9 Windows sync, U2.1/U2.2 TTS, N3.0 design talk, W56.L15.

## Done today (evening)
- #34 closed: `docs/sync-troubleshooting-android.md` (repo, not wiki: wiki has no first page), linked from #23.
- #46 closed: Integration workflow (macOS, 9 native tests, Typst CLI, 10 min/test) green; release needs it.
- W63.1 one vault-path rule (drive letters refused); W63.3/4/5/7 docs (vault.lock, _system/index,
  Maintenance warning, CONTRIBUTING, SECURITY, typst_flutter/FORK.md, README Install, core doc comments);
  W63.6 release notes from CHANGELOG (`tool/changelog_section.sh`); W63.8 vaults sheet test;
  W63.9 pixel goldens (test/golden, GOLDENS=1 on macOS CI, remake with update_goldens input);
  W63.11 workspace_controller split (4,088 -> 1,512 + 5 parts).
- Version rule accepted: `make release KIND=patch|minor|major` (`tool/bump_version.py`, CONTRIBUTING).
- Integration fix: vault_worker test no longer expects CommunitiesBuiltEvent (deferred since c5e21a05).
- Today's daily note: removed the "ZZ TyLog sync test" Reading line (Claude's test artifact).
- Drone DJI Phantom 3 handed out + taken back in the office app (live data).

## Running in background
- 15-min status loop (`tool/status_table.sh --notify`) from this session; stops with the session.
