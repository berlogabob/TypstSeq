# Session handoff 2026-12-01 09:20

## Released
- **0.28.0+185** (2026-12-01 01:43 UTC): W48-52. Table view (CSV + note tables), entity tables, agent chats via `tylog mcp` `save_conversation`, all 175 PT lesson tables open read-only in the table view, Favorites (`_system/favorites.json`) and Recent chips in Library > Notes.
- **0.28.1+186** (2026-12-01 07:58 UTC): W53. PT tables drawn as tables inside the note (inline renderer uses `typstTableDisplayCells`).
- Both releases: published APK's `libtypst_flutter.so` is source-built (fork importer strings, no P2P marker); 8 assets each.
- Both releases needed `gh run rerun --failed`: pdfium_dart's build hook downloads PDFium once with no retry. The fix, W53.3, is committed but not pushed (see Pending).

## Devices
- **A24:** 0.28.1 (adb install -r 07:43, firstInstallTime 2026-10-03 14:13:29 unchanged). The user confirmed the tables show fine. Normally it updates via Obtainium.
- **P30:** `org.tylog.tylog.profiletest` 0.28.0 (185). `org.tylog.tylog` is not installed there. Its vault copy predates the PT pack.
- **Studio PC:** Ornith 35b loaded at 262144. Mac LaunchAgent jobs running.

## Pending (user decisions)
1. **Pushed** 2026-12-01 at the user's word (a3788137, then 289b86aa); CI run 46616176329 green (checked 10:21; 46616099349 was cancelled by the newer push). Was: 9 local commits. They include W53.3 (`tool/prefetch_pdfium.sh`, called before `flutter build apk` / `flutter build windows` in `.github/workflows/release.yml`). No app change; the push triggers CI only.
2. **U3 / U4 / U5** model investigations (see the activity plan "Next session").
3. **U2** PT course audio sounds Brazilian (Chatterbox). Deferred by the user until a new TTS model. Qwen-Audio-3.1 is a cloud API with no open weights. Qwen3-TTS is the open candidate.

## Model results this session
- **Hy-MT3** (Tencent, 2026-11-17; official `tencent/*-GGUF`):

  | model | to_pt sim | pt-PT forms | Brazilian forms | pt→ru | pt→en | s/line |
  |---|---|---|---|---|---|---|
  | 1.8B | 0.64 | 0.27 | 25 | 0.79 | 0.81 | 0.12 |
  | 7B | 0.81 | 0.80 | 1 | 0.84 | 0.83 | 0.16 |
  | 30B-A3B | 0.74 | 0.59 | 14 | 0.88 | 0.78 | 0.41 |

  Champion unchanged: Muse-Glimmer-30B. Write-up: `tool/championship/2026-11-24-pt-lang-bakeoff.md`. `lang_bench/bench.py` now has a plain-MT mode for `hy-mt` models.
- The `unslothai` Hugging Face org hosting Hy-MT3 copies is not Unsloth's `unsloth` org.

## How this session worked
- Wave loop `tool/wave_loop.sh <N>`: codex luna/terra for tests and app edits; Ornith 35b on the Studio (`ornith` worker) for small new files and docs (W52.4, W52.10, R1).
- Sonnet reviewed W52; it found 4 issues, 3 real, fixed in W52.9-11. Haiku drafted the changelog.
- Gates: `tool/w50_gate.sh`, lock script for heavy runs, real-vault PT test `TYLOG_PT_LESSONS=<vault>/projects/pt-pt-a2b1 flutter test test/w52/pt_vault_tables_test.dart`.
- Release: set the version in `pubspec.yaml`, then `SKIP_BUMP=1 make release` (bump-version only raises the build number). Minor version for new features: the user chose 0.28.0 over 0.27.1.

## Mistakes to avoid
- Invented a timestamp in the plan once (fixed). Always use `date`.
- `pkill -f maestro` killed by name; kill only by PID.
- A Python slice without `+t[j:]` dropped the plan's last line (restored).
- macOS UI clicks are unsafe when the TyLog window is on another Space; capture by window id (`screencapture -l <id>`) and skip clicks.

## Wave 55 state, 2026-12-02 14:25: 0.29.0+187 released (branch `w55-databases`, tag `v0.29.0+187` on 35949cf2, branch pushed)
- Phase 1 of the databases is released: every kind, CSV file and note table opens as a database; phone cards and bottom sheet; desktop table, side panel, click-a-cell editing, row height 1/2/3 lines.
- The user answered every open question on 2026-12-02 (activity plan W55.Q1-Q4, P1-P5, T93, T115): all defaults kept as built; junk tool change committed; root PNGs moved to `~/.tylog/backups/2026-11-28-a24-pdf-checks/`; finished worktrees removed; Gradle caches kept; `~/.zshrc` `JAVA_HOME` fixed.
- Release record: activity plan W55.R1. CI and release runs green, 8 files published, Mac index at version 27.
- Two tests were unstable on Linux CI and are fixed in the tests only (W55.T117, T119): each gave unawaited real IO a fixed wait. Way to prove such a race on the Mac: slow the awaited code for one run, see the CI error, fix the test to wait for the visible state, remove the slowdown.
- Open: T118 (low; the indexer's first start after `make install-indexer` was killed by code signing once). The A24 runs 0.29.0+187 since 2026-12-02 14:31 (W55.R2; first open on the phone not checked). Not done: a real-mouse look at the Mac app, a sync round between a 0.28.1 and a 0.29.0 device.
- Next by plan: phase 2 (relation picker and reverse side, board over notes, the desktop header of frame `db_people_grid_desktop` = T115, T96), then T5, T19, F1, phases 3-4.

### Earlier state, 2026-12-02 03:05 (head 332cc777, before the release)
- Phase 1 of the databases is built, including the desktop half found missing on the release check: table by default on a desktop, side panel on wide screens, click-a-cell editing with a mouse, row height 1/2/3 lines.
- Gates and device checks: activity plan W55.T116. Changelog entry `0.29.0+187` is written; `pubspec.yaml` is at `0.29.0+186` on purpose (`make release` adds 1).
- To release when the user says so: `make release` (tests, Android build, `install-indexer`, tag, push), then check the CI and release runs and `_index/index.json` version 27 on the Mac.
- Before or after: one look with a real mouse at the Mac app (side panel, click a cell). Safe start on a vault copy: memory note `tylog-databases-wave55` (CFFIXED_USER_HOME recipe); pictures without the app: `RENDER_DIR=<dir> flutter test test/w55/desktop_render_test.dart`.
- The user's open items: W55.P1, P2, P4, P5, Q1-Q4, T93, T115. Later by plan: T5, T19, T96, F1, phases 2-4.
