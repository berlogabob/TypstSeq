# Wave 56, release 2a (relations): handoff, 2026-12-02

State: built and gated on branch `w56-relations`, pushed, **not released**. The release waits for the user's word.

## To release 0.30.0

1. `pubspec.yaml` is `0.30.0+188`; `make release` bumps the build number to +189, which the changelog entry `## 0.30.0+189` already names.
2. CI on Linux must be green on the head first.
3. `JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" make release`
4. Read the release run (8 files, built-from-source gate).
5. Indexer: `launchctl print gui/$(id -u)/org.tylog.indexer | grep "last exit"` must say `last exit code = 0`, and the Mac index stays at version 27. This closes W55.T118 (the Makefile now registers the LaunchAgent again after replacing the binary).
6. The A24's real app is updated only at the user's word (`adb install -r` of the release APK; `firstInstallTime` 2026-10-03 14:13:29 must stay).

## What 0.30.0 holds

- A link field stores `"[[<note id>|<Title>]]"`, a list when the field allows several. Reading stays tolerant of the older forms. "Part of" keeps bare ids in the file and is edited through the same picker.
- Picker: phone sheet, desktop popover; may create the missing record of the right kind.
- Link pills with a remove control in the record sheet, the side panel and on the note page; a mouse click on a link cell opens the picker.
- The linked note's page shows incoming chips ("People · 12"), a list sheet, and "Open database" with the filter shown as a chip that can be removed.
- Rename and merge keep links. Kinds are titled in the plural.
- Fix: a save was missing from the index on Android when a stale folder listing named a marker file that was already gone.

## Checks run on the final code

Recorded in `docs/plans/activity-plan.md`, Wave 56: W56.G9b and the lines after it (gates, real-note check, vault audit, mixed-version check with the 0.29.1 core, phone looks D1a to D1c, Mac build on the vault copy M2).

## Not done

- P30 pass (W56.D1p): the phone was not attached.
- On the phone: a rename, and a link cell touched in the Table layout. Both are covered by tests only.
- On the Mac: clicks in the running build. Desktop screens are covered by widget tests with mouse events and rendered pictures (`RENDER_DIR=<dir> flutter test test/w56/relations_render_test.dart`).
- A device still on 0.29.x shows new links as raw ids, read-only, and keeps their text when it edits another field. Update every device at the release.

## Next: release 2b (Board, quick filters, desktop header), 0.31.0

- Model rows are done (W56.40 to W56.43): `groupRows(allOptions:)`, `movedCell`, `TableData.rowModified`, `lib/table/quick_filters.dart`. Frames are approved (W56.45).
- UI rows W56.46 to W56.52 have plan lines and no briefs or rows in `docs/plans/w56/tasks.tsv` yet. Write the briefs from the plan lines and `docs/plans/w56/pitfalls.md`, run `tool/w56_preflight.sh`, then the loop (`tool/wave_loop.sh 56`) with a Sonnet pair runner for the `sonnet` rows.
- Carried into 2b: W56.L8 (four looks accepted for 0.30.0, to match the frames), W56.L6, W56.L7.
- The user removes the checkout `.claude/worktrees/w56-17-indexer` (a safety check blocks Claude).
