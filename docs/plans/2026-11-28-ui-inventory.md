# UI inventory, 2026-11-28 (facts only)

Replaces `2026-10-14-ui-inventory.md` as the baseline for the whole-app reorganisation. It was read from code at `5173084e` and refreshed on 2026-11-29 at `1af97a21` (157 commits later, see section 12); the app was not run. Line numbers drift. "Office bar" and the "Ideas tab" belong to the openlabtwin repo, not TyLog.

## 1. Shell
| # | Label | Does | Condition |
|---|---|---|---|
| 0 | Today | `_showToday` | always |
| 1 | Journal | `JournalFeed` | always |
| 2 | Library | library mode | always |
| 3 | Search | pushes KnowledgeScreen (`knowledge_flow.dart:21`) | no-op without a vault |
| 4 | More | sheet; does not change the selected destination | always |

The rail replaces the bottom bar when width ≥ 900 or height < 480; with height < 480 it has no labels. With no vault, every document mode shows "Choose vault".

## 2. Tab bars and switchers
| Where | Items |
|---|---|
| Library (`work_surface.dart:566`) | Notes, Articles, Screenshots, Tasks, Calendar, Audio, Boards (Boards needs vault storage) |
| Graph Territory > "N notes" | Library tabs minus Audio and Boards |
| UnifiedBoard | Kanban / Whiteboard |
| EntityTreeToggle | list / tree, on the Notes tab and in Search |
| Search app bar popup | Search / Problems |
| Graph AtlasBar | View: Territory / Topics / Network / Neighbourhood / Timeline; Colour by: Topic / Kind / Origin; Filters sheet |

## 3. More sheet (`app_mobile.dart:2098`)
| Section | Entries | Condition |
|---|---|---|
| Switch | Vaults, Settings | always |
| Create | New page, New entity | always |
| This note | Context, Convert namespace, Share as PDF, Build PDF | a note is open; Convert namespace only when the title contains `/`; Build PDF only when the file sits in a Typst project's main directory |
| Views | Graph, Processing | Processing needs a vault |

## 4. App bar and FABs
**Shell app bar:**
- Processing badge, only while jobs are active.
- Timestamped capture.
- Journal date picker, Journal only.
- Undo / Redo, plain long editor only.
- View mode popup (Edit / Read / Preview / Source / Split).
- Sync icon.

**Daily note title:** tap opens the calendar, swipe steps a day.

**Elsewhere:**
- Graph: Export SVG and Fit; selected-node actions.
- Reading: font −/+, reading settings, Rate FAB.
- Whiteboard: Add contained pages, Paste, Add, Frame, Connect, Open, Delete.
- Kanban: GitHub repository, Sync, Add task.
- Boards tab: New GitHub project board, New whiteboard.

**FABs:** "Add to note" (Source / Split only) and Rate.

## 5. Settings (route from More > Settings, searchable, `settings_catalog.dart`)
- **General:** Appearance, PDF page size, Task reminders.
- **Calendars:** feeds, Add calendar.
- **AI:** Servers, Audio, Articles, Links, Screenshots.
- **Sync and storage:** Local folder, Vaults, Sync.
- **Extensions:** Packs, OpenLabTwin and GitHub sign-in, mounts (Allow editing, Push), Add bot vault and Add folder (desktop only), Add GitHub repo, Refresh.
- **Maintenance:** Problems, Latest health report, Duplicates, Rebuild index, Relink vault, Migrate entity types, Migrate namespace titles, Clean up imported notes, Import vault, Modules, Semantic search.
- **About:** App version (7 taps opens the P2P dev page), Check for updates, Typst help.

## 6. Pushed routes
| Route | Opened from |
|---|---|
| Search / Problems | Search tab; Maintenance > Problems |
| Triage | Problems |
| Settings and its pages | More |
| Duplicates | Maintenance |
| Sync dashboard | sync icon; Sync and storage |
| Resolve conflict | Sync dashboard |
| Processing | More, badge, snack action, audio note |
| Context | More > This note |
| UnifiedBoard | entity header Board; Boards tab |
| GitHubProjectBoard | Boards tab |
| Whiteboard | Boards tab |
| ExternalEntityPage | an OLT entity id |
| AudioNoteScreen | an audio note |
| PdfReaderScreen | a PDF attachment or citation; on open asks "Create a paper page for this PDF?" (Just read / Create) or "Choose a paper page"; has a text view (Previous / Next page, Save highlight) and a Highlights list (Paper passages, Device highlights, each with Comment and New note from passage) |
| ImageCropPage | an editor image |
| "N notes" | Graph |
| P2P page | hidden dev switch |

## 7. Bottom sheets (36 `showAppSheet` calls)
- **Shell and maintenance:** More, Vaults, Semantic search, Modules, Graph filters.
- **Capture:** Share (Android intent), Audio Record / Import, Recorder, Share from person, Export as, Which text?
- **Entity page:** Entity timeline, Loans / Out now, Contains.
- **Incoming:** Incoming itself, plus its Mention target, equipment, tag, item actions and OLT detail sheets.
- **Day and screenshots:** Agenda (short screens), Screenshot actions.
- **Editor:** Add to note (Magic, now with Draft note in project chapters), Link to page part (Whole page or a heading), Citations, Note picker, Highlight, Reference actions, Link owner, Add task card.
- **Problems and sync:** Duplicate owners, Resolve N conflicts.
- **Settings:** AI server editor.
- **Reading:** Rate.
- **Project build:** Draft / Final (draft notes shown or hidden).

## 8. Floating and persistent UI
- **Top:** error banner.
- **Pills:** status pill (index and sync progress; moves to the top while typing) and task clock pill.
- **Today:** Agenda and Continue reading take at most 45% of the height and hide while typing.
- **Daily notes:**
  - IdeaHubStrip above the note.
  - Below the note (at most 50%): "N formatting fixes" (opens the format-fix dialog, Fix all), "N lines to review", then "More · N incoming · N references", which holds the Incoming strip (incoming items, OLT, GitHub conflicts, lab refusals, bot items), Incoming suggestions, Out now and linked references.

## 9. Entity and note pages
- **EntityHeader:**
  - Avatar: tap changes the kind icon.
  - Title and kind.
  - Actions: Loans, Timeline, Board, Edit details, Fill info, Add to Google Calendar. Below 600 px they show as icons only.
- **Relationships and details:** Part of chips, Add parent, Contains N. Details (N) holds aliases, tags, GitHub repo and properties.
- **Linked references:** below the page, at most 40%. On `paper` they move above the page as "Thoughts elsewhere", with a "Cited in" group for notes that cite its citekey.
- **Kind-specific:** IdeaProperties on ideas. Screenshot, article and audio notes each have their own view.
- **Incoming sheet:** Recluster, Run suggestions, cluster changes, mentions, tasks and dates, Fill info drafts, OCR, OLT bookings, Vault health.

## 10. Duplicates (same action, 2+ places)
| Action | Places |
|---|---|
| Sync dashboard | sync icon; Settings |
| Problems | Maintenance; Search popup |
| New page / entity | More; two empty states; `[[`/`@` create; note picker create |
| Tasks | Library tab; Today "All tasks" |
| Processing | More; badge; snack; audio note |
| Incoming | suggestions tile; review tile; strip; Fill info snack |
| Namespace migration | More (this note); Maintenance |
| Timestamped capture | shell app bar; Search app bar; Android share |
| Day picker | Today title; Journal icon; Calendar tab |
| Edit metadata | header Edit details; Context |
| Part of | Add parent; Magic "Part of…" |
| Loans | header; Out now; Incoming offers |
| Boards | header Board; Library > Boards |
| Tree view | Notes tab; Search |
| Typst help | About; Preview "Explain error" |
| PDF export | This note > Share as PDF; This note > Build PDF (project files show both, same group) |
| Passage actions | reader "Passage saved" dialog; Highlights row menu |
| Audio recording | Audio tab; Magic; Android assist, shortcut and tile; share |
| Modules | Maintenance; Extensions > Packs (update only) |
| Duplicates | Maintenance merge; Problems sheet (open only) |
| Updates | About; silent launch check |

## 11. Orphans, hidden-only entries and bugs
- **Fixed 2026-11-29 (uncommitted):** Settings > Sync and storage > Vaults used to pop the route and drop the result; it now closes Settings and opens the Vaults sheet.
- **Dead code:** `openEntityWhiteboard` has no callers. The paper page generator is used only by `tool/thesis_papers.dart`.
- **Long-press only:**
  - Task status menu (the only way to set "doing", which starts the clock).
  - Reference Rename / Edit / Remove.
  - Incoming strip decisions.
  - Screenshot actions.
  - Article delete.
- **Hidden in one place only:**
  - Split: only in the View mode popup.
  - Kind icon: only by tapping the avatar.
  - Idea toggle: only on notes that are already ideas.
  - Send issue to GitHub: only on today's note.
  - Recluster and Run suggestions: only in the Incoming header.
- **Platform-only:**
  - Android: share sheet, record intents, Move to app storage.
  - Desktop: Add folder, Add bot vault.
  - macOS: OCR folder.
  - Dev builds: P2P page.

## 12. Changes between `5173084e` and `1af97a21`
UI-relevant work in the 157 commits: Typst projects (Build PDF, Draft / Final, draft notes, project preview), paper pages (create or choose one when a PDF opens, Cited in, passage comments, a PDF text view), the daily "N formatting fixes" tile with a Fix all dialog, Link to page part, search rows that say why they matched, and creating an existing page now opening it ("Opened existing page ..."). Nothing moved in the shell, the Library tabs or Settings. The design guard caught two new violations (the passage comment field had no border, the Highlights row menu had no tooltip); both fixed.

The space under the daily note is now three rows deep before the Incoming strip (formatting fixes, lines to review, More · incoming · references), and the PDF reader asks a question every time an unlinked PDF opens.
