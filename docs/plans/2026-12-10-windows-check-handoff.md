# Handoff 2026-12-10: Windows 0.38.0 checked on the Studio, two fixes committed, not built yet
State: 0.38.0+203 is the latest release; the Studio runs it (self-updated 13:51). Branch agent-memo has commit "Windows: one app instance, LF checkout for bundled assets (WIN.1, WIN.2)"; main is fast-forwarded by the session-end hook. Release dispatch run 48589250646 (agent-memo, no publish) was still running at session end: `test / test` failed in `make test-core`; its log is unreadable until the run finishes; windows/apple/android jobs were still in progress.
## Open, in order
1. Read run 48589250646: why `make test-core` failed (unrelated to the two changes? .gitattributes renormalize changed no files), and whether the `windows` job compiled windows/runner/main.cpp.
2. WIN.1 (activity-plan.md): on the Studio, 4 TyLog copies were running (13:51, 15:41, 15:44 x2); left running (may hold unsaved work, user may be working there). After a build with the mutex: second start leaves one process.
3. WIN.2: after the next Windows build, resolve 3 CRLF-only conflicts (_system/theme.typ, packages/tylog/0.3.0/typst.toml, README.md) with "keep remote"; the 4th (_system/reading/fc2e000ea0a462f9.json) is a real difference.
4. W48.36 stays open: sync verified (0 errors, 30,265 files), skipped-names list not exercised (no Windows-unstorable names in the vault).
5. OLT.7: user checks /kit/ date form live, then tick.
## Decisions this session
- None from the user; fixes kept off release until built.
## Gotchas (only new ones)
- CI ci.yml does not build Windows; only release.yml does (workflow_dispatch builds without publishing, publish is tag-gated).
- Studio has Flutter but no MSVC (no `cl`), so Windows C++ cannot be compiled there.
- Windows sync trace: %USERPROFILE%\Documents\TyLogVault\.tylog\sync_trace.jsonl; conflicts in .tylog\conflicts\<id>.{json,local,remote}.
