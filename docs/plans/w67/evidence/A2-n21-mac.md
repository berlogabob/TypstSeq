# W67.A2-13 N21 Mac retest (2026-12-08)
Build: release from w64-diagrams 8c6fb67c (0.37.0+ unreleased), isolated vault copy ~/.tylog/backups/w55-mac-check (never the real vault).
Steps: Search IADE -> Board -> Kanban, "+" in Todo, task "drag test A213" added.
Quick mouse drag (press and move at once, CGEvent HID): card does not move.
Hold 1 s, then drag to In progress: card moves; file gets status "doing" + a clocked start (Doing runs the timer).
Cause: cards use LongPressDraggable (lib/widgets/entity_board.dart:1276, 1370, 1468), which needs a ~0.5 s hold; a desktop user expects a plain drag.
Cleanup: test task removed from the copy; nothing written to the real vault.
Next: W71.14 (luna test) + W71.15 (terra) Draggable on desktop, LongPressDraggable on touch.
