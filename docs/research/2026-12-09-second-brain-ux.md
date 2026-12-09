# Second-brain products in 2026: AI, typed structure and UX

Date: 2026-12-09. Input to the Tylog-Agent-Memo (`docs/plans/2026-12-09-tylog-agent-memo/README.md`). Logseq OG, Logseq DB and Tine are covered in `docs/audit-pkms-comparison.md` and are not repeated.

Method: official docs, changelogs and GitHub pages fetched on 2026-12-09. Each claim carries a source number from the list at the end. "Unknown" means the primary source did not say; I did not fill the gap with guesses. Several sources were read through search snippets or a summarising fetch tool, so exact wording of scopes and plan limits should be re-checked before it goes into the thesis.

## 1. Product comparison

### 1.1 Typed structure and setup cost

| Product | How typing works | Setup effort | Source |
|---|---|---|---|
| Obsidian | No built-in types. Folders, tags and frontmatter properties; Bases (database views) over properties. | Fully manual. Convention lives in the user's head or in plugins. | [1] |
| Tana | Supertag turns any node into a typed object. Each tag carries a template of fields, defaults, and "auto-initialize" rules per field. Tagged nodes become a searchable table. | Medium to high. Fields, auto-init rules, search nodes and child tags are all configured by hand. AI suggests fields for a new supertag. Deleting a tag in use leaves orphaned marks, so docs advise untagging or merging first. | [2] |
| Capacities | Every object has a type: built-in basic types (fixed properties) or custom types with user-added properties and layouts. | Low to medium. Settings, Object Types, Add property. Docs have a "when to create a new object type" guide, which shows the decision itself is hard. | [3][4] |
| Anytype | Types and relations (properties) are first-class, with templates. | Unknown from primary sources fetched; the MCP/API docs expose Types and Templates, so they are user-editable objects. | [5][6] |
| Heptabase | Tags with properties and "tag databases"; the main structure is spatial (cards on whiteboards). | Low: typing is optional, whiteboards carry most of the meaning. | [7] |
| Notion | Databases with typed properties. | Unknown from the pages fetched; the model is well known but I did not cite a primary page. | [8] |
| Mem | Collections (many-to-many, no folders). No typed fields found. | Very low. Mem Chat can suggest collections from recent notes. | [9][10] |
| Reflect | Unknown. Notes with backlinks; Reflect Open stores local Markdown. | Unknown. | [11] |
| Reor, Khoj | No typing. Reor links by vector similarity; Khoj is search and chat over documents. | None. | [12][13] |
| Saner.ai | "Smart automatic tagging" claimed in third-party listings only. | Unknown, no official source found. | [14] |

### 1.2 AI features: automatic vs proposed, and review

| Product | Automatic | Proposed or on request | How the user reviews | Source |
|---|---|---|---|---|
| Obsidian + Smart Connections | Local embeddings, a live "Connections" list for the open note, with similarity score. | The user drags a result into the note to make a link. Results can be hidden or pinned. | The user decides every link. Hide and pin are the correction tools. | [15] |
| Obsidian + Copilot | Nothing silent. | Agent mode (OpenCode, Claude Code, Codex) edits files with "permissions you control". Desktop only. | Approval step not described in the page; unknown. | [16] |
| Tana | Per-supertag autofill of title, fields, description. Meeting tag auto-detects people, orgs, tasks, locations. AI instructions tell AI which nodes to tag. | Field suggestions for new supertags. | In-outline; no confidence display described. Unknown. | [2] |
| Capacities | Unknown from fetched sources. | AI assistant per space; MCP tools for agents. | Trash restorable for 30 days when agents delete. | [17] |
| Heptabase | None found. | Chat on a whiteboard with context added by "+" or "@". Skills and Space Instructions can be run or edited by agents. | Selected cards shown in an interactive view in compatible apps. | [7][18] |
| Notion | Agent creates Memories during chats. | Custom Agents act on their own access. | Memories database is editable. | [19][20] |
| Mem | Chat creates or updates a note when told to remember; "proactively" files into a matching collection. | Summaries, drafts and edits on request. Drafts become new notes, often auto-filed. | No undo documented; version history shows diffs. Docs warn bulk reorganisation is hard to undo. | [10] |
| Reor | Automatic similarity links in a sidebar. | Local chat. | Project archived 2026-03-07. | [12] |
| Khoj | Scheduled research and notifications. | Chat with custom agents. | Unknown. | [13] |

### 1.3 Agent access

| Product | Interface | Read | Write | Permission model | Source |
|---|---|---|---|---|---|
| Obsidian | Official CLI since desktop 1.12.4 (2026-02-27) for scripting; no official MCP found. Community "Vault Operator" runs an MCP server. | CLI search and read. | Rename and daily-note commands. | Official: unknown. Community plugin: per-category toggles (read, write, plugin API, command, MCP, web) and a `.obsidian-agentignore` file. | [21][22] |
| Tana | Local MCP inside the desktop app, `localhost:8262/mcp`, labelled Alpha. Only works while the app is open. | Search, read nodes, read supertag schemas. | Create and edit nodes (`edit_node` does search-and-replace on name or description). | Scopes: unknown. | [23] |
| Capacities | Hosted MCP, OAuth 2.1 with PKCE. | Search, fetch, list, backlinks, tags, object types and their properties and templates. | Create (max 20 per call), update, append to daily note, upload, trash. | Real scopes: `mcp:read`, `mcp:write`, `offline_access`. One space chosen at connect time. Trash restorable 30 days. Creation quota 10,000 objects, +500 per month. | [17] |
| Anytype | Local API on localhost, plus official `anytype-mcp` (npm, MIT). Works offline. | Objects, properties, types, templates. Responses trimmed by default to save tokens; `full_response: true` returns everything. | Create, edit, delete objects. | One API key per grant (4-digit challenge in the desktop app), revocable. No scopes documented; a key can edit or delete. | [6][24] |
| Heptabase | Hosted MCP, OAuth sign-in. | Cards, journals, whiteboards, tag databases, PDFs, highlights, backlinks. | Create and edit cards, tags, Inbox processing, trash and restore, whiteboard edits, Space Instructions, skills. | Read-only vs write chosen at connect; no named scopes. Needs a paid plan. Some actions need the app open. | [7] |
| Notion | Hosted MCP, OAuth. | Search workspace. | Create and edit pages, manage databases, read and create Memories. | Workspace admins manage MCP clients. Scopes: unknown. Custom Agents have no workspace-wide access by default. | [8][19][25] |
| Mem | Hosted MCP, OAuth, 22 tools. | Notes, semantic search, collections. | Create, edit, organise, trash and restore. | Per-tool scopes: unknown. | [26] |
| Reflect | Local MCP in the desktop app (`127.0.0.1:7676/mcp`), added 2026-03, editing added 2026-04 (dates from a third-party timeline). Reflect Open (2026-07) keeps Markdown files and a CLI. | Search, read. | Edit, write. | Unknown. | [11][27] |
| Khoj | Own API and clients. | Documents. | Unknown. | Unknown. | [13] |
| Saner.ai | Unknown. | Unknown. | Unknown. | Unknown. | [14] |

### 1.4 Graph and atlas views

| Product | Graph | Verdict from primary or user sources | Source |
|---|---|---|---|
| Obsidian | Global and local graph. | Recurring forum complaints: global graph becomes unreadable as the vault grows, cannot show types or labelled relations, and one thread reports a 130k-note vault failing. Defenders say local graph plus filters works. Treat as user opinion. | [28] |
| Capacities | Object graph with property names as link labels; docs conflict on whether a whole-space graph exists. | Local graph is the safe reading. | [29] |
| Heptabase | Whiteboard is the map, arranged by the user. | A third-party site says 100 to 150 cards per whiteboard lag; not confirmed by Heptabase. The spatial layout is authored, so it is not decorative. | [7][30] |
| Tana, Anytype, Notion, Mem, Reflect | No graph view found in the sources read. | Unknown. | none |
| Reor | Similarity sidebar instead of a graph. | Archived. | [12] |

### 1.5 Local-first, file format, lock-in

| Product | Storage | Lock-in | Source |
|---|---|---|---|
| Obsidian | Local Markdown files. Smart Connections embeddings stay local and work on mobile. | Low. | [15] |
| Tana | Cloud workspace; local MCP needs the app open. Export format unknown. | Medium to high (unknown export). | [23] |
| Capacities | Cloud; hosted MCP and API. | Medium. Export unknown. | [17] |
| Anytype | Local-first, works offline, local API. | Low to medium. Export format unknown. | [6] |
| Heptabase | Cloud account; MCP requires a paid subscription. | Medium. | [7] |
| Notion | Cloud. | High. Memories require Business or Enterprise plan. | [19] |
| Mem | Cloud, hosted MCP. | Medium. | [26] |
| Reflect | Classic is cloud; Reflect Open (2026-07) is local Markdown with a bring-your-own AI provider. | Low for Open. | [27] |
| Reor, Khoj | Local files (Reor), self-hostable (Khoj, AGPL). Reor archived 2026-03-07. | Low. | [12][13] |

### 1.6 Memory of the user across AI sessions

| Product | Memory | Shown and corrected | Source |
|---|---|---|---|
| Notion | Yes. Notion Agent writes Memories in chats; MCP-connected tools can read and create them. Private per user. | Settings, Notion AI, Memory: a Memories database (edit or delete rows) and an "About page" summary. Toggle "Use memories" per user; admin switch per workspace; Custom Agents off by default. | [19] |
| Heptabase | Space Instructions (a card the agent reads) and skills, not a learned memory. | Plain card, editable. | [7][18] |
| Mem | Docs do not describe persistent preference memory. The notes themselves are the memory. | Version history for edits. | [10] |
| Obsidian ecosystem | Community plugin claims shared vault memory across clients; not an official feature. | Files on disk. | [22] |
| Tana, Capacities, Anytype, Reflect, Khoj | Unknown. | Unknown. | none |

## 2. UX synthesis

### 2.1 Common journeys

1. Capture: quick note, voice memo, web clip, email or calendar event. Tana types voice memos and calendar events on arrival; Mem captures through chat; Heptabase has an Inbox that agents can process ([2][10][7]).
2. Organise: either the user types (supertag, object type, tag) or the AI files (Mem collections, Saner "smart tagging" claim). Tana sits in between: the user defines the schema, the AI fills the fields.
3. Retrieve: semantic search and "related notes" panels (Smart Connections, Reor, Mem semantic search), or structured views (Tana tables, Obsidian Bases).
4. Reuse with AI: chat grounded on notes, then agents through MCP. Almost every product shipped an MCP server in 2026 (Capacities, Heptabase, Notion, Mem, Reflect, Tana alpha, Anytype). What differs is the permission model.

### 2.2 Where users get stuck

| Problem | Evidence |
|---|---|
| Ontology setup cost | Tana ships field suggestions and per-field auto-init rules because blank supertags are hard to design; Capacities publishes a guide on when to create a new type; a Tana early user said the local MCP needs "quite a bit of configuration" because every workspace is unique ([2][4][23]). |
| AI noise | Mem docs warn that chat struggles with large workspaces and that bulk reorganisation is hard to undo ([10]). Smart Connections gives hide and pin because related-note lists are noisy ([15]). |
| Trust | Mem files drafts into collections automatically and documents no undo ([10]). Capacities and Mem make agent deletes recoverable (30 days; trash and restore) ([17][26]). |
| Privacy | Copilot and Notion route prompts to external models; local options (Smart Connections, Reor, Anytype API, Tana local MCP) exist but Reor is archived ([12][16][23]). Notion Memories are private per user and can be switched off per user and per workspace ([19]). |
| Graph overload | Obsidian users report the hairball at scale and ask for typed nodes and labelled edges ([28]). |
| Vendor limits | Heptabase MCP needs a paid plan and the app open for several actions; Tana local MCP only works while the app runs ([7][23]). |

### 2.3 Patterns that work

| Pattern | Where seen |
|---|---|
| Review queue / Inbox that agents can drain | Heptabase Inbox processed over MCP ([7]). |
| Per-item controls on suggestions: hide, pin, drag to accept | Smart Connections ([15]). |
| Similarity score beside each suggestion | Smart Connections ([15]). No product in the sources shows calibrated confidence. |
| Recoverable agent deletes | Capacities 30-day restore; Mem and Heptabase trash and restore ([17][26][7]). |
| Real scopes at connect time | Capacities `mcp:read` / `mcp:write` ([17]); Heptabase read-only vs write ([7]); community Obsidian plugin per-category toggles and ignore file ([22]). |
| Memory as an editable database the user can read | Notion Memories database plus "About page" ([19]). |
| Instructions as a plain card or page | Heptabase Space Instructions ([7]). |
| Per-field AI fill that excludes chosen fields | Tana custom autofill ([2]). |
| Token-trimmed agent responses with an opt-in full mode | Anytype MCP `full_response` ([24]). |
| Version history as the undo for AI edits | Mem ([10]). |

Not found in any source: inline provenance (which source produced this suggestion) and calibrated confidence. That is the open space for Tylog.

## 3. UX implications for TyLog's memo

| Memo decision | Copy | Avoid | One concrete UX recommendation |
|---|---|---|---|
| Agent modes (notes-assist, memory mode) | Capacities and Heptabase: read and write chosen at connect time, with restorable deletes. Notion: memory is opt-in per user and off by default for custom agents. | Anytype's single all-powerful key and Mem's undocumented scopes. Auto-filing without undo (Mem). | A mode picker per agent in settings with three states: off, read-only, notes-assist, memory. Show the current mode as a chip in the status area. Every agent write lands in Incoming or is reversible for 30 days. |
| Source lens (origins code, file, agent; hidden by default) | Smart Connections' hide and pin per result; Copilot-style "context included" transparency. | A global toggle that silently changes counts. | Every row and node shows a small origin badge. The lens is a filter chip row, hidden origins show a "3 hidden" counter so nothing disappears silently. |
| Repo atlas map | Heptabase: layout the user can read and arrange; Capacities: edge labels carry the relation name. | Obsidian's global hairball, untyped edges, unbounded node counts. | Open the atlas scoped to one repo or one community, never the whole vault. Colour by community, label edges with relation and confidence, cap visible nodes and offer "show more". |
| Memory timeline | Notion Memories as a readable, editable list with an "about me" summary. | Hidden memory the user cannot see or correct. | A timeline of episodes and promoted facts with as-of date picker. Each fact has "supersede" and "forget" actions and shows the Decision that promoted it. |
| Cross-links view | Smart Connections' connections list: score, drag to link, hide, pin. Capacities backlink listing by property. | Showing similarity as certainty. Mixing auto-detected and human links without marking which is which. | Group by origin (human, extractor, agent). Show the extractor and score on each row, and a one-tap accept or hide. Keep hidden items restorable ("Unhide all"). |
| Incoming as a review queue | Heptabase Inbox processed by agents; Smart Connections accept-by-drag; Tana's per-field AI scoping. | Mem-style silent filing. Queue floods: Mem docs show large bulk changes are hard to review. | Batch by source and by derivation run, with accept-all for exact restatements only (per the memo) and per-item accept, reject, edit for the rest. Show provenance inline (source file, extractor@version) and a count in the dock. Rejections feed back so the same proposal does not return. |

Open question for the memo: no surveyed product shows calibrated confidence. If TyLog shows the graphify-style score, label it as extractor score, not probability, until the memory benchmarks measure calibration.

## Sources

1. Obsidian, desktop changelog 1.12.4: https://obsidian.md/changelog/2026-02-27-desktop-v1.12.4/
2. Tana, supertags: https://outliner.tana.inc/learn/features/supertags
3. Capacities, properties: https://docs.capacities.io/reference/properties
4. Capacities, when to create a new object type: https://docs.capacities.io/tutorials/when-to-create-new-object-type
5. Anytype, docs index: https://doc.anytype.io/
6. Anytype, Local API: https://doc.anytype.io/anytype/features/integrations/local-api.md
7. Heptabase, how to use Heptabase MCP: https://support.heptabase.com/en/articles/12679581-how-to-use-heptabase-mcp
8. Notion, MCP: https://developers.notion.com/docs/mcp
9. Mem, help index: https://help.mem.ai/llms.txt
10. Mem, Chat: https://help.mem.ai/features/chat.md
11. Reflect, MCP support for coding agents: https://reflect.app/blog/mcp-support-for-coding-agents
12. Reor repository (archived 2026-03-07): https://github.com/reorproject/reor
13. Khoj repository: https://github.com/khoj-ai/khoj
14. Saner.ai (third-party listing only): https://dataconomy.com/tools/saner-ai/
15. Smart Connections: https://github.com/brianpetro/obsidian-smart-connections
16. Copilot for Obsidian: https://github.com/logancyang/obsidian-copilot
17. Capacities, MCP: https://docs.capacities.io/developer/model-context-protocol
18. Heptabase, Work with AI: https://wiki.heptabase.com/work-with-ai
19. Notion, agent memories: https://www.notion.com/help/view-your-notion-agent-memories
20. Notion, custom agents sharing and permissions: https://www.notion.com/help/custom-agents-sharing-and-permissions
21. Obsidian, desktop changelog 1.12.2: https://obsidian.md/changelog/2026-02-18-desktop-v1.12.2/
22. Obsidian community plugin Vault Operator: https://community.obsidian.md/plugins/vault-operator
23. Tana, local API and MCP: https://tana.inc/docs/local-api-mcp and https://outliner.tana.inc/learn/guides/ai-assistants-mcp
24. Anytype MCP: https://github.com/anyproto/anytype-mcp (README: https://raw.githubusercontent.com/anyproto/anytype-mcp/main/README.md)
25. Notion MCP, via the Notion developer docs above [8] (admin controls stated there)
26. Mem, MCP overview: https://docs.mem.ai/mcp/overview.md
27. Reflect Open: https://reflect.app/blog/reflect-open (timeline dates: https://yespress.io/products/reflect.md, third party)
28. Obsidian forum, graph view threads: https://forum.obsidian.md/t/whats-the-point-of-the-graph-view-how-are-you-using-it/71316 and https://forum.obsidian.md/t/obsidian-graph-view-doesnt-work-for-a-large-vault/106287.md
29. Capacities, graph view: https://docs.capacities.io/reference/graph-view
30. Heptabase lag claim, third party: https://hjarni.com/compare/hjarni-vs-heptabase.md
