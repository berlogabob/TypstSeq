# Handoff 2026-12-10: arena fixes AF.1-AF.8 + SD.1-SD.3 done on agent-memo
State: branch agent-memo (pushed at session end), unreleased; local macOS release build at build/macos/Build/Products/Release/TyLog.app (not installed). Last release 0.38.0+203.

## Open, in order
1. User: label `~/.tylog/gold/ledger-ambiguous-2026-12-10.jsonl` (421 rows, `entity: null`; 370 are exact score ties), then rerun Phase 0: `tylog eval-links --vault <vault> --gold <labelled> [--per-source] [--ledger-before YYYY-MM-DD]`.
2. User: walk the memo's "Review summary: decisions that would change" and arena verdicts (`docs/research/arena/2026-12-09/verdict.md`) one by one before AM.A.
3. AF.4b decision pin writes only after the app is installed (needs the user's go; no deploy until a phase ends).
4. AM.A..AM.I in docs/plans/activity-plan.md, after item 2.

## Decisions this session
- Astra arena closings skipped (codex quota); verdict written from Fable r1-r3 + Astra r1-r2.
- Phase 0: unified lookup 130/156 vs per-source 106/156; ledger effect untestable on the old set (26 movable rows).
- Memo literature lives in thesis literature section 10 (section 9 is the supervisor atlas links).
- R1/R2/R4 were already merged into the memo on 2026-12-09.

## Gotchas
- `expectCompiles` in tylog_core table tests has no `tylog` import; use `typstCompiles` for cells with `#tylog.*`.
- 99% of link offers are never decided after 7 days (enrich_learning `--days`).
