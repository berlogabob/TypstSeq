# Handoff 2026-12-11: repo map (first slice of the code atlas)
State: branch `claude/project-thread-gatt6b`, PR open for review, unreleased.

## Done
- Decided with Andre: the first use of a repo graph is orienting in a repository he clipped, then the same map for agents. Evidence and decision in `docs/adr/0004-repo-map-first-slice.md`.
- Core `packages/tylog_core/lib/src/repo_map.dart`, CLI `tylog repo-map`, MCP `repo_map`, app strip + `lib/widgets/repo_map_view.dart`, `lib/repo_map_service.dart`, `lib/app_mobile/repo_map_flow.dart`.
- Tests: `packages/tylog_core/test/repo_map_test.dart`, `repo_map_cli_test.dart`, `test/repo_map_view_test.dart`, one in `test/widget_test.dart`.

## Open, in order
1. Andre: review the PR; Mac visual check on a real clipped repo (RM.4).
2. RM.5 parity sample against graphify before anything builds on these edges.
3. RM.6-RM.8 in `docs/plans/activity-plan.md`.

## Gotchas
- Without a GitHub sign-in the API allows 60 calls an hour; one map costs two calls (commit + zipball).
- The zipball is read in memory; GitHubClient caps it at 200 MB and the map skips files over 5 MB.
- The map is synced although reproducible (phones cannot re-derive big repositories cheaply).
