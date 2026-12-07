# W68.6 Actions layout audit (2026-12-07)

Source: user fixit 2026-12-07 11:02 ("interaction all over the place: top, inline, bottom, cards"). Inventory by a read-only agent over lib/; Search, Settings and Journal feed not covered.

## Zones per screen
| Screen | Zones | Zones used |
|---|---|---|
| Today | 7 | app bar, inline, editor dock, selection menu, floating button, bottom bar, sheets |
| Enrich review | 4 | list header, card, chip strip, sheet |
| Entity page | 3 | header row, chip strip, sheets |
| Board | 3 | app bar, column header, card |
| Library | 3 | toolbar, floating button, card |

## Duplicates
- Undo / Redo: app bar (home_panes.dart:620) and dock (editor_widgets.dart:1282).
- Add to note: dock (editor_widgets.dart:1264) and floating button (home_panes.dart:704).
- Formatting: dock, Add-to-note sheet, `/` popup.
- Calendar: date title and calendar icon (Journal mode).
- Send to GitHub: selection menu and board card.
- Mention "Not this": row × and inside the row sheet.

## Bugs found
- Review taps dropped silently: `_enrichOnce` (enrich_flow.dart:1053) returns while another review action runs; Skip line (in-memory only) goes through the same guard. Matches "skip line, link as btn doesn't work".
- Same-title rows (Linked references, Contains sheet) show title + kind icon only: three "Metronome" look identical.
- Part-of pill remove is long-press with no visible cue.

## Recommendation: one home per action type
| Action type | Home | Rule |
|---|---|---|
| Page-level (sync, view mode, date) | app bar | max 2 icons + overflow |
| Text formatting, undo/redo | editor dock | only while editing; dock gone when keyboard closed |
| Actions on selected text (Make table, Send to GitHub, link) | selection menu (= desktop right-click) | never in app bar |
| Content state (task status, chips) | inline | state only, no buttons |
| Item actions (card, row) | one primary tap + overflow menu; long-press opens the same menu | no 2nd button row on cards |
| Create (new page/board) | bottom bar or FAB, one per screen | not both |

Cuts that follow: drop app-bar Undo/Redo (dock has them), drop the Add-to-note FAB in Source/Split (dock has it), review card = one primary button + overflow (Skip line, Not this, Choose equipment), same-title rows show kind + date like @ suggestions (W68.4).

Next: FigCraft frames for the screens the user picks, light + dark, before any code (D16 pipeline).

## Correction (2026-12-07, after reading the code)
App-bar Undo/Redo shows only for the plain long-note editor, which has no dock; the Add-to-note FAB shows only in Source/Split, which have no dock. Neither is a duplicate, so Today keeps them (frame w68_today shows normal mode only). Frames rendered to design/render/w68/, all four approved by the user 2026-12-07; code rows W68.11 (entity header), W68.12 (review card), W68.13 (library rows).
