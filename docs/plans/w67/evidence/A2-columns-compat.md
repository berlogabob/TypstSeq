# W67.A2-8 — board column compatibility

- `packages/tylog_core/lib/src/board.dart:8-35,194-267` — `BoardColumns` deserializes and serializes the configured values; existing saved 3-value list is preserved, new constructor default is `[backlog,todo,doing,review,done]`. Safe (no change; W67.A2-10, W67.A2-12 not needed here).
- `lib/widgets/entity_board.dart:888-892` — renders exactly saved `columns.values` (+ optional cancelled); old saved board remains 3 columns; a newly created board shows 5 defaults. Backlog/Review are column keys; classification of task cards by status is addressed below. Needs change: W67.A2-10 (task column routing).
- Article pipeline `src/article_pipeline/stage3_render_typst.py:237-243` reads/writes article `properties.status` (`unread`); no `columns` or task `column` reader exists under `src/article_pipeline/`. Three-column board remains untouched; five-column default/task `column` is ignored. Safe (no change).
- Pipeline grep also finds `stage3_render_markdown.py:38` (`processed` article status), plus worker/job and Hub statuses; none consume board columns or task `column`. Safe (no change).

## Status vocabulary / reachability

- `packages/tylog_core/lib/src/validation.dart:65,173-180` — task status allowlist is `todo|doing|done|cancelled`; Backlog/Review tasks retain status `todo` and separate `column`, so they pass validation. Safe for status; W67.A2-10 handles column rendering.
- `packages/tylog_core/lib/src/scanner/issues.dart:3-5,56-65` — issue metadata parser/setter accepts `todo|doing|done|cancelled`; Backlog/Review do not reach issue status because `column` is a task property, not issue metadata. Safe.
- `packages/tylog_core/lib/src/scanner/issues.dart:277-282` — scanned issue defaults to todo or parsed status; Backlog/Review do not reach this status vocabulary. Safe.
- `lib/widgets/entity_board.dart:240-253,336-340` — `_dropIssue` rejects linked GitHub drops outside todo/doing/done before mutation; normal issue writer then calls `setIssueStatus`. Backlog/Review task cards are not issues and do not reach it. Safe; for linked issues dropped into Backlog/Review, refuse and show existing `Could not update board: ...` snack.
- `lib/widgets/entity_board.dart:454-461,567-585` — `_dropRemote` silently returns for unsupported column; `updateIssueColumn` manual-move handling uses existing snack. Backlog/Review are not accepted; linked issue drop should be refused with existing snack as above. Needs change: W67.A2-12 if remote-drop path must display that refusal snack.

No code changed; no Flutter run. `test -s docs/plans/w67/evidence/A2-columns-compat.md` is the requested completion check.
