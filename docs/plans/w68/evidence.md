# W68 evidence
- 2026-12-07 frames: 8 specs check-clean, rendered in a scratch FigCraft document (unsaved) to design/render/w68/*.png; user approved all four screens.
- 2026-12-07 gate set (test/w68 + rich_editor, design tokens, autocomplete, article links, entity relationships, linked refs, enrich review): 228 pass.
- Open: Mac release-mode check of the W68 UI (W68.6-mac), after W68.11-13.
- 2026-12-07 Mac release check (isolated copy ~/.tylog/backups/w55-mac-check, 11154 notes): Library article long-press opens the menu, no delete; New button clears rows; person header = Timeline, Board, Fill info, ⋮ (Family tree, Edit details), "Mentioned in 4"; @ suggestions show screenshot icon + kind + date, real pages first; picked chip saved as `[Metronome] next` (space added); selection right-click shows Make table, sheet auto-detects `;`, header switch works, saved Typst compiles.
- Bug found and fixed: To table on some lines of a paragraph put the table after the whole paragraph (behind unselected lines). insertBlock(inPlace:) now splits the paragraph; test in to_table_wiring_test; re-checked on the rebuilt release app (table lands where the lines were).
- Not driven on Mac: review card ⋮ (needs pending suggestions in the copy); covered by enrich gate (82 pass).
