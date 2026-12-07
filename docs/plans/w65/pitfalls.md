# Wave 68 pitfalls (read before every task)
- `docs/plans/w67/pitfalls.md` applies in full.
- Plan: ~/.claude/plans/go-with-today-page-flickering-wall-of-f05cd887-5c4a-4e82-867e-a0b9441371db.md. Vault report: notes/TyLog fixit report 2026-12-07.typ (Claude ticks it, never a worker).
- Every UI row gate includes `test/design_tokens_test.dart`; spinners are `LoadingIndicator(size: kIcon…)`, never raw `CircularProgressIndicator` or a literal size (W68.9-2 broke it, W68.7-4 blocked).
- A brief whose row creates a new test file lists that file in the row files column, or the loop deletes it (W68.7-5 oos=1). A wiring row needs a test that exercises the wiring, not only the model.
- A UI row that moves buttons must run every test file that taps those keys (grep the keys in test/) and keep card height unless the frame says otherwise (W68.12-2: 9 enrich_flow taps went off-screen).
- Mockup frames (layout alternatives) go in design/figcraft/specs/alternatives/; a frame spec outside it must have a design/screens.json entry or frames_ratchet_test fails (W68 release gate).
- A ranking test whose fixture uses the same key as the candidate can pass while the rule never fires on real data: run new core logic on the real vault (read-only) before ticking (W65.2).
