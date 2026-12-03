# W60.16: screen-side drift, sorted (2026-12-03)

264 `screen:` entries in `design/screens.json` (463 drift in all) sorted from the code, not from a run; per-entry groups in `drift-entries.tsv`.

- (a) comparer limit, 181: A1 chip `Label · count` split by the digest (46); A2 overlay, dialog, sheet, snackbar and side-panel text sorted into the body (111, least certain); A3 title and count as two texts (4); A4 values in `EditableText` (2); A5 trail icon names read as text (2); A6 atlas chips `Article (12)` instead of `LibraryFilterChip` (12, Claude's call: use the database chip); A7 merged-cell reading order (4).
- (b) test scaffold, 53: B1 desktop grid tapped with touch, not mouse (12); B2 no modified times (3); B3 no saved views, board not scrolled (7); B4 read-only board fixture (7); B5 entity page fixture empty (12); B6 atlas `origins: const {}` (8); B7 papers saved views (4).
- (c) real screen gap, 30: C1 Add field dialog (7), C2 lock line names the column id (1), C3 entity header styles (4), C4 Structure caption and legend (2), C5 note table notice position and header colour (3), C7 Review chip row (1), C8 fourth people card below the fold (1, measured first), C9 `Has email` (11).

User decisions 2026-12-03: C9 frames say `No email`; C1 keep the shipped dialog, the frame changes; C4 keep toggle chips, add the caption; C7 keep sections, the frame changes. Rows W60.59 to W60.84 (33); W60.79 answers W60.F5.
