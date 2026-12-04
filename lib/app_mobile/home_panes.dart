part of '../app_mobile.dart';

// Widgets cut out of _HomeScreenState.build (W63.13); context is the State's.
extension _HomePanes on _HomeScreenState {
  Widget _libraryPane(Vault? v, CommunityMap? communities) => LibraryView(
    searchOpen: _librarySearchOpen,
    favoriteIds: _favoriteIds,
    recentPaths: _recentPaths(),
    boardStorage: v?.storage,
    githubClient: workspace.githubClient,
    boardDeviceId: vaultRegistry?.deviceId ?? 'unknown',
    onOpenColumns: (context, board) {
      if (v == null) return;
      if (board.scopeExtra['github_project'] is Map) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => GitHubProjectBoard(
              board: board,
              storage: v.storage,
              client: workspace.githubClient,
              deviceId: vaultRegistry?.deviceId ?? 'unknown',
            ),
          ),
        );
        return;
      }
      final boardIndex =
          index ?? const VaultIndex(notesByPath: {}, backlinksByTarget: {});
      final entityId = board.scopeEntity ?? board.id;
      final entity =
          boardIndex.notes.where((note) => note.id == entityId).firstOrNull ??
          NoteRef(
            id: entityId,
            path: '',
            title: board.title,
            outgoingLinks: const [],
          );
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => UnifiedBoard(
            entity: entity,
            sourceBoardId: board.id,
            deviceId: vaultRegistry?.deviceId ?? 'unknown',
            imageResolver: _readAsset,
            onOpenPath: _openPath,
            vault: v,
            index: boardIndex,
            setStatus: _setTaskStatus,
            mutateNote: workspace.mutateNote,
            githubClient: workspace.githubClient,
            onOpenUrl: _openUrl,
            refreshIndex: () async {
              await workspace.waitForMutationRefresh();
              return index;
            },
          ),
        ),
      );
    },
    initialTab: _libraryTab,
    onTabChanged: (tab) => _libraryTab = tab,
    articleJobs: _articleJobs,
    index: index,
    pagedNotes: _pagedLibraryNotes,
    calendar: workspace.calendar,
    dayMarks: workspace.calendarDayMarks,
    indexing: workspace.awaitingIndex,
    // Insertion order stays newest-opened-first — the shelf's
    // continue-reading card takes the first in-progress entry.
    progressByPath: {for (final r in _mergedRecent()) r.path: r.progress},
    onOpenPath: (path) {
      primaryDestination = 2;
      unawaited(_openPath(path));
    },
    onOpenDay: (day) {
      primaryDestination = 2;
      unawaited(_openDay(day));
    },
    onSetTaskStatus: _setTaskStatus,
    onSetTaskField: _setTaskField,
    imageResolver: _readAsset,
    onSetReadStatus: _setReadStatus,
    onSetRelevance: _setRelevance,
    noteToCluster: communities?.noteToCluster ?? const {},
    shelfPrefs: vaultRegistry?.shelfPrefs ?? const {},
    onShelfPrefsChanged: (prefs) {
      final registry = vaultRegistry;
      if (registry == null) return;
      // Merge against the live map: a shelf sends only its own keys.
      unawaited(registry.updateShelfPrefs({...registry.shelfPrefs, ...prefs}));
    },
    audioShelf: _audioShelf,
    onCreateNote: (kind) => unawaited(_newPage(kind: kind)),
    onCreateEntity: () => unawaited(_createEntity()),
    onOpenKindTable: (kind) => unawaited(_openEntityKindTable(kind)),
    onImportMarkdownArticles: _importMarkdownArticles,
    onReadPath: _readPath,
    onDeleteArticle: _deleteArticle,
  );

  Widget _richEditorPane(
    Vault? v,
    String? current,
    DateTime? currentDaily,
  ) => TyLogRichEditor(
    processingJobs: _processingJobs,
    notePath: current,
    issueAction:
        primaryDestination == 0 &&
            currentDaily != null &&
            v != null &&
            index != null &&
            !workspace.noteIsExtension
        ? (line) {
            final issue = index!.issues
                .where(
                  (i) =>
                      i.notePath == current &&
                      i.line == line &&
                      i.githubNumber == null,
                )
                .firstOrNull;
            if (issue == null) return null;
            final repo = issueGithubRepo(issue, index!);
            if (repo == null) return null;
            return () async {
              try {
                await sendIssueToGithub(
                  issue: issue,
                  repo: repo,
                  vault: v,
                  githubClient: workspace.githubClient,
                  mutateNote: workspace.mutateNote,
                );
                await workspace.waitForMutationRefresh();
              } catch (e) {
                if (mounted) {
                  showSnack(context, 'Could not send issue: $e');
                }
              }
            };
          }
        : null,
    readOnly: workspace.noteIsExtension,
    popupBottomY: () {
      // Only pills docked at the bottom limit the popup. While the
      // keyboard is up the pills sit at the top (see `typing`), and
      // counting them squeezed the suggestions into a strip there.
      final bounds = [_statusPillBounds, _taskClockBounds]
          .where((key) => key.currentContext != null)
          .where(
            (key) =>
                (key.currentContext!.findRenderObject()! as RenderBox)
                    .localToGlobal(Offset.zero)
                    .dy >
                MediaQuery.sizeOf(key.currentContext!).height / 2,
          )
          .map(
            (key) => (key.currentContext!.findRenderObject()! as RenderBox)
                .localToGlobal(Offset.zero)
                .dy,
          );
      if (bounds.isEmpty) return null;
      return bounds.reduce((a, b) => a < b ? a : b);
    },
    focusNode: _captureFocus,
    controller: richController,
    revealQuery: _searchRevealQuery,
    revealOffset: _searchRevealOffset,
    revealGeneration: _searchRevealGeneration,
    onInsert: _showMagicMenu,
    onApplyMagic: _applyMagic,
    onSelectMention: (item) async {
      final event = workspace.feedEvents
          .where((e) => e.id == item.id)
          .firstOrNull;
      if (event != null) {
        await workspace.materializeEvent(event.path);
        unawaited(workspace.refreshIndex(always: true));
      }
    },
    onMentionQuery: (query, kind) async {
      // Query the note index (populated the moment the vault opens), not
      // the full-text search index — the latter can take a while to finish
      // building on large SAF vaults, and mentions must resolve instantly.
      // `[[Page#part`: the sections and marked passages of that page.
      if (kind == AutocompleteTriggerKind.wikiLink) {
        if (wikiLinkPart(query) case final part?) {
          final rows = <MentionSuggestion>[];
          for (final n in pagesForPart(
            index?.notesByPath.values ?? <NoteRef>[],
            part.page,
          )) {
            final source =
                await vault?.storage.readText(n.path).catchError((_) => '') ??
                '';
            rows.addAll(partSuggestions(n, pageParts(source), part.part));
          }
          return rows;
        }
      }
      final q = foldAccents(query.trim());
      final eventSuggestions = [
        for (final e in searchFeedEvents(
          workspace.feedEvents,
          query,
          today: DateTime.now(),
          editedDay:
              index?.notesByPath[current]?.date ??
              (_dailyDateOf(current) == null
                  ? null
                  : isoDay(_dailyDateOf(current)!)),
        ))
          MentionSuggestion(
            id: e.id,
            title: e.title,
            noteKind: 'event',
            subtitle: '${e.date} · ${e.label}',
          ),
      ];
      final eventIds = eventSuggestions.map((e) => e.id).toSet();
      // Built once per query, not per candidate: _mergedRecent() allocates
      // and sorts, and it is capped at 30 entries.
      final recency = <String, int>{
        for (final (position, recent) in _mergedRecent().indexed)
          recent.path: position,
      };
      // Bare `[[` / `@` shows recently-opened notes instead of "No
      // matches" — the recency list was already computed and only ever
      // used as a tiebreaker.
      if (q.isEmpty) {
        final byPath = index?.notesByPath ?? const <String, NoteRef>{};
        return [
          ...eventSuggestions,
          for (final recent in _mergedRecent().take(8))
            if (byPath[recent.path] case final NoteRef n)
              MentionSuggestion(
                id: n.id,
                title: n.title,
                noteKind: n.kind,
                subtitle: mentionSubtitle(n),
              ),
        ];
      }
      bool matches(String s) => foldAccents(s).contains(q);
      final mentionText = richController.text;
      final mentionSelection = richController.selection;
      bool cancelled() =>
          !mounted ||
          vault != v ||
          richController.text != mentionText ||
          richController.selection != mentionSelection;
      final matchedNotes = await _mentionQueryCache.queryAsync(
        index,
        q,
        recency,
        excludedIds: eventIds,
        revision: workspace.indexRevision,
        isCancelled: cancelled,
      );
      if (cancelled()) return <MentionSuggestion>[];
      final suggestions = [
        ...eventSuggestions,
        ...matchedNotes
            .take(8)
            .map(
              (n) => MentionSuggestion(
                id: n.id,
                title: n.title,
                noteKind: n.kind,
                subtitle: mentionSubtitle(n),
              ),
            ),
      ];
      // `[[` also completes existing tags into concepts; `@` stays notes.
      if (kind == AutocompleteTriggerKind.wikiLink) {
        final tags = <String>{
          for (final n in index?.notes ?? const <NoteRef>[])
            if (!eventIds.contains(n.id)) ...n.tags,
        }.where(matches).toList()..sort();
        suggestions.addAll(
          tags
              .take(8)
              .map(
                (t) => MentionSuggestion(
                  id: t,
                  title: t,
                  kind: MentionKind.concept,
                ),
              ),
        );
      }
      // Let either trigger create a person or an ordinary note without
      // forcing a near match to an existing page.
      final typed = query.trim();
      if (typed.isNotEmpty &&
          !suggestions.any(
            (s) => s.title.toLowerCase() == typed.toLowerCase(),
          )) {
        for (final kind in ['person', 'note']) {
          suggestions.add(
            MentionSuggestion(
              id: typed,
              title: typed,
              noteKind: kind,
              subtitle: 'Create $kind',
              create: true,
            ),
          );
        }
      }
      return suggestions;
    },
    onCommandSelected: _runMagic,
    onCreateNote: (title, kind) {
      final v = vault;
      if (v == null) return null;
      final direct = 'notes/${safeNoteFileName(title.trim())}.typ';
      final existing =
          findExistingPage(index?.notes ?? const [], title) ??
          index?.notesByPath[direct];
      final id =
          existing?.id ??
          v.allocateNoteId(
            title,
            knownIds: index?.notes.map((note) => note.id).toSet() ?? <String>{},
          );
      return (
        id: id,
        create: () async {
          if (existing != null) return;
          if (!identical(vault, v)) throw StateError('Vault changed');
          final file = await workspace.createPage(title, kind: kind, id: id);
          if (mounted) showSnack(context, 'Created $file');
          unawaited(workspace.refreshIndex(always: true));
        },
      );
    },
  );

  Widget _statusPill({
    required Widget child,
    Key? key,
    bool interactive = false,
  }) => IgnorePointer(
    ignoring: !interactive,
    key: key,
    child: Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: kSpace4),
        child: Material(
          key: interactive ? _taskClockBounds : null,
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          elevation: 2,
          borderRadius: BorderRadius.circular(kRadiusLarge),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.fromLTRB(
              kSpace16,
              kSpace8,
              kSpace16,
              kSpace8,
            ),
            child: child,
          ),
        ),
      ),
    ),
  );

  Widget _statusBanner(Vault? v, {required bool error}) => ListenableBuilder(
    listenable: Listenable.merge([workspace, workspace.syncProgressTick]),
    builder: (context, _) {
      final openFailed = status.startsWith('Open failed:');
      final saveFailed = status.startsWith('Save failed');
      final markupLine = mode == 'normal'
          ? richController.syntaxErrorLine
          : null;
      final failed = openFailed || saveFailed || markupLine != null;
      final banner = failed
          ? appBanner(
              key: ValueKey(
                markupLine == null ? 'status-error' : 'markup-error',
              ),
              backgroundColor: Theme.of(context).colorScheme.errorContainer,
              content: Text(
                markupLine != null && !openFailed && !saveFailed
                    ? 'This note has broken markup on line $markupLine.'
                    : saveFailed
                    ? 'Could not save your note. Your edits are still here.'
                    : status,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      markupLine != null && !openFailed && !saveFailed
                      ? _setEditorMode('source')
                      : saveFailed
                      ? unawaited(_save())
                      : unawaited(_open()),
                  child: Text(
                    markupLine != null && !openFailed && !saveFailed
                        ? 'Open Source'
                        : saveFailed
                        ? 'Retry Save'
                        : 'Retry',
                  ),
                ),
              ],
            )
          : (v != null && (index == null || rebuildProgress != null))
          ? _statusPill(
              key: const ValueKey('status-progress'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    syncing && syncStage != null
                        ? syncStageLabel(syncStage!)
                        : status,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: kSpace4),
                  LinearProgressIndicator(value: rebuildProgress),
                ],
              ),
            )
          : const SizedBox.shrink(key: ValueKey('status-none'));
      return AnimatedSwitcher(
        key: error ? null : _statusPillBounds,
        duration: kMotionStatus,
        child: failed == error
            ? banner
            : const SizedBox.shrink(key: ValueKey('status-none')),
      );
    },
  );

  Widget _homeShell({
    required Vault? v,
    required DateTime? currentDaily,
    required String currentTitle,
    required bool desktopManaged,
    required Set<String> documentModes,
    required bool keyboardUp,
    required LinksPanel linksPanel,
    required Widget workArea,
    required bool compactHeight,
  }) {
    final wideNavigation = primaryNavIsWide(context);
    final canGoBack =
        _backViews.isNotEmpty || primaryDestination != 0 || mode != 'normal';
    final desktop =
        Theme.of(context).platform == TargetPlatform.macOS ||
        Theme.of(context).platform == TargetPlatform.windows ||
        Theme.of(context).platform == TargetPlatform.linux;
    return PopScope<void>(
      canPop: !canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        // A database draws its own header row (title, search, menu), so
        // the shell bar would be a second one above it.
        appBar: mode == 'database' && _databaseController != null
            ? null
            : PageHeader(
                compact: compactHeight,
                onSearch: mode == 'library'
                    ? () => _rebuild(
                        () => _librarySearchOpen = !_librarySearchOpen,
                      )
                    : null,
                searchActive: _librarySearchOpen,
                onMore: mode == 'library'
                    ? () => unawaited(_showMoreMenu(linksPanel))
                    : null,
                // The slot is always there, so the title never jumps when the
                // back button appears (e.g. stepping from Today to another day).
                leading:
                    canGoBack &&
                        (!desktop ||
                            _backViews.isNotEmpty ||
                            mode == 'graph' ||
                            mode == 'database')
                    ? BackButton(onPressed: _back)
                    : const SizedBox.shrink(),
                titleWidget: mode == 'journal'
                    ? _swipeDay(
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: wideNavigation ? 25 : 0,
                              ),
                              child: CompactDateTitle(
                                day: currentDaily ?? DateTime.now(),
                              ),
                            ),
                          ),
                        ),
                      )
                    : mode == 'library' || mode == 'database'
                    ? const Text('Library')
                    : mode == 'graph'
                    ? const Text('Graph')
                    : documentModes.contains(mode) && currentDaily != null
                    // The date alone (no day arrows): it opens the calendar.
                    ? _swipeDay(
                        Tooltip(
                          message: 'Calendar',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(kRadiusSmall),
                            onTap: () => unawaited(_showCalendarPicker()),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: ValueListenableBuilder<bool>(
                                  valueListenable: workspace.dirtyNotifier,
                                  builder: (context, dirty, _) => Padding(
                                    padding: EdgeInsets.only(
                                      left: wideNavigation ? 25 : 0,
                                    ),
                                    child: CompactDateTitle(
                                      day: currentDaily,
                                      dirty: dirty,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : ValueListenableBuilder<bool>(
                        valueListenable: workspace.dirtyNotifier,
                        builder: (context, dirty, _) => Text(
                          dirty ? '$currentTitle •' : currentTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                actions: [
                  ProcessingBadge(
                    jobs: _processingJobs,
                    onOpen: () => unawaited(_showProcessing()),
                  ),
                  if (mode != 'library')
                    IconButton(
                      tooltip: 'Timestamped capture',
                      icon: const Icon(Icons.more_time),
                      onPressed: () => unawaited(_captureTimestamp()),
                    ),
                  if (mode == 'journal')
                    IconButton(
                      tooltip: 'Choose journal date',
                      onPressed: () => unawaited(_showCalendarPicker()),
                      icon: const Icon(AppIcons.calendarDate),
                    ),
                  if (mode == 'normal' && _usePlainLongEditor && v != null)
                    ListenableBuilder(
                      listenable: _plainHistoryRevision,
                      builder: (context, _) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Undo',
                            icon: const Icon(Icons.undo),
                            onPressed:
                                _plainEditorKey.currentState?.canUndo == true
                                ? () => _plainEditorKey.currentState?.undo()
                                : null,
                          ),
                          IconButton(
                            tooltip: 'Redo',
                            icon: const Icon(Icons.redo),
                            onPressed:
                                _plainEditorKey.currentState?.canRedo == true
                                ? () => _plainEditorKey.currentState?.redo()
                                : null,
                          ),
                        ],
                      ),
                    ),
                  if (documentModes.contains(mode))
                    PopupMenuButton<String>(
                      tooltip: 'View mode',
                      icon: Icon(switch (mode) {
                        'read' => Icons.chrome_reader_mode_outlined,
                        'preview' => Icons.preview_outlined,
                        'source' => Icons.code,
                        'split' => Icons.vertical_split,
                        _ => AppIcons.edit,
                      }),
                      onSelected: (value) {
                        if (value == 'split') {
                          unawaited(
                            _runShellAction(_ShellAction.split, linksPanel),
                          );
                        } else {
                          _setEditorMode(value);
                        }
                      },
                      itemBuilder: (_) => [
                        for (final (value, label, icon) in const [
                          ('normal', 'Edit', AppIcons.edit),
                          ('read', 'Read', Icons.chrome_reader_mode_outlined),
                          ('preview', 'Preview', Icons.preview_outlined),
                          ('source', 'Source', Icons.code),
                          ('split', 'Split', Icons.vertical_split),
                        ])
                          PopupMenuItem(
                            value: value,
                            height: 48,
                            child: Row(
                              children: [
                                Icon(icon),
                                const SizedBox(width: kSpace12),
                                Expanded(child: Text(label)),
                                if (mode == value) const Icon(Icons.check),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ListenableBuilder(
                    listenable: Listenable.merge([
                      workspace,
                      workspace.syncProgressTick,
                    ]),
                    builder: (context, _) => SyncIconButton(
                      syncing: syncing,
                      vaultOpen: v != null,
                      storageHealthy: storageHealthy ?? true,
                      configured: cloud?.isReady ?? false,
                      desktopManaged: desktopManaged,
                      error: syncError,
                      conflicts: syncConflicts.length,
                      result: lastSync,
                      onPressed: _showSyncDashboard,
                    ),
                  ),
                ],
              ),
        floatingActionButton:
            documentModes.contains(mode) &&
                (mode == 'source' || mode == 'split')
            ? Padding(
                padding: const EdgeInsets.only(bottom: 52),
                child: FloatingActionButton.extended(
                  onPressed: _showMagicMenu,
                  icon: const Icon(Icons.auto_fix_high),
                  label: const Text('Add to note'),
                ),
              )
            : primaryDestination == 2 && mode == 'library' && !keyboardUp
            ? FloatingActionButton.extended(
                key: const ValueKey('library-new'),
                onPressed: () => unawaited(_newPage()),
                icon: const Icon(Icons.add),
                label: const Text('New'),
              )
            : null,
        bottomNavigationBar: wideNavigation
            ? null
            : PrimaryNavigationBar(
                selectedIndex: primaryDestination,
                onSelected: (destination) {
                  if (destination == 4) {
                    unawaited(_showMoreMenu(linksPanel));
                  } else {
                    unawaited(_selectDestination(destination));
                  }
                },
              ),
        body: wideNavigation
            ? Row(
                children: [
                  PrimaryNavigationRail(
                    selectedIndex: primaryDestination,
                    onSelected: (destination) {
                      if (destination == 4) {
                        unawaited(_showMoreMenu(linksPanel));
                      } else {
                        unawaited(_selectDestination(destination));
                      }
                    },
                    compactHeight: compactHeight,
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: workArea),
                ],
              )
            : workArea,
      ),
    );
  }
}
