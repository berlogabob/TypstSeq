# Wave 64 questions (auto mode: each has a default that is already applied; answer any time to change it)

- Q1 Package name. Default: `tylog-diagram` for now; choose the Universe name at extraction (rules forbid generic names like "erd" or "family-tree").
- Q2 Print page. Default: A4, landscape when the board is wider than tall, whole board on one page.
- Q3 Family fields. Default: `parents` (people, several), `spouse` (person), `born`, `died` (dates), from a `family` domain pack.
- Q4 Mermaid fence after "Convert to board". Default: the fence stays as written; a link to the new board is added under it.
- Q5 Print colours. Default: card colours from the board, everything else neutral grey/black (prints well in black and white); no app theme in the PDF.
- Q6 Print layout. Default: print the board exactly as laid out on screen; no re-layout at print time.
- Q7 (D0 result) fletcher was 550x slower than plain Typst at 500 cards (89 s vs 0.16 s). Default: our renderer uses plain Typst only; fletcher, cetz and chronos are not shipped. UML sequence diagrams are drawn as boards (participants + message arrows) instead of via chronos.
- Q8 Local model duel. Default: Ornith 1.5 35b vs flint-v1.1 on the first 8 local rows; the winner takes the rest. Result in docs/plans/w64-runs.tsv.
- Q9 Disk (2026-12-05 13:40): the Mac hovers at 14-16 GB free; the gate holds below 15 GB and voided part of the model duel. Largest candidates I did not delete without your word: `~/.cache/huggingface` 14 GB, `~/.gradle/caches`, `packages/typst_flutter/rust/target` 4.3 GB. Default: I only clear this repo's `build/` caches; tell me if one of the others may go.
- Q10 (user 15:15 "why mermaid if we build our own?") Default applied: Mermaid stays import-only for the 11 real notes and LLM output: flowchart (+ the finished erDiagram) parsers and "Convert to board". Class and sequence Mermaid parsers cut (W64.32-33); UML class and sequence come from our own boards (record cards, sequenceBoard). gantt/pie/mindmap fences stay as code.
- Q11 Phone whiteboard toolbar. Default: Add, Frame, Connect, Print, then overflow (Paste, Delete); desktop shows all. Frame design/render/w64/w64_whiteboard_light.png.
- Q12 Edge sheet. Default: Head and Tail as wrapping chip rows (10 marks each), Line as a segmented control, Label field, Delete edge; the sheet scrolls inside (one scroll).
- Q13 Family tree entry. Default: tonal "Family tree" button under the person's name and an account_tree icon in the app bar.
- Q14 Mermaid. Default: "Convert to board" text button in the fence header; after converting, a "Board: <title>" chip under the unchanged fence.

## Q15 (2026-12-05) P30 `.profiletest` vault copy is older than the real vault
2024-03-19 on the phone has no ```mermaid fences; the real vault on the Mac has two. Default applied: leave the device copy as it is (refreshing it means copying private notes over USB again); Convert to board on list-item fences is covered by a widget test. Veto if you want the copy refreshed before the release pass.

## Q16 (2026-12-05) Which more Mermaid types to import
Vault corpus: flowchart 6, gantt 3, mindmap 2, pie 2, timeline 1, xychart 1. Default applied: add mindmap (a tree, fits the board); gantt/pie/xychart are charts, not boards, so they keep the fence as is; timeline maybe later. Veto to add any.

## Answers 2026-12-05 (user)
- Q9: keep ~/.cache/huggingface for 3 days, then ask again (ask on 2026-12-08).
- Q15: go: fresh real-vault copy on the P30 as a second vault (sync off), see W64.38k.
- Q16: go: mindmap imported; gantt/pie/xychart stay as fences.
- Q17 (2026-12-06): proposed entities (W65) ship after 0.34.1, not inside it. Default applied: Wave 65 after the release.
- Q18 (2026-12-06, W66.C4): 3 empty entity board files in the real vault (list in docs/plans/w66/evidence/C4.md) only make their places show in Library › Boards. Default: leave them; you can remove each with the row menu › Delete board. Say "clean boards" and I delete all 3.
