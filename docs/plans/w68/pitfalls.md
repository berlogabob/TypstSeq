# Wave 68 pitfalls (read before every task)
- `docs/plans/w67/pitfalls.md` applies in full.
- Plan: ~/.claude/plans/go-with-today-page-flickering-wall-of-f05cd887-5c4a-4e82-867e-a0b9441371db.md. Vault report: notes/TyLog fixit report 2026-12-07.typ (Claude ticks it, never a worker).
- Every UI row gate includes `test/design_tokens_test.dart`; spinners are `LoadingIndicator(size: kIcon…)`, never raw `CircularProgressIndicator` or a literal size (W68.9-2 broke it, W68.7-4 blocked).
