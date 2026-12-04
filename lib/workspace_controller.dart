import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:typst_flutter/typst_flutter.dart';
import 'package:tylog_core/tylog_core.dart'
    show
        Mount,
        encodeMounts,
        parseMounts,
        mountsSettingsPath,
        CompositeVaultStorage,
        runClusterStep,
        ClusterSnapshot;
import 'package:tylog_core/enrich.dart' show selfHealAutoEntities;
import 'package:tylog_core/safe_file_name.dart';

import 'package:tylog_core/graph.dart';
import 'package:tylog_core/tylog_core.dart'
    show
        Decision,
        HealOutcome,
        HealRecord,
        HealRefused,
        appendHealRecords,
        applyHealRecord,
        declineHealRecord,
        detectHeal,
        healHost,
        readHealer,
        healPreview,
        loadHealLedger,
        loadRedirects,
        undoHealRecord,
        appendDecisions,
        loadOntology,
        redirectDecisionSource;

import 'bot_vault/decisions.dart' show checkBotManifest;
import 'calendar_feeds.dart';
import 'connectors/connector.dart';
import 'github/github_auth.dart';
import 'github/github_client.dart';
import 'github/github_outbox.dart';
import 'github/module_updates.dart';
import 'package:tylog_core/tylog_core.dart'
    show
        ModulePack,
        listInstalledModules,
        moduleRecordPath,
        partOfTargets,
        partOfValue;
import 'github/mount_fetcher.dart';
import 'kind_registry.dart';
import 'widgets/constants.dart'
    show kindRegistry, kindIconPalette, ontologyDomains;
import 'database/note_persistence.dart';
import 'database/revision_publisher.dart';
import 'database/tylog_database.dart';
import 'diagnostics/startup_trace.dart';
import 'models.dart';
import 'nextcloud_sync.dart';
import 'nextcloud_sync/push_client.dart';
import 'package:tylog_core/validation.dart';
import 'scanner.dart';
import 'settings_path.dart';
import 'package:tylog_core/search_index.dart';
import 'task_scheduler.dart';
import 'tylog_assets.dart';
import 'vault.dart';
import 'vault_lock.dart';
import 'vault_registry.dart';
import 'vault_storage.dart';
import 'vault_worker.dart';
import 'thesis/project_bibliography.dart';
import 'package:tylog_core/values.dart';
import 'widgets/heal_cards.dart' show HealCard;

part 'workspace_heal.dart';
part 'workspace_note_rename.dart';
part 'workspace_note_merge.dart';

class NoteDeletedException implements Exception {
  @override
  String toString() => 'this note was deleted';
}

class WorkspaceSyncNotConfigured implements Exception {
  const WorkspaceSyncNotConfigured();
}

class WorkspaceController extends ChangeNotifier {
  WorkspaceController({
    required this.taskScheduler,
    this.isComposing = _notComposing,
    this.inspector,
    Future<void> Function(Iterable<TaskRef>)? reconcileTasks,
    this.fetchFeed = fetchCalendarBody,
    this.database,
    this.databaseForVault,
    DateTime Function()? now,
    bool? useForegroundService,
    this.githubClientFactory,
    this.mountCacheDirectory,
  }) : _reconcileTasks = reconcileTasks ?? taskScheduler.reconcile,
       _now = now ?? DateTime.now,
       _useForegroundService = useForegroundService ?? Platform.isAndroid;

  final Map<String, ModulePack> moduleUpdates = {};
  Future<void>? _moduleCheck;
  Future<void> checkModuleUpdates({bool automatic = false}) => _moduleCheck ??=
      _checkModuleUpdates().whenComplete(() => _moduleCheck = null);

  Future<void> _checkModuleUpdates() async {
    final opened = vault;
    if (opened == null) return;
    try {
      final modules = await listInstalledModules(opened.storage);
      for (final module in modules.where((m) => m.github != null)) {
        if (vault != opened) return;
        final path = moduleRecordPath(module.id);
        final record = Map<String, dynamic>.from(
          jsonDecode(await opened.storage.readText(path)) as Map,
        );
        final last =
            DateTime.tryParse(record['updateAttemptedAt'] as String? ?? '') ??
            module.updateCheckedAt;
        if (last != null && _now().difference(last) < const Duration(days: 7)) {
          continue;
        }
        record['updateAttemptedAt'] = _now().toIso8601String();
        await opened.storage.writeText(path, jsonEncode(record));
        try {
          final pack = await checkModuleUpdate(await githubClient(), module);
          if (vault != opened) return;
          final current = Map<String, dynamic>.from(
            jsonDecode(await opened.storage.readText(path)) as Map,
          );
          if ((current['source'] as Map?)?['github'] != module.github ||
              (current['version'] ?? '0') != module.version) {
            continue;
          }
          current['updateAvailableVersion'] = pack?.version;
          current['updateCheckedAt'] = _now().toIso8601String();
          await opened.storage.writeText(path, jsonEncode(current));
          if (pack == null) {
            moduleUpdates.remove(module.id);
          } else {
            moduleUpdates[module.id] = pack;
          }
        } catch (_) {
          // Offline or rate-limited checks are silent.
        }
      }
      if (vault == opened) notifyListeners();
    } catch (_) {
      // A background check must never block opening a vault.
    }
  }

  final GitHubClient Function(String?)? githubClientFactory;
  final Directory? mountCacheDirectory;
  MountFetcher? _mountFetcher;
  final _mountOperations = <String, Future<void>>{};

  Future<T> _withMountLock<T>(String id, Future<T> Function() action) async {
    final previous = _mountOperations[id];
    final done = Completer<void>();
    _mountOperations[id] = done.future;
    try {
      if (previous != null) await previous;
      return await action();
    } finally {
      done.complete();
      if (identical(_mountOperations[id], done.future)) {
        _mountOperations.remove(id);
      }
    }
  }

  String get _vaultKey =>
      sha1.convert(utf8.encode(entry!.id)).toString().substring(0, 12);
  Future<Directory> get mountCache async {
    final key = _vaultKey;
    final root =
        mountCacheDirectory ??
        Directory('${(await getApplicationSupportDirectory()).path}/mounts');
    // shortcut: old shared mount and outbox directories can be deleted later.
    return Directory('${root.path}/$key');
  }

  Future<GitHubOutbox> get githubOutbox async {
    final key = _vaultKey;
    final root =
        mountCacheDirectory?.parent ?? await getApplicationSupportDirectory();
    return GitHubOutbox(Directory('${root.path}/github-outbox/$key'));
  }

  Future<MountFetcher> get mountFetcher async {
    final existing = _mountFetcher;
    if (existing != null) return existing;
    final key = _vaultKey;
    final cache = await mountCache;
    final fetcher = MountFetcher(
      cache: cache,
      clientProvider: githubClient,
      reload: reloadMounts,
      outbox: GitHubOutbox(
        Directory('${cache.parent.parent.path}/github-outbox/$key'),
      ),
    );
    if (entry != null && _vaultKey == key) _mountFetcher ??= fetcher;
    return fetcher;
  }

  Future<GitHubClient> githubClient() async =>
      (githubClientFactory ?? GitHubClient.new)(await githubToken());
  List<GitHubOutboxEntry> githubConflicts = [];

  Future<void> loadGitHubConflicts() async {
    final opened = vault;
    final generation = _vaultGeneration;
    final conflicts = <GitHubOutboxEntry>[];
    final githubMounts = mounts.where((mount) => mount.source.kind == 'github');
    if (githubMounts.isNotEmpty) {
      final outbox = await githubOutbox;
      for (final mount in githubMounts.toList()) {
        conflicts.addAll(
          (await outbox.entriesFor(
            mount.id,
          )).where((entry) => entry.state == 'conflict'),
        );
      }
    }
    if (opened != null && _owns(opened, generation)) {
      githubConflicts = conflicts;
      notifyListeners();
    }
  }

  Future<bool> resolveGitHubConflict(
    GitHubOutboxEntry entry,
    String action,
  ) async {
    final mount = mounts.firstWhere((mount) => mount.id == entry.mountId);
    final outbox = await githubOutbox;
    final meta = File(
      '${(await mountCache).path}/${mountCacheName(mount)}/.tylog-mount.json',
    );
    await _withMountLock(mount.id, () async {
      if (action == 'keep-mine') {
        await outbox.keepMine(entry, await githubClient(), mount, meta);
      } else {
        await outbox.takeTheirs(entry, meta);
      }
    });
    await loadGitHubConflicts();
    final resolved = !(await outbox.entriesFor(
      mount.id,
    )).any((e) => e.id == entry.id);
    if (resolved) await reloadMounts();
    return resolved;
  }

  Timer? _githubPushTimer;
  Future<void>? _githubPushFlight;

  Future<void> pushPending() {
    if (_disposed || vault == null || _vaultOpens.isNotEmpty) {
      return Future.value();
    }
    return _githubPushFlight ??= _pushPending().whenComplete(() {
      _githubPushFlight = null;
    });
  }

  Future<void> _pushPending() async {
    final opened = vault!;
    final generation = _vaultGeneration;
    final client = await githubClient();
    final outbox = await githubOutbox;
    final cache = await mountCache;
    for (final mount in List<Mount>.of(mounts.where((m) => m.push))) {
      if (!_owns(opened, generation) || _vaultOpens.isNotEmpty) return;
      await _withMountLock(
        mount.id,
        () => outbox.pushAll(
          client,
          mount,
          File('${cache.path}/${mountCacheName(mount)}/.tylog-mount.json'),
        ),
      );
    }
    if (_owns(opened, generation)) await loadGitHubConflicts();
  }

  void pushPendingInBackground() {
    unawaited(
      pushPending().catchError((Object error) {
        if (!_disposed && vault != null) {
          status = 'Could not push extensions: $error';
          notifyListeners();
        }
      }),
    );
  }

  Future<void> refreshMount(Mount mount, {bool automatic = false}) async {
    final opened = vault;
    final generation = _vaultGeneration;
    try {
      await _withMountLock(mount.id, () async {
        if (opened == null || !_owns(opened, generation)) return;
        await (await mountFetcher).refresh(mount, automatic: automatic);
      });
    } catch (error) {
      if (opened != null && _owns(opened, generation)) {
        status = 'Could not refresh ${mount.name}: $error';
        notifyListeners();
      }
    }
  }

  final Future<String> Function(String) fetchFeed;
  List<FeedEvent> feedEvents = [];
  Map<String, dynamic> calendarSettings = {};
  Timer? _feedTimer;
  Future<void>? _feedFlight;
  Future<void> _settingsWriteTail = Future<void>.value();
  final Map<String, Future<String>> _eventCreates = {};
  final TaskScheduler taskScheduler;
  final bool Function() isComposing;
  final TypstInspector? inspector;
  final Future<void> Function(Iterable<TaskRef>) _reconcileTasks;
  final DateTime Function() _now;
  final bool _useForegroundService;
  final Future<TyLogDatabase?>? database;
  final Future<TyLogDatabase?> Function(VaultEntry entry)? databaseForVault;

  Vault? vault;
  List<Mount> mounts = const [];
  Map<String, String> _mountPaths = const {};
  VaultEntry? entry;
  VaultIndex? index;
  List<ExternalEntity> externalEntities = const [];

  VaultIndex? _mergedIndex;
  VaultIndex? _mergedSource;
  int _mergedRevision = -1;

  void setExternalEntities(List<ExternalEntity> entities) {
    externalEntities = List.unmodifiable(entities);
    _mergedSource = null;
    final merged = entityIndex;
    linkResolver = merged == null ? null : LinkResolver(merged.notes);
    searchRevision++;
    notifyListeners();
  }

  VaultIndex? get entityIndex {
    final current = index;
    if (current == null || externalEntities.isEmpty) return current;
    if (identical(_mergedSource, current) && _mergedRevision == indexRevision) {
      return _mergedIndex;
    }
    _mergedSource = current;
    _mergedRevision = indexRevision;
    return _mergedIndex = _mergeExternal(current);
  }

  VaultIndex _mergeExternal(VaultIndex current) {
    if (externalEntities.isEmpty) return current;
    return VaultIndex(
      version: current.version,
      queryVersion: current.queryVersion,
      notesByPath: {
        ...current.notesByPath,
        for (final entity in externalEntities) entity.id: entity.toNoteRef(),
      },
      backlinksByTarget: current.backlinksByTarget,
      attachmentBacklinksByPath: current.attachmentBacklinksByPath,
      problems: current.problems,
      tasks: current.tasks,
      issues: current.issues,
      issueLines: current.issueLines,
    );
  }

  String? note;
  Mount? _pushMountFor(String path) {
    final parts = path.split('/');
    if (parts.length < 3 || parts.first != 'ext') return null;
    return mounts
        .where((mount) => mount.id == parts[1] && mount.push)
        .firstOrNull;
  }

  bool get noteIsExtension =>
      (note?.startsWith('ext/') ?? false) && _pushMountFor(note!) == null;
  String? get extensionName {
    if (!(note?.startsWith('ext/') ?? false)) return null;
    final id = note!.split('/')[1];
    return mounts.where((mount) => mount.id == id).firstOrNull?.name ?? id;
  }

  String source = '';
  String status = 'Opening vault...';
  bool dirty = false;

  /// Mirrors [dirty] so the title bar's "•" indicator can rebuild on its
  /// own without the whole screen (incl. the rich editor) rebuilding on
  /// every keystroke via the general [ChangeNotifier] channel.
  final ValueNotifier<bool> dirtyNotifier = ValueNotifier<bool>(false);

  void _setDirty(bool value) {
    dirty = value;
    dirtyNotifier.value = value;
  }

  /// Fires once per sync-progress tick (see [syncNow]'s `onProgress`),
  /// separately from the general channel — a sync run can tick tens to
  /// hundreds of times and would otherwise force a full-screen rebuild
  /// on every file/stage transition.
  final ChangeNotifier syncProgressTick = ChangeNotifier();

  int editRevision = 0;
  int savedRevision = 0;
  int indexedRevision = 0;

  /// The exact text this controller last wrote to disk, and the note it
  /// belongs to. The post-sync divergence check uses it to tell "disk holds our
  /// own mid-sync autosave" (benign, even when the buffer has since moved on)
  /// apart from genuinely foreign disk content (a real conflict).
  ///
  /// Path-qualified because it is compared against one specific note's bytes.
  /// As a bare string it kept whatever note `save()` last wrote, so after the
  /// user switched notes it was answering a question about a different file —
  /// and a match then meant nothing at all.
  String? _lastSavedSource;
  String? _lastSavedPath;
  DateTime? lastEditAt;
  String helperSource = '';
  Map<String, Uint8List> typstPackageFiles = const {};
  bool typstPackagesReady = true;
  String bibliographySource = '';
  String zoteroBibSource = '';

  /// Each Typst project's `references.bib`, by vault path.
  Map<String, String> projectBibSources = const {};

  /// Reading recents/progress merged from every device's
  /// `_system/reading/<deviceId>.json` (newest openedAt wins per path).
  List<RecentNote> mergedReading = const [];

  /// Increments on every index assignment. The invalidation key for everything
  /// derived from the index — see [_retainIndex]. Distinct from
  /// [indexedRevision], which tracks *editor* revisions, not index content.
  int indexRevision = 0;

  /// Community assignment for the current index, or null until the first one
  /// finishes. Computed once per index in a background isolate rather than per
  /// build: it is O(promoted tags²) and the shell rebuilds on every notify.
  CommunityMap? communities;

  /// Link resolver for the current index, rebuilt once per index. O(n), so it
  /// stays on the main thread — it just must not run on every frame.
  LinkResolver? linkResolver;

  /// Calendar items for the current index, derived once per index.
  ///
  /// [VaultIndex.calendar] walks every note twice, allocates an item per daily,
  /// per date ref and per due task, then sorts — 20-40 ms on a 6,200-note
  /// vault. It used to run inside the shell's `build()`, guarded only by "a
  /// daily note is open", which is the state the app launches in, so it re-ran
  /// on every autosave, sync tick and tab tap. Same reasoning as
  /// [linkResolver]: cheap once per index, ruinous per frame.
  List<CalendarItem> calendar = const [];

  /// Which days carry a journal file and which are only referenced. Walks
  /// [calendar], so it is derived alongside it rather than per build.
  ({Set<String> daily, Set<String> refs}) calendarDayMarks = (
    daily: <String>{},
    refs: <String>{},
  );

  int _derivedRevision = -1;
  int? _derivingRevision;

  /// The isolate in [refreshDerived] can land after the controller is gone —
  /// closing a vault, or a hot restart. Notifying then throws.
  bool _disposed = false;

  // Every open/close starts a new ownership epoch. Async I/O may finish after
  // a vault switch; only the epoch that started it may publish its result.
  int _vaultGeneration = 0;
  bool _autoClusterStarted = false;
  // Read at vault open and after a recluster, never per edit: refreshDerived
  // runs on every change and must not do file I/O.
  Map<String, List<String>>? _clusterSnapshot;

  /// Cluster label -> member tags from `_system/clusters/snapshot.json`.
  Map<String, List<String>>? get clusterSnapshot => _clusterSnapshot;

  /// Cluster label -> user-chosen display name from `_system/clusters/names.json`.
  Map<String, String> get clusterNames => _clusterNames;
  Map<String, String> _clusterNames = const {};

  bool _owns(Vault opened, int generation) =>
      !_disposed && identical(vault, opened) && _vaultGeneration == generation;

  /// Indexing and sync are async and deliberately unawaited, so a vault close,
  /// a hot restart or a test teardown can land between an await and the notify
  /// that follows it. [_disposed] already existed for that hazard in
  /// [refreshDerived]; enforcing it here covers every path instead of forty call
  /// sites. Nothing is lost — a disposed controller has no listeners left.
  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  /// Refreshes [communities] for the current index.
  ///
  /// Cheap to call repeatedly: it returns immediately once the current
  /// revision has been derived. Fire-and-forget — callers do not await it, and
  /// the UI renders with the previous (or null) values until it lands.
  ///
  /// [linkResolver] is *not* built here — it is built wherever the index is
  /// published ([_retainIndex] and [openVault]), because its consumers run inside
  /// build and cannot wait for a fire-and-forget pass to land.
  Future<void> refreshDerived() async {
    final revision = indexRevision;
    final current = index;
    if (_disposed ||
        current == null ||
        _derivedRevision == revision ||
        _derivingRevision == revision) {
      return;
    }
    _derivingRevision = revision;
    final CommunityMap next;
    try {
      final snapshot = _clusterSnapshot;
      if (snapshot != null) {
        next = await compute(communitiesFromSnapshotIsolate, (
          current,
          snapshot,
        ));
      } else {
        final worker = _worker;
        next = worker == null
            ? await compute(computeCommunitiesIsolate, current)
            : (await worker.communities()) ??
                  await compute(computeCommunitiesIsolate, current);
      }
    } catch (_) {
      return; // Derived state is an optimization; the UI degrades to null.
    } finally {
      if (_derivingRevision == revision) _derivingRevision = null;
    }
    // A newer index landed while the isolate was working — its own
    // refreshDerived call owns the result now, so drop this one.
    if (_disposed || indexRevision != revision || index == null) return;
    communities = next;
    _derivedRevision = revision;
    notifyListeners();
  }

  /// This install's [VaultRegistry.deviceId], set once the registry loads.
  /// Names the index donor this device publishes and the one it must not read
  /// back as a peer's. Null before the registry is available — the rebuild
  /// then just stays local.
  String? deviceId;
  NextcloudConfig? cloud;
  PkmsSearchIndex searchIndex = PkmsSearchIndex.empty();
  bool searchReady = false;
  int searchRevision = 0;
  PkmsValidationReport? validation;
  SyncResult? lastSync;
  List<SyncConflict> syncConflicts = const [];
  DateTime? lastSyncAt;
  DateTime? lastPollAt;
  String? syncError;

  /// How long a conflict resolve waits for a running sync to release the
  /// vault lock before giving up (background syncs run back to back).
  Duration resolveLockWait = const Duration(minutes: 2);
  bool syncing = false;
  bool _acquiringSyncLock = false;
  String? syncStage;
  bool? storageHealthy;
  bool rebuilding = false;
  bool cancelRebuild = false;
  double? rebuildProgress;
  final Stopwatch _rebuildProgressClock = Stopwatch();

  void _reportRebuildProgress(int complete, int total) {
    // A launch scan over a current index only checks files; a banner on
    // every start is noise. Explicit rebuilds and re-derives still show it.
    if (!rebuilding && index?.version == kVaultIndexVersion) return;
    if (_rebuildProgressClock.isRunning &&
        _rebuildProgressClock.elapsedMilliseconds < 100 &&
        complete != total) {
      return;
    }
    _rebuildProgressClock
      ..reset()
      ..start();
    rebuildProgress = total == 0 ? 1 : complete / total;
    status = 'Rebuilding index: $complete / $total';
    syncProgressTick.notifyListeners();
  }

  /// Owns the vault's indexing work on its own isolate. Null while no vault is
  /// open, and null for the whole lifetime of a controller built with an
  /// explicit [inspector] — see [_useWorker].
  VaultWorkerClient? _worker;

  /// Tests supply a fake [inspector], which cannot cross an isolate boundary,
  /// and some also override the storage in [openVault]; both keep the original
  /// in-process path. Production supplies neither.
  bool get _useWorker => inspector == null;

  /// Mutual exclusion for the scan, whichever path runs it. [rebuilding] can't
  /// serve: it drives the progress UI, and a background [refreshIndex] must not
  /// light that up. Two concurrent scans would race on `index.json` (and the
  /// worker is single-flight by design).
  bool _indexing = false;
  bool _indexPending = false;
  bool _indexFailed = false;
  bool get awaitingIndex => vault != null && index == null && !_indexFailed;

  bool get indexing =>
      _indexPending ||
      rebuilding ||
      _indexing ||
      (vault != null && index == null && !_indexFailed);

  /// A scan asked for while one was already running. Coalesced rather than
  /// dropped — see [_scan].
  bool _rescanQueued = false;

  /// Completes when the running [_scan] (including its queued repeats) exits,
  /// so a coalesced caller can await real results instead of stale state.
  Future<void>? _activeScan;

  Timer? _autosave;
  Timer? _cloudAutosave;
  @visibleForTesting
  static Duration cloudAutosaveInterval = const Duration(minutes: 2);
  DateTime? _lastAutosaveSyncAt;
  DateTime? _firstTransientFailureAt;
  int _transientFailures = 0;
  Timer? _cloudPoll;
  NextcloudPushClient? _pushClient;
  Timer? _pushDebounce;
  final Map<String, Future<bool>> _noteMutations = {};
  final Map<String, int> _noteMutationVersions = {};
  bool _mutationRefreshQueued = false;
  Future<void>? _mutationRefreshFuture;
  DateTime? _lastForegroundNotice;
  String? _pollConfigKey;
  bool _pollBlocked = false;
  DateTime? _pollNextAt;
  int _pollFailures = 0;
  bool _pollInFlight = false;
  DateTime? _lastUnchangedProbeAt;
  int? _foregroundGeneration;

  String _cloudKey(NextcloudConfig value) =>
      '${value.serverUrl}\u0000${value.username}\u0000${value.password}\u0000${value.remoteFolder}';

  bool _isAuthFailure(Object error) {
    return error is WebDavStatusException &&
        (error.statusCode == HttpStatus.unauthorized ||
            error.statusCode == HttpStatus.forbidden);
  }

  void _setPollConfig(String key) {
    if (_pollConfigKey == key) return;
    _pollConfigKey = key;
    _lastUnchangedProbeAt = null;
    _pollBlocked = false;
    _pollNextAt = null;
    _pollFailures = 0;
  }

  void _resetPollRetry() {
    _pollBlocked = false;
    _pollNextAt = null;
    _pollFailures = 0;
  }

  Directory? get localDirectory =>
      entry != null && entry!.storageKind != 'android-tree'
      ? Directory(entry!.path)
      : null;

  bool get hasSyncConflicts => syncConflicts.isNotEmpty;

  /// Exposed for tests only, to verify [startCloudPolling]/[stopCloudPolling]
  /// actually toggle the background poll timer.
  @visibleForTesting
  bool get hasActiveCloudPoll => _cloudPoll?.isActive ?? false;

  bool get editingRecently {
    if (dirty) return true;
    // IMEs can retain a composing range after typing stops. Saved text is
    // safe to sync once the same ten-second edit debounce has elapsed.
    final edited = lastEditAt;
    return edited != null &&
        _now().difference(edited) < const Duration(seconds: 10);
  }

  Future<void> flushSearch() async {
    final opened = vault;
    final worker = _worker;
    if (worker != null) {
      await worker.flushSearch();
    } else if (opened != null) {
      await _activeScan;
      await opened.maintenance.flushSearch();
    }
  }

  void close(String message, {NextcloudConfig? nextCloud}) {
    // The search file is a cache; a vault that vanished mid-close just loses it.
    _workerShutdowns.add(flushSearch().catchError((_) {}));
    _vaultGeneration++;
    _autoClusterStarted = false;
    _clusterSnapshot = null;
    _clusterNames = const {};
    _mountFetcher = null;
    _feedFlight = null;
    _eventCreates.clear();
    if (_foregroundGeneration != null) {
      _foregroundGeneration = null;
      unawaited(_stopSyncForeground());
    }
    _cancelTimers();
    _shutdownWorker();
    _noteMutations.clear();
    _noteMutationVersions.clear();
    _mutationRefreshQueued = false;
    _mutationRefreshFuture = null;
    _rescanQueued = false;
    syncing = false;
    syncStage = null;
    rebuilding = false;
    _indexPending = false;
    rebuildProgress = null;
    feedEvents = [];
    calendarSettings = {};
    kindRegistry.value = const {};
    ontologyDomains.value = const [];
    mounts = const [];
    githubConflicts = [];
    _mountPaths = const {};
    vault = null;
    entry = null;
    note = null;
    index = null;
    // Tied to the index it was built from — a closed vault must not leave a
    // resolver behind that still answers for the old one.
    linkResolver = null;
    _publishCalendar(null);
    // Was left behind on vault switch, so a freshly opened vault could show the
    // previous one's clusters until its first derivation landed.
    communities = null;
    _derivedRevision = -1;
    validation = null;
    searchIndex = PkmsSearchIndex.empty();
    searchReady = false;
    searchRevision = 0;
    helperSource = '';
    typstPackageFiles = const {};
    typstPackagesReady = false;
    bibliographySource = '';
    zoteroBibSource = '';
    projectBibSources = const {};
    mergedReading = const [];
    cloud = nextCloud;
    lastSync = null;
    syncConflicts = const [];
    lastSyncAt = null;
    lastPollAt = null;
    _lastAutosaveSyncAt = null;
    _firstTransientFailureAt = null;
    _transientFailures = 0;
    syncError = null;
    storageHealthy = false;
    _setDirty(false);
    savedRevision = editRevision;
    indexedRevision = editRevision;
    lastEditAt = null;
    source = '';
    status = message;
    notifyListeners();
  }

  final Set<Future<void>> _vaultOpens = {};

  Future<void> openVault(
    VaultEntry next, {
    String? trigger,
    VaultStorage? storage,
  }) {
    if (_disposed) return Future.value();
    late final Future<void> flight;
    flight = _openVault(
      next,
      trigger: trigger,
      storage: storage,
    ).whenComplete(() => _vaultOpens.remove(flight));
    _vaultOpens.add(flight);
    return flight;
  }

  Future<void> _openVault(
    VaultEntry next, {
    String? trigger,
    VaultStorage? storage,
  }) async {
    startupMark('open-start', {'trigger': trigger});
    final generation = ++_vaultGeneration;
    typstPackagesReady = false;
    typstPackageFiles = const {};
    _mountFetcher = null;
    _feedFlight = null;
    _eventCreates.clear();
    mounts = const [];
    _mountPaths = const {};
    _mountWarning = null;
    _cancelTimers();
    _shutdownWorker();
    _noteMutations.clear();
    _noteMutationVersions.clear();
    _mutationRefreshQueued = false;
    _mutationRefreshFuture = null;
    if (_foregroundGeneration != null) {
      _foregroundGeneration = null;
      unawaited(_stopSyncForeground());
    }
    syncing = false;
    syncStage = null;
    rebuilding = false;
    rebuildProgress = null;
    _pollInFlight = false;
    _indexPending = true;
    _indexFailed = false;
    try {
      final opened = Vault.withStorage(
        CompositeVaultStorage(storage ?? next.storage, {}),
      );
      flushStartupTraceWhenReady(opened);
      await opened.ensureCreated(
        createIfMissing:
            next.storageKind != 'android-tree' &&
            !vaultNeedsAndroidTreeMigration(next),
      );
      if (_disposed || generation != _vaultGeneration) return;
      final todayInstant = _now();
      final today = await opened.todayNote(todayInstant);
      if (_disposed || generation != _vaultGeneration) return;
      final loadedFiles = <String, Uint8List>{};
      for (final asset
          in (await TylogAssets.load()).managedVaultFiles.entries) {
        if (_disposed || generation != _vaultGeneration) return;
        final bytes = await opened.storage.readBytes(asset.key);
        loadedFiles[asset.key] = bytes;
        loadedFiles['/${asset.key}'] = bytes;
      }
      if (_disposed || generation != _vaultGeneration) return;
      // Fast path: assign what a handful of reads can give us right away so
      // the UI is usable immediately, instead of waiting on a full index +
      // search-index rebuild (thousands of sequential reads on SAF vaults).
      feedEvents = [];
      calendarSettings = {};
      vault = opened;
      kindRegistry.value = const {};
      ontologyDomains.value = const [];
      await reloadKindRegistry();
      await reloadClusterSnapshot();
      if (!_owns(opened, generation)) return;
      entry = next;
      note = today;
      // The worker owns the production index cache. Decoding the complete
      // compressed index here duplicates its work and can stall the root
      // isolate before the editor is usable; in-process callers still retain
      // the warm-cache fast path.
      final cached = _useWorker ? null : await opened.loadIndex();
      final loaded =
          cached?.notesByPath.keys.any((p) => p.startsWith('ext/')) == true
          ? null
          : cached;
      if (_disposed || generation != _vaultGeneration) return;
      index = loaded;
      if (loaded != null) _startAutoCluster(loaded);
      // Not via _retainIndex — a new vault must not inherit the previous one's
      // index object. But the resolver still has to exist from the moment the
      // index does: this is the fast path, so the editor starts rendering
      // mention chips well before the first scan finishes, and until now
      // linkResolver stayed null for all of that window.
      linkResolver = entityIndex == null
          ? null
          : LinkResolver(entityIndex!.notes);
      _publishCalendar(loaded);
      validation = null;
      searchIndex = PkmsSearchIndex.empty();
      searchReady = false;
      searchRevision = 0;
      helperSource = await opened.storage.readText(Vault.helperPath);
      if (_disposed || generation != _vaultGeneration) return;
      typstPackageFiles = loadedFiles;
      bibliographySource = await opened.storage.exists(Vault.bibliographyPath)
          ? await opened.storage.readText(Vault.bibliographyPath)
          : '';
      if (_disposed || generation != _vaultGeneration) return;
      zoteroBibSource = await opened.storage.exists(Vault.zoteroBibPath)
          ? await opened.storage.readText(Vault.zoteroBibPath)
          : '';
      if (_disposed || generation != _vaultGeneration) return;
      projectBibSources = await loadProjectBibliographies(opened.storage);
      if (_disposed || generation != _vaultGeneration) return;
      lastSync = null;
      syncConflicts = await loadSyncConflicts(opened);
      if (_disposed || generation != _vaultGeneration) return;
      cloud = next.cloud;
      lastSyncAt = null;
      lastPollAt = null;
      _lastAutosaveSyncAt = null;
      _firstTransientFailureAt = null;
      _transientFailures = 0;
      syncError = null;
      storageHealthy = null;
      savedRevision = editRevision;
      indexedRevision = editRevision;
      lastEditAt = null;
      _setDirty(false);
      final initialRead = await readNoteSnapshot(today);
      startupMark('today-readable');
      if (initialRead.editRevision == editRevision) source = initialRead.source;
      if (_disposed || generation != _vaultGeneration) return;
      status = _mountWarning ?? 'Vault opened — indexing…';
      notifyListeners();
      startupMark('fast-path-done');
      unawaited(_loadVendoredPackages(opened, generation, loadedFiles));
      moduleUpdates.clear();
      if (!Platform.environment.containsKey('FLUTTER_TEST')) {
        unawaited(checkModuleUpdates(automatic: true));
      }
      if (inspector == null) {
        unawaited(refreshCalendarFeeds(force: true));
        _feedTimer = Timer.periodic(
          const Duration(hours: 1),
          (_) => unawaited(refreshCalendarFeeds()),
        );
      }
      unawaited(_sweepSafBackups(opened));
      unawaited(reloadReadingState(opened: opened, generation: generation));
      if (_useWorker && storage == null) {
        final worker = await VaultWorkerClient.spawn(
          entry: next,
          deviceId: deviceId,
        );
        if (!_owns(opened, generation)) {
          await worker.dispose();
          return;
        }
        _worker = worker;
      }
      // No usable cache on disk: this open faces a full Typst pass over the
      // whole vault unless another device's index donor is already here.
      final coldIndex = _useWorker
          ? !await opened.storage.exists(Vault.indexPath)
          : index == null || index!.version != kVaultIndexVersion;
      Future<void>? firstSync;
      if (next.cloud?.isReady ?? false) {
        if (trigger != null) {
          firstSync = syncNow(trigger: trigger);
          unawaited(firstSync);
        }
      }
      // Gates itself: an account, or a Nextcloud Desktop folder (revisions).
      startCloudPolling();
      // Heavy index + search-index build runs in the background, using the
      // on-disk cache/fingerprints (force: false) so it's much faster than a
      // full rebuild.
      //
      // A cold index waits for that first sync, because the sync is what
      // carries the peers' donors. Started in parallel it would read an empty
      // donor directory and spend ~17 minutes re-querying Typst for notes
      // another device already inspected. The UI is already usable from the
      // fast path above, so the wait costs nothing visible. whenComplete, not
      // then: a failed sync must still leave the vault indexed.
      // A storage override can't be rebuilt from `next` inside the isolate, so
      // that (test-only) path stays in-process.
      // One startup scan, after the mounts load so it covers them: started
      // beside reloadMounts, the mount rescan queued a second full pass on
      // every launch (A24, 2026-11-29: 4.8 s + 6.4 s).
      unawaited(() async {
        await reloadMounts(rescan: false);
        if (!_owns(opened, generation)) return;
        // The mounts this open found; one added while the scan runs refreshes
        // through its own add path.
        final githubMounts = [
          for (final mount in mounts)
            if (mount.source.kind == 'github') mount,
        ];
        if (coldIndex && firstSync != null) {
          try {
            await firstSync;
          } catch (_) {
            // The startup scan also proceeds after a failed sync.
          }
          if (!_owns(opened, generation)) return;
          await _activeScan;
          if (!_owns(opened, generation)) return;
          if (_mountPaths.isNotEmpty ||
              index == null ||
              index!.version != kVaultIndexVersion) {
            await _scan(opened, generation: generation, showProgress: true);
          }
        } else {
          await _scan(opened, generation: generation, showProgress: true);
        }
        if (!_owns(opened, generation)) return;
        for (final mount in githubMounts) {
          unawaited(refreshMount(mount, automatic: true));
        }
      }());
    } catch (error) {
      if (!_disposed && generation == _vaultGeneration) {
        close('Open failed: $error', nextCloud: next.cloud);
      }
    }
  }

  Future<void> _loadVendoredPackages(
    Vault opened,
    int generation,
    Map<String, Uint8List> managedFiles,
  ) async {
    final loadedFiles = <String, Uint8List>{};
    // Load user-vendored Typst packages (e.g. @preview/<name>:<ver> dropped
    // into _system/packages/<name>/<ver>/...) so notes can import them.
    // Managed tylog files are loaded afterward and take precedence on any
    // key collision. Walk one directory level at a time for SAF vaults.
    var hasPackages = false;
    try {
      hasPackages = await opened.storage.exists('_system/packages');
    } catch (_) {
      // Treat an unreadable package directory like unreadable package files.
    }
    if (hasPackages) {
      if (_disposed || generation != _vaultGeneration) return;
      final directories = <String>['_system/packages'];
      while (directories.isNotEmpty) {
        final dir = directories.removeLast();
        List<VaultStorageEntry> entries;
        try {
          entries = await opened.storage.list(path: dir);
          if (_disposed || generation != _vaultGeneration) return;
        } catch (_) {
          continue;
        }
        for (final entry in entries) {
          if (entry.isDirectory) {
            directories.add(entry.path);
            continue;
          }
          try {
            final bytes = await opened.storage.readBytes(entry.path);
            if (_disposed || generation != _vaultGeneration) return;
            loadedFiles[entry.path] = bytes;
            loadedFiles['/${entry.path}'] = bytes;
          } catch (_) {
            // Skip unreadable vendored package files; don't abort open.
          }
        }
      }
    }
    if (!_owns(opened, generation)) return;
    loadedFiles.addAll(managedFiles);
    typstPackageFiles = loadedFiles;
    typstPackagesReady = true;
    notifyListeners();
  }

  void edit(String value) {
    if (noteIsExtension) return;
    source = value;
    editRevision++;
    lastEditAt = _now();
    final becameDirty = !dirty;
    _setDirty(true);
    if (becameDirty) status = 'Autosave pending...';
    _feedTimer?.cancel();
    _autosave?.cancel();
    _autosave = Timer(const Duration(milliseconds: 400), save);
  }

  Future<bool> save({bool syncAfter = true}) async {
    _autosave?.cancel();
    final opened = vault;
    final path = note;
    if (opened == null) {
      status = 'Waiting for vault…';
      notifyListeners();
      return false;
    }
    if (path == null) return false;
    if (path.startsWith('ext/') && (_pushMountFor(path) == null || !dirty)) {
      return true;
    }
    final revision = editRevision;
    final template = emptyDailyTemplate(path);
    final value =
        template != null &&
            source.trim().isNotEmpty &&
            !source.contains(noteHeaderMarker)
        ? '$template$source'
        : source;
    final generation = _vaultGeneration;
    if (!dirty &&
        isPristineStarterNote(path, value) &&
        !await opened.storage.exists(path)) {
      return _owns(opened, generation);
    }
    try {
      await _persistNote(opened, path, value);
      if (!_owns(opened, generation)) return false;
      _lastSavedSource = value;
      _lastSavedPath = path;
      if (revision == editRevision && path == note) {
        source = value;
        savedRevision = revision;
        _setDirty(false);
        status = 'Saved $path';
        if (syncAfter) queueCloudSync();
        notifyListeners();
      }
      return revision == editRevision && path == note;
    } catch (error) {
      if (!_owns(opened, generation)) return false;
      // The revision guard belongs on the *success* branch, where a newer edit
      // means this save's result is simply out of date. A failure is not out
      // of date: those bytes never reached disk, and if the user typed one
      // more character while the write was in flight the failure used to be
      // discarded — no status, no notify, autosave timer already cancelled, so
      // the edit was gone with the UI still claiming a save was pending.
      status = path == note
          ? 'Save failed: $error'
          : 'Save failed for $path: $error';
      // Still dirty, so idle maintenance and the next edit both retry.
      _setDirty(true);
      notifyListeners();
      return false;
    }
  }

  Future<String> materializeEvent(String path) {
    final event = feedEvents.where((e) => e.path == path).firstOrNull;
    if (event == null) return Future.value(path);
    return _eventCreates.putIfAbsent(
      path,
      () =>
          createPage(event.title, kind: 'event', event: event).whenComplete(() {
            _eventCreates.remove(path);
          }),
    );
  }

  /// Asks the enrich worker to draft [note] from public sources; the draft
  /// comes back through Incoming ("Fill info").
  Future<void> requestFill(NoteRef note) async {
    final opened = vault;
    if (opened == null) return;
    final id = note.id.replaceAll(RegExp(r'[^\w.-]'), '_');
    await opened.storage.createDirectory('_system/enrich/fill/requests');
    await opened.storage.writeText(
      '_system/enrich/fill/requests/$id.json',
      '${jsonEncode({'note': note.path, 'requested_at': DateTime.now().toUtc().toIso8601String()})}\n',
    );
  }

  Future<void> configureCalendars(Map<String, dynamic> config) async {
    await _feedFlight;
    final opened = vault;
    if (opened == null) return;
    // The list syncs with the vault; downloaded bodies stay on this device.
    await _writeSettings(opened, (settings) async {
      final previous = settings['calendars'] as Map?;
      await _writeSharedCalendars(opened, config['feeds'] as List? ?? const []);
      settings['calendars'] = {
        if (previous?['cache'] != null) 'cache': previous!['cache'],
      };
    });
    await refreshCalendarFeeds(force: true);
  }

  Future<void> _writeSettings(
    Vault opened,
    FutureOr<void> Function(Map<String, dynamic>) transform,
  ) {
    final generation = _vaultGeneration;
    final operation = _settingsWriteTail.then((_) async {
      if (!_owns(opened, generation)) return;
      final settings =
          jsonDecode(await opened.storage.readText(Vault.settingsPath))
              as Map<String, dynamic>;
      if (!_owns(opened, generation)) return;
      await transform(settings);
      if (!_owns(opened, generation)) return;
      await opened.storage.writeText(Vault.settingsPath, jsonEncode(settings));
    });
    _settingsWriteTail = operation.then<void>((_) {}, onError: (_, _) {});
    return operation;
  }

  Future<void> reloadKindRegistry() async {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) return;
    try {
      final domains = (await loadOntology(opened.storage)).domains;
      final registry = await readKindsWithOntology(
        opened.storage,
        domains: domains,
      );
      if (_owns(opened, generation)) {
        ontologyDomains.value = domains;
        kindRegistry.value = registry;
      }
    } catch (error) {
      if (!_owns(opened, generation)) return;
      status = 'Could not read kind registry: $error';
      notifyListeners();
    }
  }

  String? _mountWarning;

  /// Extensions that could not be loaded, kept until the next mount reload;
  /// unlike [status], a later index pass cannot overwrite it.
  String? get mountWarning => _mountWarning;
  int _mountLoadGeneration = 0;

  Future<void> addMount(Mount mount) async {
    if (mounts.any((item) => item.id == mount.id)) {
      throw ArgumentError('Extension ID already exists: ${mount.id}');
    }
    await _writeMounts([...mounts, mount]);
  }

  Future<void> removeMount(String id) async {
    await _writeMounts(mounts.where((mount) => mount.id != id).toList());
  }

  Future<void> setMountPush(Mount mount, bool push) => _writeMounts([
    for (final item in mounts)
      if (item.id == mount.id)
        Mount(
          id: item.id,
          name: item.name,
          source: item.source,
          push: push,
          extra: item.extra,
        )
      else
        item,
  ]);

  Future<void> _writeMounts(List<Mount> updated) async {
    final opened = vault;
    if (opened == null) throw StateError('No vault is open');
    final path = await settingsPathFor(opened.storage, mountsSettingsPath);
    await opened.storage.createDirectory('_system/settings');
    await opened.storage.writeText(path, encodeMounts(updated));
    await reloadMounts();
  }

  Future<void> reloadMounts({bool rescan = true}) async {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) return;
    final storage = opened.storage as CompositeVaultStorage;
    final loadGeneration = ++_mountLoadGeneration;
    try {
      final path = await settingsPathFor(storage, mountsSettingsPath);
      final loaded = await storage.existsNow(path)
          ? parseMounts(await storage.readText(path))
          : <Mount>[];
      final paths = <String, String>{};
      final unavailable = <String>[];
      for (final mount in loaded) {
        try {
          final String? root;
          if (mount.source.kind == 'folder') {
            root = mount.source.path;
          } else if (mount.source.kind == 'github') {
            root = '${(await mountCache).path}/${mountCacheName(mount)}';
          } else {
            root = null;
          }
          if (root == null ||
              !await Directory(
                root,
              ).exists().timeout(const Duration(seconds: 2))) {
            unavailable.add(mount.name);
          } else {
            await Directory(
              root,
            ).list().isEmpty.timeout(const Duration(seconds: 2));
            if (mount.source.extra['botVault'] == true) {
              await checkBotManifest(root);
            }
            paths[mount.id] = root;
          }
        } catch (error) {
          unavailable.add(
            mount.source.extra['botVault'] == true
                ? '${mount.name} ($error)'
                : mount.name,
          );
        }
      }
      if (!_owns(opened, generation) ||
          loadGeneration != _mountLoadGeneration) {
        return;
      }
      mounts = loaded;
      _mountPaths = paths;
      storage.replaceMounts(
        {
          for (final e in paths.entries)
            e.key: LocalVaultStorage(Directory(e.value)),
        },
        writableMounts: {
          for (final mount in loaded)
            if (mount.push) mount.id,
        },
      );
      _mountWarning = unavailable.isEmpty
          ? null
          : 'Unavailable extensions: ${unavailable.join(', ')}';
      if (rescan) await _scan(opened, generation: generation);
      if (_owns(opened, generation)) {
        await loadGitHubConflicts();
        if (_mountWarning != null) status = _mountWarning!;
      }
    } catch (error) {
      if (!_owns(opened, generation) ||
          loadGeneration != _mountLoadGeneration) {
        return;
      }
      _mountWarning = 'Could not read extensions: $error';
      status = _mountWarning!;
    }
    if (_owns(opened, generation)) notifyListeners();
  }

  Future<void> configureKind(
    String kind, {
    required String icon,
    required String label,
  }) async {
    if (!kindIconPalette.containsKey(icon)) {
      throw ArgumentError.value(icon, 'icon');
    }
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) return;
    final path = await settingsPathFor(opened.storage, kindsSyncPath);
    await writeKindRegistryEntry(
      opened.storage,
      kind,
      icon: icon,
      label: label,
    );
    if (path == kindsSyncPath) {
      opened.restoreWriteMarkers(path, stale: false, pendingSync: true);
      if (_owns(opened, generation)) queueCloudSync();
    }
    await reloadKindRegistry();
  }

  static const calendarsSyncPath = '_system/settings/calendars.json';

  Future<void> _writeSharedCalendars(Vault opened, List<Object?> feeds) async =>
      opened.storage.writeText(
        await settingsPathFor(opened.storage, calendarsSyncPath),
        const JsonEncoder.withIndent('  ').convert({'feeds': feeds}),
      );

  Future<List<Map<String, dynamic>>?> _readSharedCalendars(Vault opened) async {
    try {
      final path = await settingsPathFor(opened.storage, calendarsSyncPath);
      if (!await opened.storage.existsNow(path)) return null;
      final json = jsonDecode(
        utf8.decode(await opened.storage.readBytesNow(path)),
      );
      if (json is! Map || json['feeds'] is! List) return null;
      return _calendarFeeds({'feeds': json['feeds']});
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshCalendarFeeds({bool force = false}) {
    final generation = _vaultGeneration;
    return _feedFlight ??= _refreshCalendarFeeds(force).whenComplete(() {
      if (generation == _vaultGeneration) _feedFlight = null;
    });
  }

  Future<void> _refreshCalendarFeeds(bool force) async {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) return;
    try {
      final settings =
          jsonDecode(await opened.storage.readText(Vault.settingsPath))
              as Map<String, dynamic>;
      var config = Map<String, dynamic>.from(
        settings['calendars'] as Map? ?? {},
      );
      // The synced list wins. Without one this device uses its own (or the
      // old two-feed settings) and publishes only when the user saves: an
      // automatic publish could race the first sync and overwrite another
      // device's list.
      final feeds =
          await _readSharedCalendars(opened) ?? _calendarFeeds(config);
      config = {...config, 'feeds': feeds};
      if (!_owns(opened, generation)) return;
      calendarSettings = config;
      final previous = <String, dynamic>{
        for (final feed in feeds)
          if ((config['cache'] as Map?)?[feed['id']] != null)
            feed['id'] as String: (config['cache'] as Map)[feed['id']],
      };
      // Event ids stay stable: the migrated IADE feeds ('classes', 'lab')
      // keep their original ids; every other ICS feed prefixes its own id,
      // so two calendars can never collide (event notes are keyed by id).
      List<FeedEvent> parse(Map<String, dynamic> feed, String body) =>
          feed['kind'] == 'iade-timetable'
          ? parseTimetable(
              body,
              group: feed['group'] as String? ?? '',
              programme: feed['programme'] as String? ?? '',
              degree: feed['degree'] as String? ?? '',
            )
          : parseIcsCalendar(
              body,
              idPrefix: feed['id'] == 'lab' ? '' : '${feed['id']}:',
            );

      final cached = <FeedEvent>[];
      for (final feed in feeds) {
        final entry = previous[feed['id']] as Map?;
        if (entry?['body'] is String) {
          try {
            cached.addAll(parse(feed, entry!['body'] as String));
          } catch (_) {}
        }
      }
      feedEvents = cached;
      _publishCalendar(index);
      notifyListeners();
      final events = <FeedEvent>[];
      for (final feed in feeds) {
        final key = feed['id'] as String;
        final old = previous[key] as Map?;
        final url = (feed['url'] as String? ?? '').trim();
        if (!isValidFeedUrl(url) || url.isEmpty) continue;
        final fetched = DateTime.tryParse(old?['fetched'] as String? ?? '');
        final hours = (feed['hours'] as num?)?.toInt() ?? 6;
        if (force ||
            old?['url'] != url ||
            fetched == null ||
            _now().difference(fetched) >= Duration(hours: hours)) {
          try {
            final body = await fetchFeed(url);
            final next = parse(feed, body);
            if (!_owns(opened, generation)) return;
            previous[key] = {
              'url': url,
              'body': body,
              'fetched': _now().toIso8601String(),
            };
            final byId = {for (final e in next) e.id: e};
            if (old != null && old['url'] == url) {
              for (final before in parse(feed, old['body'] as String)) {
                final after = byId[before.id];
                final status = after == null
                    ? 'cancelled'
                    : jsonEncode(before.properties) !=
                              jsonEncode(after.properties) ||
                          before.title != after.title
                    ? 'changed'
                    : null;
                if (status != null &&
                    await opened.storage.exists(before.path)) {
                  if (!_owns(opened, generation)) return;
                  await mutateNote(
                    before.path,
                    (source) =>
                        replaceNoteProperty(source, 'source_status', status),
                  );
                }
              }
            }
          } catch (error) {
            previous[key] = {
              ...?previous[key] as Map?,
              'url': url,
              'error': error.toString(),
            };
          }
        }
        final entry = previous[key] as Map?;
        if (entry?['body'] is String) {
          try {
            events.addAll(parse(feed, entry!['body'] as String));
          } catch (_) {}
        }
      }
      if (!_owns(opened, generation)) return;
      config['cache'] = previous;
      await _writeSettings(opened, (settings) {
        settings['calendars'] = {
          ...?settings['calendars'] as Map?,
          'cache': previous,
        };
      });
      if (!_owns(opened, generation)) return;
      feedEvents = events;
      calendarSettings = config;
      _publishCalendar(index);
      notifyListeners();
    } catch (_) {
      /* A broken cache must not prevent opening the vault. */
    }
  }

  List<Map<String, dynamic>> _calendarFeeds(Map<String, dynamic> config) {
    final raw = config['feeds'];
    if (raw is List) {
      return [
        for (final value in raw)
          if (value is Map) Map<String, dynamic>.from(value),
      ];
    }
    final cache = config['cache'] is Map
        ? Map<String, dynamic>.from(config['cache'] as Map)
        : <String, dynamic>{};
    Map<String, dynamic>? legacy(String id, String kind, String name) {
      // A saved URL wins even when blank (the feed was turned off); only a
      // vault that never saved one falls back to the URL in the feed cache.
      final url = config.containsKey('${id}Url')
          ? config['${id}Url']?.toString().trim() ?? ''
          : (cache[id] as Map?)?['url']?.toString().trim() ?? '';
      if (url.isEmpty) return null;
      return {
        'id': id,
        'kind': kind,
        'name': name,
        'url': url,
        'hours': (config['${id}Hours'] as num?)?.toInt() ?? 6,
        if (id == 'classes') ...{
          'group': config['group']?.toString() ?? '',
          'programme': config['programme']?.toString() ?? '',
          'degree': config['degree']?.toString() ?? '',
        },
      };
    }

    final migrated = [
      legacy('classes', 'iade-timetable', 'IADE classes'),
      legacy('lab', 'ics', 'IADE lab schedule'),
    ].whereType<Map<String, dynamic>>().toList();
    return migrated;
  }

  /// Creates a page and records its initial source in the durable database.
  /// Existing pages are returned untouched unless [exclusive] selects a free path.
  Future<String> createPage(
    String title, {
    String kind = 'note',
    String? id,
    String? template,
    FeedEvent? event,
    bool exclusive = false,
    Set<String>? knownIds,
    DateTime? now,
  }) async {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) throw StateError('No vault is open');
    final safe = safeNoteFileName(title.trim());
    if (title.trim().isEmpty) throw ArgumentError('Page title is empty');
    final directory = switch (kind) {
      'article' => 'articles',
      'screenshot' => 'screenshots', // same as Vault.page
      _ => 'notes',
    };
    var path = event?.path ?? '$directory/$safe.typ';
    final variant = _indexedCaseVariant(path);
    if (variant != null && !exclusive && event == null) {
      if (id != null) recentNotePaths[id] = variant;
      return variant;
    }
    var existed = variant != null || await opened.storage.exists(path);
    if (exclusive && existed) {
      final stem = path.endsWith('.typ')
          ? path.substring(0, path.length - 4)
          : path;
      var number = 2;
      do {
        path = '$stem (${number++}).typ';
        existed =
            _indexedCaseVariant(path) != null ||
            await opened.storage.exists(path);
      } while (existed);
    }
    if (!_owns(opened, generation)) throw StateError('Vault changed');
    final created = await opened.page(
      title,
      kind: kind,
      id: id,
      template: template,
      eventPath: exclusive ? path : event?.path,
      metadata: event == null
          ? null
          : NoteMetadataDraft(
              id: event.id,
              title: event.title,
              kind: 'event',
              date: event.date,
              properties: event.properties,
            ),
      knownIds:
          knownIds ?? index?.notes.map((note) => note.id).toSet() ?? <String>{},
      now: now,
    );
    if (!_owns(opened, generation)) throw StateError('Vault changed');
    if (id != null) recentNotePaths[id] = created;
    if (!existed) await _persistCreatedNote(opened, generation, created);
    return created;
  }

  /// The indexed path equal to [path] ignoring case. SAF and Nextcloud are
  /// case-sensitive, so `lighting.typ` beside `Lighting.typ` syncs fine there
  /// and clashes on a case-insensitive Mac.
  String? _indexedCaseVariant(String path) {
    final lower = path.toLowerCase();
    for (final note in index?.notes ?? const <NoteRef>[]) {
      if (note.path.toLowerCase() == lower) return note.path;
    }
    return null;
  }

  /// Opens an existing match or creates a page, for callers that just open it.
  Future<({String path, bool existed})> openOrCreatePage(
    String title, {
    String kind = 'note',
    String? id,
    String? template,
    Set<String>? knownIds,
  }) async {
    final existing = findExistingPage(index?.notes ?? const [], title);
    if (existing != null) return (path: existing.path, existed: true);
    final safe = safeNoteFileName(title.trim());
    final directory = switch (kind) {
      'article' => 'articles',
      'screenshot' => 'screenshots',
      _ => 'notes',
    };
    final path = '$directory/$safe.typ';
    final variant = _indexedCaseVariant(path);
    if (variant != null) return (path: variant, existed: true);
    final existed = await vault?.storage.exists(path) ?? false;
    final created = await createPage(
      title,
      kind: kind,
      id: id,
      template: template,
      knownIds: knownIds,
    );
    return (path: created, existed: existed);
  }

  /// Ids of notes created this session mapped to their path. The link
  /// resolver lags a just-created note until the background rescan lands, so a
  /// chip tapped in that window would otherwise offer to create it again.
  final recentNotePaths = <String, String>{};

  /// Opens today's journal without writing until the first edit.
  Future<String> ensureTodayNote([DateTime? day]) async {
    final opened = vault;
    if (opened == null) throw StateError('No vault is open');
    return opened.todayNote(day ?? _now());
  }

  /// Persists a file materialized by an import whose path was previously
  /// absent. A failed database write leaves it pending for re-indexing.
  Future<void> persistCreatedNote(String path) async {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) throw StateError('No vault is open');
    if (!await opened.storage.exists(path)) {
      throw StateError('Created note is missing: $path');
    }
    if (!_owns(opened, generation)) throw StateError('Vault changed');
    await _persistCreatedNote(opened, generation, path);
  }

  Future<void> _persistCreatedNote(
    Vault opened,
    int generation,
    String path,
  ) async {
    opened.restoreWriteMarkers(path, stale: true, pendingSync: true);
    try {
      final previous = _noteWrites[path];
      final wait = previous == null
          ? Future<void>.value()
          : previous.then<void>((_) {}, onError: (_, _) {});
      final operation = wait.then((_) async {
        final activeEntry = entry;
        final scoped = databaseForVault != null && activeEntry != null;
        final db = scoped
            ? await databaseForVault!(activeEntry)
            : await database;
        if (!_owns(opened, generation)) throw StateError('Vault changed');
        if (db == null) return;
        final source = utf8.decode(await opened.storage.readBytes(path));
        if (!_owns(opened, generation)) throw StateError('Vault changed');
        await persistNoteSource(
          database: db,
          path: path,
          source: source,
          updatedAtMs: _now().millisecondsSinceEpoch,
        );
      });
      _noteWrites[path] = operation;
      try {
        await operation;
      } finally {
        if (identical(_noteWrites[path], operation)) _noteWrites.remove(path);
      }
    } catch (error) {
      if (_owns(opened, generation)) {
        status = 'Save failed for $path: $error';
        notifyListeners();
      }
      rethrow;
    }
    if (!_owns(opened, generation)) throw StateError('Vault changed');
  }

  /// Applies one metadata/body transform without racing the editor or another
  /// writer for the same path. Open notes use the latest buffer; closed notes
  /// read and rewrite disk in order.
  Future<bool> mutateNote(
    String path,
    String Function(String current) transform,
  ) {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) return Future<bool>.value(false);
    _noteMutationVersions[path] = (_noteMutationVersions[path] ?? 0) + 1;
    return _queueNoteMutation(
      path,
      () => _mutateNote(opened, generation, path, transform),
    );
  }

  Future<void> _renameTail = Future<void>.value();

  Future<RenameNoteResult> renameNote(String path, String newTitle) {
    final operation = _renameTail.then((_) => _renameNote(path, newTitle));
    _renameTail = operation.then<void>((_) {});
    return operation;
  }

  Future<DuplicateMergePreview> previewDuplicateMerge(
    String survivor,
    String loser,
  ) => _previewDuplicateMerge(survivor, loser);

  Future<void> mergeDuplicate(DuplicateMergePreview preview) =>
      _mergeDuplicate(preview);

  Future<bool> deleteNote(String path) {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) return Future<bool>.value(false);
    _noteMutationVersions[path] = (_noteMutationVersions[path] ?? 0) + 1;
    return _queueNoteMutation(path, () async {
      if (!_owns(opened, generation) || note == path) return false;
      var id = index?.notesByPath[path]?.id;
      if (id == null) {
        try {
          id = scanNote(path, await opened.readText(path)).id;
        } catch (_) {}
      }
      await _persistNote(opened, path, null);
      if (!_owns(opened, generation)) return false;
      opened.markLocallyWritten(path);
      if (id != null && id.isNotEmpty) {
        await _appendDecisions(opened, [
          Decision(
            at: DateTime.now().toIso8601String(),
            device: deviceId ?? 'unknown',
            item: id,
            source: redirectDecisionSource,
            action: 'accepted',
            target: '',
            context: 'delete',
          ),
        ]);
      }
      _queueMutationRefresh();
      return true;
    });
  }

  /// Appends to [opened]'s ledger, not whatever vault is open by then.
  Future<void> _appendDecisions(Vault opened, List<Decision> rows) async {
    if (rows.isEmpty) return;
    try {
      await appendDecisions(opened.storage, rows.first.device, rows);
    } catch (_) {
      // Decision logging is best effort and must not fail the user operation.
    }
  }

  /// Tier-2 cards the user can act on, and the fixes applied by the healer in the last 30 days (newest first).
  /// [refused] is the reason when the index is degraded (cards empty then).
  Future<({List<HealCard> cards, List<HealRecord> recent, String? refused})>
  loadHealCards({DateTime? now}) => _loadHealCards(now);
  Future<HealOutcome> acceptHealCard(HealCard card, {DateTime? now}) =>
      _acceptHealCard(card, now);
  Future<void> declineHealCard(HealCard card, {DateTime? now}) =>
      _declineHealCard(card, 'rejected', now);
  Future<void> laterHealCard(HealCard card, {DateTime? now}) =>
      _declineHealCard(card, 'ignored', now);
  Future<HealOutcome> undoHealFix(HealRecord record, {DateTime? now}) =>
      _undoHealFix(record, now);

  /// On the healer host (desktop, `_system/heal/healer.json` names `host`), applies the tier-1 records now,
  /// at most once per 15 minutes; returns how many were applied. Any other host returns 0.
  Future<int> healTier1IfDue({DateTime? now, String? host}) =>
      _healTier1IfDue(now, host);

  DateTime? _lastHealRunAt;

  Future<bool> _queueNoteMutation(String path, Future<bool> Function() mutate) {
    final previous = _noteMutations[path];
    final wait = previous == null
        ? Future<void>.value()
        : previous.then<void>((_) {}, onError: (_, _) {});
    late final Future<bool> operation;
    operation = wait.then((_) => mutate());
    _noteMutations[path] = operation;
    unawaited(
      operation.then<void>(
        (_) {
          if (identical(_noteMutations[path], operation)) {
            _noteMutations.remove(path);
          }
        },
        onError: (Object error, StackTrace stack) {
          if (identical(_noteMutations[path], operation)) {
            _noteMutations.remove(path);
          }
        },
      ),
    );
    return operation;
  }

  /// Reads a note without returning bytes made stale by an overlapping
  /// metadata mutation.
  Future<String> readNote(String path) async =>
      (await readNoteSnapshot(path)).source;

  Future<({String source, int mutationVersion, int editRevision})>
  readNoteSnapshot(String path) async {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) throw StateError('No vault is open');
    final requestedRevision = editRevision;
    while (true) {
      final version = _noteMutationVersions[path] ?? 0;
      final pending = _noteMutations[path];
      if (pending != null) {
        try {
          await pending;
        } catch (_) {
          // The caller still needs the last bytes that reached storage.
        }
        if (!_owns(opened, generation)) throw StateError('Vault changed');
        continue;
      }
      // Locked read on purpose: an unlocked one can land in a sync write's
      // rename window and load an empty template over a real note.
      final value = await opened.readText(path);
      if (!_owns(opened, generation)) throw StateError('Vault changed');
      if (emptyDailyTemplate(path) != null &&
          !value.contains(noteHeaderMarker)) {
        await _queueNoteMutation(path, () async {
          if (!_owns(opened, generation)) throw StateError('Vault changed');
          final current = await opened.readText(path);
          if (!current.contains(noteHeaderMarker)) {
            await _persistNote(
              opened,
              path,
              '${emptyDailyTemplate(path)}$current',
            );
          }
          return true;
        });
        continue;
      }
      if (version == (_noteMutationVersions[path] ?? 0) &&
          _noteMutations[path] == null) {
        return (
          source: value,
          mutationVersion: version,
          editRevision: requestedRevision,
        );
      }
    }
  }

  bool adoptNoteRead(
    String path,
    ({String source, int mutationVersion, int editRevision}) snapshot,
  ) {
    // Even an autosaved edit must survive a read requested before that edit.
    if (snapshot.editRevision != editRevision ||
        snapshot.mutationVersion != (_noteMutationVersions[path] ?? 0) ||
        _noteMutations[path] != null) {
      return false;
    }
    replaceNote(path, snapshot.source);
    return true;
  }

  Future<bool> _mutateNote(
    Vault opened,
    int generation,
    String path,
    String Function(String current) transform,
  ) async {
    if (!_owns(opened, generation)) return false;
    if (note == path) {
      edit(transform(source));
      final saved = await save(syncAfter: false);
      if (!_owns(opened, generation)) return false;
      if (saved) _queueMutationRefresh();
      return saved;
    }
    final present = await opened.exists(path);
    if (!_owns(opened, generation)) return false;
    if (!present) {
      _queueMutationRefresh();
      throw NoteDeletedException();
    }
    final current = await opened.readText(path);
    if (!_owns(opened, generation)) return false;
    final next = transform(current);
    // A writer that changes nothing (a refused row, a no-op) must not touch
    // the file: a rewrite gives it a new time and starts a sync.
    if (next == current) return true;
    await _persistNote(opened, path, next);
    if (!_owns(opened, generation)) return false;
    opened.markLocallyWritten(path);
    _queueMutationRefresh();
    return true;
  }

  final _noteWrites = <String, Future<void>>{};

  Future<void> _persistNote(Vault opened, String path, String? value) {
    if (path.startsWith('ext/') &&
        (_pushMountFor(path) == null || value == null)) {
      throw UnsupportedError('Read-only extension storage');
    }
    final previous = _noteWrites[path];
    final wait = previous == null
        ? Future<void>.value()
        : previous.then<void>((_) {}, onError: (_, _) {});
    late final Future<void> operation;
    operation = wait.then((_) {
      final mount = _pushMountFor(path);
      return mount == null
          ? _writeNote(opened, path, value)
          : _withMountLock(mount.id, () => _writeNote(opened, path, value));
    });
    _noteWrites[path] = operation;
    unawaited(
      operation
          .whenComplete(() {
            if (identical(_noteWrites[path], operation)) {
              _noteWrites.remove(path);
            }
          })
          .onError((_, _) {}),
    );
    return operation;
  }

  Future<void> _writeNote(Vault opened, String path, String? value) async {
    if (!identical(vault, opened)) throw StateError('Vault changed');
    if (value != null && path.endsWith('.typ')) {
      value = selfHealAutoEntities(value);
    }
    final mount = _pushMountFor(path);
    if (mount != null && value != null) {
      final relative = path.split('/').skip(2).join('/');
      final metaFile = File(
        '${(await mountCache).path}/${mountCacheName(mount)}/.tylog-mount.json',
      );
      final meta = await metaFile.exists()
          ? jsonDecode(await metaFile.readAsString()) as Map<String, dynamic>
          : <String, dynamic>{};
      final blobs = meta['blobs'];
      final baseSha = blobs is Map ? blobs[relative] as String? : null;
      await opened.storage.writeText(path, value);
      await (await githubOutbox).enqueue(
        mountId: mount.id,
        path: relative,
        baseSha: baseSha,
        message: 'TyLog: edit $relative',
        device: deviceId ?? 'unknown',
      );
      _githubPushTimer?.cancel();
      _githubPushTimer = Timer(
        const Duration(seconds: 30),
        pushPendingInBackground,
      );
      notifyListeners();
      opened.markLocallyWritten(path);
      return;
    }
    final activeEntry = entry;
    final scoped = databaseForVault != null && activeEntry != null;
    final db = scoped ? await databaseForVault!(activeEntry) : await database;
    if (!identical(vault, opened) || (scoped && entry?.id != activeEntry.id)) {
      throw StateError('Vault changed');
    }
    if (db == null) {
      if (value == null) {
        await opened.storage.delete(path);
      } else {
        await opened.saveNote(path, value);
      }
      return;
    }
    final existed = await opened.storage.exists(path);
    final previous = existed ? await opened.storage.readBytes(path) : null;
    final persistedSource = previous == null && value == null
        ? await persistedNoteSourceForPath(db, path)
        : null;
    try {
      if (value == null) {
        await opened.deleteNote(path);
      } else {
        await opened.saveNote(path, value);
      }
      if (!identical(vault, opened)) throw StateError('Vault changed');
      final nowMs = _now().millisecondsSinceEpoch;
      if (await opened.storage.exists(path)) {
        await persistNoteSource(
          database: db,
          path: path,
          source: await opened.storage.readText(path),
          updatedAtMs: nowMs,
        );
      } else if (previous != null || persistedSource != null) {
        await persistNoteSource(
          database: db,
          deleted: true,
          path: path,
          source: previous == null ? persistedSource! : utf8.decode(previous),
          updatedAtMs: nowMs,
        );
      }
    } catch (_) {
      // The file is authoritative; a failed projection must never undo a save.
      opened.markLocallyWritten(path);
      rethrow;
    }
  }

  Future<void> _queueMutationRefresh() {
    final existing = _mutationRefreshFuture;
    if (_mutationRefreshQueued && existing != null) return existing;
    final generation = _vaultGeneration;
    _mutationRefreshQueued = true;
    final refresh = refreshIndex(always: true);
    _mutationRefreshFuture = refresh;
    unawaited(
      refresh.then<void>(
        (_) {
          if (_vaultGeneration == generation &&
              identical(_mutationRefreshFuture, refresh)) {
            _mutationRefreshQueued = false;
            _mutationRefreshFuture = null;
          }
        },
        onError: (Object error, StackTrace stack) {
          if (_vaultGeneration == generation &&
              identical(_mutationRefreshFuture, refresh)) {
            _mutationRefreshQueued = false;
            _mutationRefreshFuture = null;
          }
        },
      ),
    );
    return refresh;
  }

  Future<void> waitForMutationRefresh() async {
    final refresh = _mutationRefreshFuture;
    if (refresh != null) await refresh;
  }

  /// [always] runs the scan even when the editor-revision guard says nothing
  /// was saved — for vault mutations the editor never sees (imports, deletes,
  /// bulk repairs). It does *not* disable the mtime+size scan cache: an
  /// unchanged note must never be re-compiled just because some other note
  /// changed. `Vault.saveNote` tracks its own writes, so nothing is missed.
  Future<void> refreshIndex({
    bool updateStatus = true,
    bool always = false,
  }) async {
    final opened = vault;
    if (opened == null || (!always && indexedRevision >= savedRevision)) return;
    final generation = _vaultGeneration;
    await _scan(opened, generation: generation, updateStatus: updateStatus);
    if (updateStatus && _owns(opened, generation) && _mountWarning != null) {
      status = _mountWarning!;
      notifyListeners();
    }
    if (updateStatus && !Platform.environment.containsKey('FLUTTER_TEST')) {
      unawaited(healTier1IfDue().then<void>((_) {}, onError: (_, _) {}));
    }
  }

  /// [force] discards the scan cache and re-compiles every note — the manual
  /// escape hatch for a suspected-bad index, not the routine path.
  Future<void> rebuildIndex({bool force = false}) async {
    final opened = vault;
    if (opened == null) return;
    final generation = _vaultGeneration;
    if (rebuilding || _indexing) {
      cancelRebuild = true;
      _worker?.cancel();
      return;
    }
    rebuilding = true;
    _rebuildProgressClock.stop();
    cancelRebuild = false;
    rebuildProgress = 0;
    status = 'Rebuilding index...';
    notifyListeners();
    try {
      await _scan(
        opened,
        generation: generation,
        force: force,
        showProgress: true,
      );
      if (_owns(opened, generation) && _mountWarning != null) {
        status = _mountWarning!;
      }
    } finally {
      if (_owns(opened, generation)) {
        rebuilding = false;
        rebuildProgress = null;
        notifyListeners();
      }
    }
  }

  /// The one scan driver, for both the routine refresh and the explicit rebuild.
  ///
  /// [showProgress] drives the progress bar and the running status line;
  /// [updateStatus] is the refresh path's quieter switch for callers that own
  /// the status line themselves.
  /// [onProgress] replaces the built-in progress reporting for callers that own
  /// the status line themselves — [syncNow] drives [rebuildProgress] and
  /// [syncProgressTick] instead of `status` + `notifyListeners`.
  Future<void> _scan(
    Vault opened, {
    int? generation,
    bool force = false,
    bool showProgress = false,
    bool updateStatus = true,
    void Function(int complete, int total)? onProgress,
  }) async {
    startupMark('scan-start');
    generation ??= _vaultGeneration;
    if (!_owns(opened, generation)) {
      startupMark('scan-done');
      return;
    }
    if (_indexing) {
      // Never drop the trigger. A sync that just downloaded files must get a
      // scan even if one was already running when it landed, or those bytes stay
      // unindexed until some unrelated edit happens to schedule another — a
      // download bumps no revision, so the `indexedRevision >= savedRevision`
      // guard in refreshIndex would not re-run on its own.
      //
      // Await the running scan rather than returning: the do-while below runs
      // the queued repeat before _activeScan completes, so when this returns
      // the caller's writes have actually been re-indexed. The Problems-screen
      // fix buttons depend on that — they read the fresh problem list right
      // after refreshIndex(always: true).
      _rescanQueued = true;
      try {
        await _activeScan;
      } finally {
        startupMark('scan-done');
      }
      return;
    }
    _indexing = true;
    _indexPending = false;
    _indexFailed = false;
    cancelRebuild = false;
    var scanStages = const <String, int>{};
    final done = Completer<void>();
    _activeScan = done.future;
    notifyListeners();
    try {
      // Repeats are never forced: a queued scan is there to pick up new bytes,
      // not to re-compile the whole vault a second time.
      var repeat = false;
      do {
        if (repeat) cancelRebuild = false;
        _rescanQueued = false;
        if (mounts.any((mount) => mount.source.extra['botVault'] == true)) {
          await reloadMounts(rescan: false);
          if (!_owns(opened, generation) || cancelRebuild) break;
        }
        await _scanOnce(
          opened,
          generation: generation,
          force: force && !repeat,
          showProgress: showProgress,
          updateStatus: updateStatus,
          onProgress: onProgress,
          onStages: (stages) => scanStages = stages,
        );
        repeat = true;
      } while (_rescanQueued && _owns(opened, generation));
    } finally {
      if (_vaultGeneration == generation) {
        _indexing = false;
        cancelRebuild = false;
        // Startup scans report progress without going through rebuildIndex,
        // whose finally used to be the only place the bar was cleared.
        if (showProgress) rebuildProgress = null;
        _activeScan = null;
        if (!_disposed) notifyListeners();
      }
      done.complete();
      startupMark('scan-done', {'stageMillis': scanStages});
    }
  }

  /// Index passes run since this controller opened a vault (tests).
  @visibleForTesting
  int scanPasses = 0;

  Future<void> _scanOnce(
    Vault opened, {
    required int generation,
    required bool force,
    required bool showProgress,
    required bool updateStatus,
    required void Function(int complete, int total)? onProgress,
    required void Function(Map<String, int>) onStages,
  }) async {
    scanPasses++;
    final revision = savedRevision;
    final worker = _worker;
    if (worker == null) {
      await _scanInProcess(
        opened,
        generation: generation,
        revision: revision,
        force: force,
        showProgress: showProgress,
        updateStatus: updateStatus,
        onProgress: onProgress,
      );
      return;
    }
    // The worker holds its own Vault, which never saw this one's saveNote
    // calls, so the pending set travels with the command and is cleared only
    // once the scan reports back covering it.
    final stale = opened.staleNotes;
    IndexBuiltEvent? indexedEvent;
    VaultIndex? indexedIndex;
    await for (final event in worker.run(
      RebuildIndexCommand(
        mountPaths: _mountPaths,
        force: force,
        stale: stale,
        hashStale: opened.pendingSyncWrites,
      ),
    )) {
      // Vault closed (or swapped) under us — the events belong to nothing now.
      if (!_owns(opened, generation)) return;
      switch (event) {
        case IndexProgressEvent(:final complete, :final total):
          if (onProgress != null) {
            onProgress(complete, total);
          } else if (showProgress) {
            _reportRebuildProgress(complete, total);
          }
        case IndexBuiltEvent(:final index, :final fromCache):
          indexedIndex = index;
          startupMark('index-published', {
            'notes': index.notes.length,
            'durationMs': event.durationMs,
            'source': fromCache ? 'cache' : 'scan',
            'parsedNotes': event.parsedNotes,
            'stageMillis': event.stageMillis,
          });
          flushStartupTraceWhenReady(opened);
          // Publish notes and tasks now, before the much slower validation +
          // search-index build — on SAF vaults that build reads many files and
          // must never gate the notes the UI needs (Journal, Library, Today).
          // _retainIndex builds linkResolver too; communities arrive below.
          this.index = _retainIndex(index);
          if (fromCache) {
            notifyListeners();
            break;
          }
          indexedEvent = event;
          indexedRevision = revision;
          opened.clearStaleNotes(stale);

          if (showProgress) {
            final reuse = event.donorReuse;
            final shared = reuse == null || reuse.isEmpty
                ? ''
                : ' · reused ${reuse.notes} from ${reuse.devices} device'
                      '${reuse.devices == 1 ? '' : 's'}';
            status =
                'Indexed · ${index.notes.length} notes$shared · building search…';
          }
          notifyListeners();
          unawaited(_reconcileTasks(index.tasks));
        case CommunitiesBuiltEvent():
          break;
        case PkmsBuiltEvent(:final report):
          // No search index to copy — it stays in the worker and is reached
          // through [searchNotes].
          validation = _retainValidation(report);
          if (showProgress) {
            status = 'Index rebuilt';
          } else if (updateStatus) {
            status = 'Indexed · ${report.summary()}';
          }
          notifyListeners();
        case SearchReadyEvent(:final revision):
          startupMark('search-ready');
          searchReady = true;
          searchRevision = revision;
          notifyListeners();
        case WorkFailedEvent(:final message, :final cancelled):
          // A refresh that builds nothing must leave a trace: without this
          // line a refused or failed scan looks like a finished one (W56.T13).
          startupMark('scan-failed', {
            'message': message,
            'cancelled': cancelled,
          });
          if (cancelled) {
            status = 'Index rebuild cancelled';
            notifyListeners();
          } else if (showProgress || updateStatus) {
            _indexFailed = true;
            status = 'Index refresh failed: $message';
            notifyListeners();
          }
        case WorkDoneEvent():
          onStages(event.stageMillis);
          final indexed = indexedEvent;
          if (indexed != null) {
            // Every pass records parsing cost, including a zero-reuse fallback.
            final reuseNow = indexed.donorReuse;
            final index = indexed.index;
            unawaited(
              appendVaultTrace(opened, [
                {
                  'timestamp': DateTime.now().toUtc().toIso8601String(),
                  'event': 'indexed',
                  'trigger': showProgress ? 'manual' : 'auto',
                  'notes': index.notes.length,
                  'parsedNotes': indexed.parsedNotes,
                  'durationMs': indexed.durationMs,
                  'stageMillis': event.stageMillis,
                  'tasks': index.tasks.length,
                  'reusedNotes': reuseNow?.notes ?? 0,
                  'reusedDevices': reuseNow?.devices ?? 0,
                  'skippedDonors': reuseNow?.skipped ?? 0,
                  if (indexed.donorPublishError != null)
                    'errorMessage': indexed.donorPublishError,
                },
              ]).catchError((_) {}),
            );
          }
          break;
      }
    }
    if (indexedIndex case final built?) {
      await _projectIndexToDatabase(opened, built, generation);
    }
  }

  /// Pre-worker path, kept for controllers built with an explicit [inspector]
  /// (tests) and for the storage-override open.
  Future<void> _scanInProcess(
    Vault opened, {
    required int generation,
    required int revision,
    required bool force,
    required bool showProgress,
    required bool updateStatus,
    void Function(int complete, int total)? onProgress,
  }) async {
    try {
      final built = await opened.rebuildIndex(
        inspector: inspector,
        force: force,
        deviceId: deviceId,
        isCancelled: () => _disposed || (showProgress && cancelRebuild),
        // Throttled here rather than in the callback so both paths tick at the
        // same rate — the worker path throttles worker-side, before the port.
        onProgress: (onProgress == null && !showProgress)
            ? null
            : (complete, total) {
                if (complete % 100 != 0 && complete != total) return;
                if (!_owns(opened, generation)) return;
                if (onProgress != null) {
                  onProgress(complete, total);
                  return;
                }
                _reportRebuildProgress(complete, total);
              },
      );
      await _projectIndexToDatabase(opened, built, generation);
      if (showProgress) {
        if (!_owns(opened, generation)) return;
        index = _retainIndex(built);
        indexedRevision = revision;
        status = 'Indexed · ${built.notes.length} notes · building search…';
        notifyListeners();
        unawaited(_reconcileTasks(built.tasks));
        final pkms = await _readPkms(
          opened,
          built,
          rebuildSearch: force,
          isCancelled: () => !_owns(opened, generation),
        );
        if (!_owns(opened, generation)) return;
        unawaited(_traceInProcessIndex(opened, built));
        validation = _retainValidation(pkms.report);
        searchIndex.replaceWith(pkms.search);
        searchReady = true;
        searchRevision++;
        status = 'Index rebuilt';
        notifyListeners();
        return;
      }
      final pkms = await _readPkms(
        opened,
        built,
        rebuildSearch: force,
        isCancelled: () => !_owns(opened, generation),
      );
      if (!_owns(opened, generation)) return;
      unawaited(_traceInProcessIndex(opened, built));
      index = _retainIndex(built);
      validation = _retainValidation(pkms.report);
      searchIndex.replaceWith(pkms.search);
      searchReady = true;
      searchRevision++;
      indexedRevision = revision;
      if (updateStatus) status = 'Indexed · ${pkms.report.summary()}';
      notifyListeners();
      unawaited(_reconcileTasks(built.tasks));
    } on IndexBuildCancelled {
      if (_owns(opened, generation)) {
        status = 'Index rebuild cancelled';
        notifyListeners();
      }
    } catch (error) {
      if (_owns(opened, generation) && (showProgress || updateStatus)) {
        _indexFailed = true;
        status = 'Index refresh failed: $error';
        notifyListeners();
      }
    }
  }

  /// Projects indexed notes that have no node yet into the node table, so DB
  /// search covers notes that were never saved or ingested on this device
  /// (desktop-client copies, imports). Rows only (no revisions): nothing is
  /// published. Existing nodes win.
  Future<void> _projectIndexToDatabase(
    Vault opened,
    VaultIndex built,
    int generation,
  ) async {
    final activeEntry = entry;
    final db = activeEntry != null && databaseForVault != null
        ? await databaseForVault!(activeEntry)
        : await database;
    if (db == null || !_owns(opened, generation)) return;
    // Stored content hash per node: a node whose file changed since its row
    // was written is projected again (projectNodes rewrites projection-only
    // rows), so text added later stays searchable.
    final have = {
      for (final row
          in await db
              .customSelect(
                "SELECT id, json_extract(attributes_json, '\$.contentHash') AS hash "
                'FROM nodes',
              )
              .get())
        row.read<String>('id'): row.read<String?>('hash'),
    };
    // An imported file keeps its mapped node id (as persistNoteSource does),
    // so a header id never duplicates the imported node.
    final mapped = {
      for (final item in await (db.select(
        db.importItems,
      )..where((t) => t.targetNodeId.isNotNull())).get())
        ?item.targetPath: item.targetNodeId!,
    };
    // Earlier projections (before the mapping) wrote some imported notes
    // under their header id too; drop those rows.
    await db.dropProjectedNodes([
      for (final note in built.notes)
        if (mapped[note.path] case final id?
            when id != note.id && have.containsKey(note.id))
          note.id,
    ]);
    final notes = [
      for (final note in built.notes)
        if ((mapped[note.path] ?? note.id) case final id
            when id.isNotEmpty &&
                (!have.containsKey(id) ||
                    (have[id] != null &&
                        note.contentHash != null &&
                        have[id] != note.contentHash)))
          (id, note),
    ];
    // ponytail: 200-note chunks bound memory; an interrupted run is finished
    // by the next index build, which only reads notes still missing.
    for (var i = 0; i < notes.length; i += 200) {
      final chunk = <NodeData>[];
      for (final (id, note) in notes.skip(i).take(200)) {
        if (!_owns(opened, generation)) return;
        final String source;
        try {
          source = await opened.storage.readText(note.path);
        } catch (_) {
          continue;
        }
        final now = note.modifiedMillis ?? _now().millisecondsSinceEpoch;
        chunk.add(
          NodeData(
            id: id,
            type: note.kind,
            title: note.title,
            content: source,
            attributesJson: jsonEncode(note.toJson()),
            eventStartMs: null,
            eventEndMs: null,
            createdAtMs: now,
            updatedAtMs: now,
          ),
        );
      }
      await db.projectNodes(chunk);
    }
    if (_owns(opened, generation)) await db.markNodeProjectionComplete(0);
  }

  void queueCloudSync() {
    if (_disposed || _copyingVault) return;
    _cloudAutosave?.cancel();
    final edited = lastEditAt;
    final elapsed = edited == null ? Duration.zero : _now().difference(edited);
    var remaining = const Duration(seconds: 3) - elapsed;
    final previous = _lastAutosaveSyncAt;
    if (previous != null && !(vault?.hasPendingSyncWrites ?? false)) {
      final throttled = cloudAutosaveInterval - _now().difference(previous);
      if (throttled > remaining) remaining = throttled;
    }
    _cloudAutosave = Timer(
      remaining.isNegative ? Duration.zero : remaining,
      _runIdleMaintenance,
    );
  }

  void startCloudPolling() {
    if (_disposed || _copyingVault) return;
    stopCloudPolling();
    // Nextcloud Desktop moves the files; the app still publishes and ingests
    // entity revisions, and that vault usually has no in-app account at all.
    final local = localDirectory;
    if (local != null && isNextcloudManagedVault(local)) {
      final opened = vault;
      if (opened != null) {
        unawaited(_syncDesktopRevisions(opened, _vaultGeneration));
      }
      _cloudPoll = Timer.periodic(const Duration(seconds: 60), (_) {
        final current = vault;
        if (current == null || syncing || _copyingVault) return;
        unawaited(_syncDesktopRevisions(current, _vaultGeneration));
      });
      return;
    }
    if (!(cloud?.isReady ?? false)) return;
    _pushClient = NextcloudPushClient(
      cloud!,
      onFilesChanged: () {
        _pushDebounce?.cancel();
        _pushDebounce = Timer(
          const Duration(seconds: 1),
          () => unawaited(pollTick(remoteChanged: true)),
        );
      },
    )..start();
    _cloudPoll = Timer.periodic(
      const Duration(seconds: 20),
      (_) => unawaited(pollTick()),
    );
  }

  /// Stops the background cloud poll, e.g. while the app is backgrounded.
  void stopCloudPolling() {
    _cloudPoll?.cancel();
    _pushDebounce?.cancel();
    _pushClient?.close();
    _pushClient = null;
  }

  Future<void> pollOnResume() async {
    final now = _now();
    if ([lastSyncAt, lastPollAt].any(
      (at) => at != null && now.difference(at) < const Duration(seconds: 60),
    )) {
      return;
    }
    await pollTick();
  }

  /// One 20s poll tick's worth of work. Exposed (not just called from the
  /// [Timer] in [startCloudPolling]) so tests can drive it directly instead
  /// of waiting on a real 20-second timer.
  Future<void> pollTick({bool remoteChanged = false}) async {
    if (_disposed) return;
    final generation = _vaultGeneration;
    if (_copyingVault || syncing || editingRecently || _pollInFlight) return;
    _pollInFlight = true;
    try {
      if (hasSyncConflicts) {
        // A conflict record self-healed on disk (loadSyncConflicts deletes
        // matching snapshots) doesn't refresh this in-memory list on its own,
        // so re-read before deciding anything. Cheap: only lists the conflicts
        // directory, no full sync.
        await refreshSyncConflicts();
        // Deliberately no early return. A pending conflict used to suspend
        // polling vault-wide, which left the A24 695 articles behind for four
        // hours over five junk conflicts that had nothing to do with them. The
        // sync loop already skips each conflicted path individually
        // (path_sync.dart, reason 'unresolved-conflict'), so the rest of the
        // vault is safe to sync while those wait for review.
        if (syncing || editingRecently) return;
      }
      final opened = vault;
      final config = cloud;
      // syncNow throws WorkspaceSyncNotConfigured without a ready config, so a
      // poll must not reach it. Previously unreachable only because the conflict
      // gate above returned first.
      if (opened == null || config == null || !config.isReady) return;
      final configKey = _cloudKey(config);
      _setPollConfig(configKey);
      if (_pollBlocked) return;
      if (_pollNextAt != null && _now().isBefore(_pollNextAt!)) return;
      if (remoteChanged) {
        await appendVaultTrace(opened, [
          {
            'timestamp': _now().toUtc().toIso8601String(),
            'event': 'push',
            'trigger': 'poll',
          },
        ]).catchError((_) {});
      }
      // A push still goes through the root probe: it is one cheap request and
      // filters out the echo of this device's own uploads.
      final unchanged = await NextcloudSync(config).pollIsUnchanged(
        opened,
        dirty: dirty || opened.hasPendingSyncWrites,
        onProbe: (changed) async {
          if (!_owns(opened, generation)) return;
          final now = _now();
          final previous = _lastUnchangedProbeAt;
          if (!changed &&
              previous != null &&
              now.difference(previous) < const Duration(minutes: 1)) {
            return;
          }
          if (!changed) _lastUnchangedProbeAt = now;
          await appendVaultTrace(opened, [
            {
              'timestamp': now.toUtc().toIso8601String(),
              'event': 'probe',
              'trigger': 'poll',
              'changed': changed,
            },
          ]).catchError((_) {});
        },
      );
      // State may have changed while the network probe was in flight.
      if (syncing || editingRecently) return;
      if (unchanged) {
        if (_owns(opened, generation)) lastPollAt = _now();
        return;
      }
      await syncNow(trigger: 'poll', remoteChanged: true);
    } finally {
      if (_vaultGeneration == generation) _pollInFlight = false;
    }
  }

  /// Re-reads conflict records from disk and refreshes [syncConflicts].
  /// Used to clear a phantom in-memory conflict that self-heal already
  /// resolved on disk (see [startCloudPolling]), and to keep the sync
  /// dashboard in sync with disk state when it opens.
  Future<void> refreshSyncConflicts() async {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) return;
    final conflicts = await loadSyncConflicts(opened);
    if (!_owns(opened, generation)) return;
    syncConflicts = conflicts;
    notifyListeners();
  }

  /// Rebuilds [mergedReading] from every `_system/reading/*.json` device
  /// file in the vault: union of all recents, newest openedAt wins per path.
  /// Corrupt or unreadable files are skipped — reading state is best-effort.
  Future<void> reloadReadingState({Vault? opened, int? generation}) async {
    opened ??= vault;
    generation ??= _vaultGeneration;
    if (opened == null) return;
    final byPath = <String, RecentNote>{};
    List<VaultStorageEntry> files;
    try {
      files = await opened.storage.list(path: '_system/reading');
    } catch (_) {
      files = const [];
    }
    for (final file in files) {
      if (file.isDirectory || !file.path.endsWith('.json')) continue;
      try {
        final json =
            jsonDecode(await opened.storage.readText(file.path))
                as Map<String, Object?>;
        for (final item in json['recent'] as List? ?? const []) {
          final recent = RecentNote.fromJson(
            (item as Map).cast<String, Object?>(),
          );
          final existing = byPath[recent.path];
          if (existing == null || recent.openedAt.isAfter(existing.openedAt)) {
            byPath[recent.path] = recent;
          }
        }
      } catch (_) {
        // Skip this device file; the rest still merge.
      }
    }
    if (!_owns(opened, generation)) return;
    mergedReading = byPath.values.toList()
      ..sort((a, b) => b.openedAt.compareTo(a.openedAt));
    notifyListeners();
  }

  final Set<Future<bool>> _syncFlights = {};

  int _revisionFileGeneration = -1;
  static const _seenRevisionsKey = 'seen-revision-files';
  final Map<String, (int, int)> _seenRevisionFiles = {};

  Future<bool> syncNow({
    String trigger = 'manual',
    NextcloudConfig? configOverride,
    InitialSyncMode? initialMode,
    bool remoteChanged = false,
  }) {
    startupMark('sync-start', {'trigger': trigger});
    if (_disposed) {
      startupMark('sync-done', {'trigger': trigger, 'ok': false});
      final opened = vault;
      if (opened != null) flushStartupTraceWhenReady(opened);
      return Future.value(false);
    }
    final opened = vault;
    var ok = false;
    late final Future<bool> flight;
    flight =
        _syncNow(
              trigger: trigger,
              configOverride: configOverride,
              initialMode: initialMode,
              remoteChanged: remoteChanged,
            )
            .then((result) {
              ok = result;
              return result;
            })
            .whenComplete(() {
              _syncFlights.remove(flight);
              startupMark('sync-done', {'trigger': trigger, 'ok': ok});
              if (opened != null) flushStartupTraceWhenReady(opened);
            });
    _syncFlights.add(flight);
    return flight;
  }

  Future<
    ({TyLogDatabase? database, RevisionPublisher? publisher, List<String> ids})?
  >
  _materializeRevisions(Vault opened, int generation) async {
    final activeEntry = entry;
    final revisionDatabase = activeEntry != null && databaseForVault != null
        ? await databaseForVault!(activeEntry)
        : null;
    if (!_owns(opened, generation)) return null;
    final revisionPublisher = revisionDatabase == null
        ? null
        : RevisionPublisher(revisionDatabase);
    final materializedRevisionIds = revisionPublisher == null
        ? const <String>[]
        : await revisionPublisher.materialize(write: opened.storage.writeBytes);
    if (!_owns(opened, generation)) return null;
    return (
      database: revisionDatabase,
      publisher: revisionPublisher,
      ids: materializedRevisionIds,
    );
  }

  Future<Set<String>?> _ingestRevisions(
    Vault opened,
    int generation,
    TyLogDatabase? revisionDatabase,
  ) async {
    final revisionConflicts = <String>{};
    if (revisionDatabase != null) {
      if (_revisionFileGeneration != generation) {
        _seenRevisionFiles.clear();
        _revisionFileGeneration = generation;
        // Persisted in the same database the envelopes go into, so a fresh
        // database re-ingests everything; saves ~4 s per launch.
        try {
          final saved = await revisionDatabase.readMetadata(_seenRevisionsKey);
          if (saved != null) {
            (jsonDecode(saved) as Map).forEach((path, value) {
              final stamp = value as List;
              _seenRevisionFiles[path as String] = (
                stamp[0] as int,
                stamp[1] as int,
              );
            });
          }
        } catch (_) {}
      }
      final seenBefore = Map.of(_seenRevisionFiles);
      final files = await opened.storage.list(path: '_system/revisions');
      if (!_owns(opened, generation)) return null;
      final paths = files.map((file) => file.path).toSet();
      _seenRevisionFiles.removeWhere((path, _) => !paths.contains(path));
      for (final file in files) {
        if (file.isDirectory || !file.path.endsWith('.json')) continue;
        try {
          final metadata = file.size == null || file.modified == null
              ? await opened.storage.stat(file.path)
              : file;
          if (!_owns(opened, generation)) return null;
          final size = file.size ?? metadata?.size;
          final modified = file.modified ?? metadata?.modified;
          final stamp = size != null && modified != null
              ? (size, modified.millisecondsSinceEpoch)
              : null;
          if (stamp != null && _seenRevisionFiles[file.path] == stamp) {
            continue;
          }
          final envelopes = RevisionPublisher.decodeEnvelopes(
            await opened.storage.readBytes(file.path),
          ).toList();
          if (!_owns(opened, generation)) return null;
          for (final envelope in envelopes) {
            await revisionDatabase.transaction(() async {
              final node = envelope.node;
              if (node != null) {
                if (await revisionDatabase.receiveRevision(
                      node: node,
                      revision: envelope.revision,
                    ) ==
                    RevisionReceiveResult.conflict) {
                  revisionConflicts.add(envelope.revision.entityId);
                }
              }
              final annotation = envelope.annotation;
              if (annotation != null) {
                if (await revisionDatabase.receiveAnnotationRevision(
                      annotation: annotation,
                      revision: envelope.revision,
                    ) ==
                    RevisionReceiveResult.conflict) {
                  revisionConflicts.add(envelope.revision.entityId);
                }
              }
            });
            if (!_owns(opened, generation)) return null;
          }
          if (stamp != null) _seenRevisionFiles[file.path] = stamp;
        } catch (_) {
          // A malformed or partial envelope is retried on the next sync.
        }
      }
      if (!mapEquals(seenBefore, _seenRevisionFiles)) {
        await revisionDatabase.writeMetadata(
          _seenRevisionsKey,
          jsonEncode({
            for (final e in _seenRevisionFiles.entries)
              e.key: [e.value.$1, e.value.$2],
          }),
        );
      }
    }
    return revisionConflicts;
  }

  Future<bool> _syncDesktopRevisions(Vault opened, int generation) async {
    syncing = true;
    syncError = null;
    notifyListeners();
    try {
      final prepared = await _materializeRevisions(opened, generation);
      if (prepared == null) return false;
      final revisionConflicts = await _ingestRevisions(
        opened,
        generation,
        prepared.database,
      );
      if (revisionConflicts == null || !_owns(opened, generation)) return false;
      await prepared.publisher?.acknowledge(prepared.ids);
      if (!_owns(opened, generation)) return false;
      status = revisionConflicts.isNotEmpty
          ? 'Needs attention'
          : 'Sync handled by Nextcloud Desktop';
      return true;
    } catch (error) {
      if (!_owns(opened, generation)) return false;
      syncError = friendlySyncError(error);
      status = syncError!;
      return false;
    } finally {
      if (_owns(opened, generation)) {
        syncing = false;
        notifyListeners();
      }
    }
  }

  Future<bool> _syncNow({
    String trigger = 'manual',
    NextcloudConfig? configOverride,
    InitialSyncMode? initialMode,
    bool remoteChanged = false,
  }) async {
    if (_copyingVault) return false;
    final opened = vault;
    final config = configOverride ?? cloud;
    if (opened == null) return false;
    final desktopManaged =
        localDirectory != null && isNextcloudManagedVault(localDirectory!);
    if (!desktopManaged && (config == null || !config.isReady)) {
      throw const WorkspaceSyncNotConfigured();
    }
    final generation = _vaultGeneration;
    // Local edits must reach storage before any sync ownership gate.
    if (dirty) {
      final saved = await save(syncAfter: false);
      if (!_owns(opened, generation)) return false;
      if (!saved || dirty) {
        status = 'Sync postponed — unsaved changes';
        return false;
      }
    }
    if (_copyingVault || syncing || _acquiringSyncLock) return false;
    final pushOnly =
        const {'autosave', 'note-close'}.contains(trigger) &&
        _lastAutosaveSyncAt != null &&
        _now().difference(_lastAutosaveSyncAt!) < cloudAutosaveInterval;
    if (pushOnly && !opened.hasPendingSyncWrites) {
      queueCloudSync();
      return false;
    }
    final local = localDirectory;
    if (local != null && isNextcloudManagedVault(local)) {
      return _syncDesktopRevisions(opened, generation);
    }
    if (config == null) throw const WorkspaceSyncNotConfigured();
    // A background maintenance pass held this for ~2 min on a P30; yield to UI.
    var acquired = false;
    _acquiringSyncLock = true;
    try {
      final lockWait = Stopwatch()..start();
      acquired = await VaultLock.acquire(opened.storage, 'ui');
      var handoverRequested = false;
      while (!acquired && lockWait.elapsed < const Duration(seconds: 30)) {
        final owner = await VaultLock.currentOwner(opened.storage);
        if (owner != null && owner != 'service') break;
        if (owner == 'service' && !handoverRequested) {
          await VaultLock.requestHandover(opened.storage);
          handoverRequested = true;
        }
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!_owns(opened, generation) || syncing) return false;
        acquired = await VaultLock.acquire(opened.storage, 'ui');
      }
    } finally {
      _acquiringSyncLock = false;
    }
    if (!acquired) return false;
    if (!_owns(opened, generation)) {
      await VaultLock.release(opened.storage, 'ui');
      return false;
    }
    final configKey = _cloudKey(config);
    _setPollConfig(configKey);
    if (trigger != 'manual' && trigger != 'retry' && _pollBlocked) {
      await VaultLock.release(opened.storage, 'ui');
      return false;
    }
    if (trigger != 'manual' &&
        trigger != 'retry' &&
        _pollNextAt != null &&
        _now().isBefore(_pollNextAt!)) {
      await VaultLock.release(opened.storage, 'ui');
      return false;
    }
    if (trigger == 'manual' || trigger == 'retry') {
      _resetPollRetry();
    }
    // 'resume' included: a resume sync starts the instant the app foregrounds,
    // and users routinely background it again mid-run — without the service
    // Android freezes the run at its first network stage ("stuck on
    // prepare-remote-folder") until the next foreground.
    final keepRunningOffscreen =
        _useForegroundService &&
        const {
          'startup',
          'setup',
          'manual',
          'retry',
          'resume',
          'note-close',
          'autosave',
        }.contains(trigger);
    syncing = true;
    if (const {'autosave', 'note-close'}.contains(trigger) && !pushOnly) {
      _lastAutosaveSyncAt = _now();
    }
    syncError = null;
    status = 'Syncing…';
    _cloudAutosave?.cancel();
    notifyListeners();
    var localContentChanged = false;
    var calendarsChanged = false;
    var kindsChanged = false;
    var mountsChanged = false;
    // Inside the try from here on. `_startSyncForeground` swallows its own
    // throws, but a platform channel that never *completes* would strand
    // `syncing` at true with no sync running — and every Sync-dashboard action
    // refuses to act while that flag is set.
    try {
      if (keepRunningOffscreen) {
        _foregroundGeneration = generation;
        await _startSyncForeground('Preparing Nextcloud sync…');
      }
      final syncedNote = note;
      final sourceBeforeSync = syncedNote == null ? null : source;
      final revisionBeforeSync = editRevision;
      var syncChangedNote = false;
      final prepared = await _materializeRevisions(opened, generation);
      if (prepared == null) return false;
      final revisionDatabase = prepared.database;
      final revisionPublisher = prepared.publisher;
      final materializedRevisionIds = prepared.ids;
      final sync = NextcloudSync(
        config,
        onProgress: (stage, path) {
          if (!_owns(opened, generation)) return;
          syncStage = stage == 'idle'
              ? null
              : path == null
              ? stage
              : '$stage · $path';
          // onProgress fires twice per file; a notification nobody can read
          // that fast isn't worth a platform-channel hop each time.
          if (keepRunningOffscreen && syncStage != null) {
            final now = DateTime.now();
            final last = _lastForegroundNotice;
            if (last == null ||
                now.difference(last) >= const Duration(milliseconds: 500)) {
              _lastForegroundNotice = now;
              unawaited(_updateSyncForeground(syncStageLabel(syncStage!)));
            }
          }
          syncProgressTick.notifyListeners();
        },
        canReplaceLocal: (path) =>
            path != syncedNote ||
            (revisionBeforeSync == editRevision && !dirty),
        onLocalContentChanged: (path) {
          localContentChanged = true;
          if (path == syncedNote) syncChangedNote = true;
          opened.markLocallyWritten(path);
          if (path == calendarsSyncPath) calendarsChanged = true;
          if (path == kindsSyncPath) kindsChanged = true;
          if (path == mountsSettingsPath) mountsChanged = true;
        },
      );
      final result = await sync.sync(
        opened,
        trigger: trigger,
        initialMode: initialMode,
        pushOnly: pushOnly,
        remoteChanged: remoteChanged,
      );
      if (!_owns(opened, generation)) return false;
      // Another device changed the calendar list: show it now, not at the
      // next launch (the A24 kept an old unfiltered list until a restart).
      if (calendarsChanged) unawaited(refreshCalendarFeeds(force: true));
      if (kindsChanged) await reloadKindRegistry();
      if (mountsChanged) await reloadMounts();
      if (!_owns(opened, generation)) return false;
      final revisionConflicts = await _ingestRevisions(
        opened,
        generation,
        revisionDatabase,
      );
      if (revisionConflicts == null) return false;
      if (revisionPublisher != null &&
          materializedRevisionIds.isNotEmpty &&
          result.conflicts == 0) {
        await revisionPublisher.acknowledge(materializedRevisionIds);
      }
      var concurrentConflict = false;
      if (syncedNote != null && syncedNote == note) {
        final diskExists = await opened.storage.exists(syncedNote);
        final diskSource = diskExists
            ? await opened.storage.readText(syncedNote)
            : null;
        if (!_owns(opened, generation)) return false;
        final editorChanged = revisionBeforeSync != editRevision || dirty;
        // A missing never-saved daily is not a deletion unless sync changed it.
        if (editorChanged &&
            (diskSource != null || syncChangedNote) &&
            diskSource != sourceBeforeSync &&
            diskSource != source &&
            !(syncedNote == _lastSavedPath && diskSource == _lastSavedSource)) {
          await createSyncConflict(
            opened,
            syncedNote,
            localBytes: utf8.encode(source),
            remoteBytes: diskSource == null ? null : utf8.encode(diskSource),
          );
          if (!_owns(opened, generation)) return false;
          final flushedSource = source;
          await _persistNote(opened, syncedNote, flushedSource);
          if (!_owns(opened, generation)) return false;
          _lastSavedSource = flushedSource;
          _lastSavedPath = syncedNote;
          concurrentConflict = true;
        } else if (editorChanged && diskSource != sourceBeforeSync) {
          // The disk holds something this controller itself wrote — either
          // exactly what the editor shows, or the last 400ms autosave that
          // landed mid-sync before the user kept typing. Both versions are
          // this session's own writes: nothing foreign, no conflict. Flush
          // the buffer if it has moved past the autosave on disk.
          if (diskSource != source) {
            final flushedSource = source;
            await _persistNote(opened, syncedNote, flushedSource);
            if (!_owns(opened, generation)) return false;
            _lastSavedSource = flushedSource;
            _lastSavedPath = syncedNote;
          }
        } else if (!editorChanged && diskSource != sourceBeforeSync) {
          source = diskSource ?? emptyDailyTemplate(syncedNote) ?? '';
        }
      }
      final conflicts = await loadSyncConflicts(opened);
      if (!_owns(opened, generation)) return false;
      // Decoupled from the scan below: a peer's reading file is the whole
      // point of cross-device progress, but pulling it says nothing about the
      // vault's *content*, so it must not drag a full rescan along with it.
      if (result.downloadedReadingState) {
        await reloadReadingState(opened: opened, generation: generation);
      }
      if (result.requiresIndexRefresh ||
          concurrentConflict ||
          indexedRevision < savedRevision) {
        // Automatic pulls must not hold the poll gate during a SAF scan
        // (minutes on large vaults). _scan coalesces subsequent changes.
        if (const {
          'poll',
          'autosave',
          'note-close',
          'startup',
          'resume',
          'background',
        }.contains(trigger)) {
          unawaited(_scan(opened, generation: generation, updateStatus: false));
        } else {
          syncStage = 'index-local-changes';
          rebuildProgress = 0;
          notifyListeners();
          try {
            // Through _scan, not opened.rebuildIndex: this is the *most frequent*
            // reindex trigger — any sync that changed anything — so running it
            // inline here would have left the common case on the root isolate and
            // undone the whole point of the worker. Sync owns the status line, so
            // the built-in status updates are suppressed and progress is routed to
            // syncProgressTick instead.
            await _scan(
              opened,
              generation: generation,
              updateStatus: false,
              onProgress: (complete, total) {
                rebuildProgress = total == 0 ? 1 : complete / total;
                syncProgressTick.notifyListeners();
              },
            );
          } finally {
            if (_owns(opened, generation)) {
              rebuildProgress = null;
              syncProgressTick.notifyListeners();
            }
          }
        }
      }
      if (!_owns(opened, generation)) return false;
      lastSync = result;
      _pollNextAt = null;
      _pollFailures = 0;
      lastSyncAt = _now();
      _transientFailures = 0;
      _firstTransientFailureAt = null;
      syncConflicts = conflicts;
      final changed =
          result.uploaded +
          result.downloaded +
          result.deletedLocal +
          result.deletedRemote +
          result.repaired +
          result.renamed;
      // A forked revision history is not a failed sync: note content converges
      // through file sync. Reported once via status; never via syncError, which
      // renders the whole dashboard as "Sync paused".
      status =
          conflicts.isNotEmpty ||
              concurrentConflict ||
              revisionConflicts.isNotEmpty
          ? 'Needs attention'
          : changed == 0
          ? 'Up to date'
          : 'Synced';
      notifyListeners();
      return true;
    } on SyncDeferred {
      if (!_owns(opened, generation)) return false;
      status = 'Sync deferred while editing';
      queueCloudSync();
      notifyListeners();
      if (localContentChanged) {
        unawaited(_scan(opened, generation: generation, updateStatus: false));
      }
      return false;
    } catch (error, stack) {
      debugPrintStack(
        label: 'Nextcloud sync failed: $error',
        stackTrace: stack,
      );
      // A failed sync and a pending conflict are different facts. Nulling the
      // error whenever any conflict existed meant that on a vault with one
      // stale record — which is where sync problems are most likely — every
      // sync failure was silently discarded.
      if (!_owns(opened, generation)) return false;
      final transient = error is WebDavStatusException
          ? error.statusCode >= 500 && error.statusCode <= 599 ||
                const {423, 429}.contains(error.statusCode)
          : error is SocketException ||
                error is TimeoutException ||
                error is HandshakeException ||
                (error is HttpException &&
                    !RegExp(r'\b[1-5]\d{2}\b').hasMatch(error.message));
      if (transient) {
        _transientFailures++;
        _firstTransientFailureAt ??= _now();
      } else {
        _transientFailures = 0;
        _firstTransientFailureAt = null;
      }
      final quiet =
          const {
            'autosave',
            'poll',
            'background',
            'resume',
            'startup',
          }.contains(trigger) &&
          transient &&
          _transientFailures < 3 &&
          _now().difference(_firstTransientFailureAt!) <
              const Duration(minutes: 10);
      syncError = quiet ? null : friendlySyncError(error);
      if (_isAuthFailure(error)) {
        _pollBlocked = true;
        _pollNextAt = null;
        _pollFailures = 0;
      } else {
        const delays = <Duration>[
          Duration(seconds: 25),
          Duration(seconds: 50),
          Duration(seconds: 100),
          Duration(seconds: 200),
          Duration(seconds: 300),
        ];
        final delay = delays[_pollFailures.clamp(0, delays.length - 1)];
        _pollFailures++;
        _pollNextAt = _now().add(delay);
      }
      status = quiet ? 'Offline — will sync when connected' : syncError!;
      notifyListeners();
      final conflicts = await loadSyncConflicts(opened);
      if (!_owns(opened, generation)) return false;
      syncConflicts = conflicts;
      if (localContentChanged) {
        await _scan(opened, generation: generation, updateStatus: false);
        if (!_owns(opened, generation)) return false;
      }
      if (syncConflicts.isNotEmpty && !quiet) {
        status = 'Needs attention';
        notifyListeners();
      }
      return false;
    } finally {
      // Clear the flag *before* the two awaits, not after: a hang in either
      // would otherwise leave `syncing` true with no sync running, which locks
      // every action on the Sync dashboard.
      if (_owns(opened, generation)) {
        syncing = false;
        syncStage = null;
        notifyListeners();
      }
      await VaultLock.release(opened.storage, 'ui');
      if (keepRunningOffscreen && _owns(opened, generation)) {
        await _stopSyncForeground();
        if (_foregroundGeneration == generation) _foregroundGeneration = null;
      }
    }
  }

  /// Applies one choice to every pending conflict, reindexing once at the end
  /// rather than once per record.
  ///
  /// Returns how many resolved. Stops at the first failure and leaves the rest
  /// pending: a batch that half-worked must not report success, and whatever
  /// stopped it will stop the next one too.
  Future<int> resolveAllConflicts(SyncConflictResolution resolution) async {
    var resolved = 0;
    for (final conflict in [...syncConflicts]) {
      // Re-check against the live list before acting. Every iteration reloads
      // syncConflicts from disk, and that reload self-heals — so a record
      // captured in the snapshot above may already be gone, and resolving it
      // would apply the user's choice to a path that no longer disagrees, or
      // to a *new* record for the same path holding content they never saw.
      // Counting it would then report work that did not happen.
      if (!syncConflicts.any((live) => live.id == conflict.id)) continue;
      // The per-conflict result, not the shared syncError slot. syncNow clears
      // that slot as it starts and a concurrent poll can set it, so reading it
      // here attributed unrelated failures to the batch — and a resolve that
      // returned early without setting it let the batch report "Resolved N"
      // with nothing resolved at all.
      if (!await resolveConflict(conflict, resolution, reindex: false)) break;
      resolved++;
    }
    unawaited(refreshIndex(updateStatus: false, always: true));
    return resolved;
  }

  /// Returns whether the conflict was resolved. Callers that batch must use
  /// this rather than inspecting [syncError], which is shared with sync.
  Future<bool> resolveConflict(
    SyncConflict conflict,
    SyncConflictResolution resolution, {
    String? mergedText,
    bool reindex = true,
  }) async {
    final opened = vault;
    final config = cloud;
    final generation = _vaultGeneration;
    if (opened == null || config == null || !config.isReady) {
      // Never refuse silently — the norm this codebase states at
      // SyncDashboardScreen._run, and the reason a bulk resolve could report
      // success over an untouched vault.
      syncError =
          'Nextcloud is not connected, so conflicts cannot be resolved.';
      status = 'Needs attention';
      notifyListeners();
      return false;
    }
    if (dirty && note == conflict.path) {
      final saved = await save(syncAfter: false);
      if (!_owns(opened, generation)) return false;
      if (!saved || dirty) {
        syncError = 'Save the open note before resolving this conflict.';
        status = 'Needs attention';
        notifyListeners();
        return false;
      }
    }
    final revisionBeforeResolve = editRevision;
    final resolvingNote = note;
    // Announce the attempt before doing any of it. A resolve is a network
    // write plus an index refresh — seconds to minutes on a busy vault — and
    // this method used to notify exactly once, at the very end, so nothing
    // could tell "working" from "dead button". During the A24 incident I twice
    // concluded a resolve had failed while it was still running.
    status = 'Resolving conflict…';
    notifyListeners();
    // Same single-owner rule as syncNow, and for a stronger reason: this is the
    // one operation that deliberately overwrites one side of a disagreement.
    // The background service can be mid-sync in its own engine, and a resolve
    // landing inside that pass writes the losing side to a server the other
    // process is still reconciling against a listing taken before the write.
    // syncNow has taken the lock since the service existed; the resolve — the
    // more destructive of the two — took nothing.
    //
    // A distinct owner from syncNow's 'ui', not a nicety: the lock is
    // re-entrant by owner and [VaultLock.release] deletes the file, so a
    // resolve tapped during a running auto-sync would take the same lock, then
    // hand the service the vault the moment it finished — mid-sync, in the same
    // process. Under its own name it waits for the lock instead, bounded by
    // [resolveLockWait] (background syncs run back to back).
    final deadline = DateTime.now().add(resolveLockWait);
    var acquired = await VaultLock.acquire(opened.storage, 'ui-resolve');
    if (!acquired && resolveLockWait > Duration.zero) {
      status = 'Waiting for the running sync…';
      notifyListeners();
    }
    while (!acquired && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!_owns(opened, generation)) return false;
      acquired = await VaultLock.acquire(opened.storage, 'ui-resolve');
    }
    if (!acquired) {
      if (!_owns(opened, generation)) return false;
      syncError = 'A sync is running. Try again in a moment.';
      status = 'Needs attention';
      notifyListeners();
      return false;
    }
    try {
      if (!_owns(opened, generation)) return false;
      await NextcloudSync(
        config,
        canReplaceLocal: (path) =>
            _owns(opened, generation) &&
            ((path != resolvingNote && path != note) ||
                (revisionBeforeResolve == editRevision && !dirty)),
      ).resolveConflict(opened, conflict, resolution, mergedText: mergedText);
      if (!_owns(opened, generation)) return false;
      if (resolvingNote == conflict.path && note == resolvingNote) {
        final resolvedSource = await opened.storage.exists(conflict.path)
            ? await opened.readText(conflict.path)
            : emptyDailyTemplate(conflict.path) ?? '';
        if (!_owns(opened, generation)) return false;
        if (revisionBeforeResolve == editRevision &&
            !dirty &&
            note == resolvingNote) {
          source = resolvedSource;
        }
      }
      // Refresh from disk rather than just filtering out this one id: a
      // resolve can also self-heal other now-matching records.
      final conflicts = await loadSyncConflicts(opened);
      if (!_owns(opened, generation)) return false;
      syncConflicts = conflicts;
      syncError = null;
      status = syncConflicts.isEmpty ? 'Conflict resolved' : 'Needs attention';
      // The resolution is complete once the remote write and the record
      // cleanup have landed. Reindexing is bookkeeping that follows from it,
      // and awaiting it here meant waiting on a full scan *plus one queued
      // repeat* (see _scan) before saying anything — the ten minutes the user
      // spent staring at an unchanged row.
      if (reindex) {
        unawaited(refreshIndex(updateStatus: false, always: true));
      }
    } catch (error) {
      if (!_owns(opened, generation)) return false;
      // Keep the conflict in the list rather than silently dropping it —
      // an error here (e.g. the remote moved again) must stay visible, not
      // leave the user thinking it resolved when it didn't.
      syncError = friendlySyncError(error);
      status = 'Needs attention';
      notifyListeners();
      return false;
    } finally {
      await VaultLock.release(opened.storage, 'ui-resolve');
    }
    notifyListeners();
    return true;
  }

  Future<bool> probeStorage() async {
    final storage = vault?.storage;
    if (storage == null) return false;
    const path = '.tylog/.storage-health';
    try {
      await storage.writeText(path, 'ok');
      final valid = await storage.readText(path) == 'ok';
      await storage.delete(path);
      storageHealthy = valid;
      return valid;
    } catch (_) {
      try {
        await storage.delete(path);
      } catch (_) {}
      storageHealthy = false;
      return false;
    }
  }

  void updateStatus(String value) {
    status = value;
    notifyListeners();
  }

  bool _copyingVault = false;

  Future<void> pauseForVaultCopy() async {
    _copyingVault = true;
    cancelPendingWork();
    stopCloudPolling();
    while (syncing || _acquiringSyncLock || _pollInFlight) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await _activeScan;
    await Future.wait([
      for (final write in _noteWrites.values) write,
      for (final mutation in _noteMutations.values) mutation.then((_) {}),
      ?_mutationRefreshFuture,
    ]);
    await flushSearch();
  }

  void resumeAfterVaultCopy() {
    _copyingVault = false;
    startCloudPolling();
  }

  void cancelPendingWork() => _cancelTimers();

  Future<void> _startSyncForeground(String detail) => _syncForeground(
    () => AndroidTreeVaultStorage.startSyncForeground(detail: detail),
  );

  Future<void> _updateSyncForeground(String detail) => _syncForeground(
    () => AndroidTreeVaultStorage.updateSyncForeground(detail: detail),
  );

  Future<void> _stopSyncForeground() =>
      _syncForeground(AndroidTreeVaultStorage.stopSyncForeground);

  Future<void> _syncForeground(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      // Checkpoints still make the sync resumable if Android rejects a
      // foreground-service start (for example, from a background context).
      debugPrint('Android sync foreground service unavailable: $error');
    }
  }

  void replaceNote(String path, String value) {
    final closingNote = note != null && note != path;
    note = path;
    source = value;
    _setDirty(false);
    savedRevision = editRevision;
    notifyListeners();
    if (closingNote && (cloud?.isReady ?? false)) {
      unawaited(syncNow(trigger: 'note-close'));
    }
  }

  /// Full-text search, wherever the index happens to live.
  ///
  /// On the worker path it is a message round-trip; on the in-process path (an
  /// explicit [inspector], i.e. tests) it queries the local [searchIndex]. Async
  /// either way so callers do not have to know which.
  Future<List<PkmsSearchResult>> searchNotes(
    String query, {
    String? tag,
    String? status,
    int limit = 50,
  }) async {
    final worker = _worker;
    if (worker == null) {
      return searchIndex.search(query, tag: tag, status: status, limit: limit);
    }
    final results = await worker.search(
      query,
      tag: tag,
      status: status,
      limit: limit,
    );
    if (!searchReady) {
      // The worker now loads its search index on the first query. No revision
      // bump: that made the Search screen re-run and drop this first answer.
      startupMark('search-ready', {'trigger': 'first-query'});
      searchReady = true;
    }
    return results;
  }

  Future<({PkmsValidationReport report, PkmsSearchIndex search})> _readPkms(
    Vault opened,
    VaultIndex built, {
    bool rebuildSearch = false,
    bool Function()? isCancelled,
  }) async {
    final timer = Stopwatch()..start();
    final report = await validatePkmsStorage(
      opened.storage,
      built,
      isCancelled: isCancelled,
    );
    // Surface unparseable task recurrence rules (rrule lives in the app layer,
    // not tylog_core) into the same Problems report the UI already shows.
    report.problems.addAll(validateTaskRecurrences(built.tasks));
    opened.maintenance.stageMillis['validate'] = timer.elapsedMilliseconds;
    final search = await opened.maintenance.buildSearch(
      built,
      rebuildSearch: rebuildSearch,
      isCancelled: isCancelled,
    );
    return (report: report, search: search);
  }

  Future<void> _traceInProcessIndex(Vault opened, VaultIndex built) =>
      appendVaultTrace(opened, [
        {
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'event': 'indexed',
          'trigger': 'auto',
          'notes': built.notes.length,
          'tasks': built.tasks.length,
          'parsedNotes': opened.maintenance.parsedNotes,
          'durationMs': opened.maintenance.durationMs,
          'stageMillis': Map.of(opened.maintenance.stageMillis),
        },
      ]).catchError((_) {});

  PkmsValidationReport _retainValidation(PkmsValidationReport next) {
    final current = validation;
    if (current == null) return next;
    current.problems
      ..clear()
      ..addAll(next.problems);
    return current;
  }

  void _publishCalendar(VaultIndex? source) {
    calendar = [
      ...?source?.calendar.where(
        (item) => !feedEvents.any((event) => event.path == item.notePath),
      ),
      for (final event in feedEvents)
        CalendarItem(
          date: event.date,
          start: event.properties['start']?.toString(),
          kind: CalendarItemKind.dateRef,
          title:
              '${event.label}${source?.notesByPath[event.path]?.properties['source_status'] == 'changed' ? ' · changed' : ''}',
          notePath: event.path,
        ),
      for (final note in source?.notes ?? const <NoteRef>[])
        if (note.kind == 'event' &&
            note.date != null &&
            !feedEvents.any((e) => e.path == note.path))
          CalendarItem(
            date: note.date!,
            start: note.properties['start']?.toString(),
            kind: CalendarItemKind.dateRef,
            title: materializedEventLabel(note),
            notePath: note.path,
          ),
    ]..sort((a, b) => a.date.compareTo(b.date));
    calendarDayMarks =
        source?.calendarDayMarks ?? (daily: <String>{}, refs: <String>{});
    calendarDayMarks = (
      daily: calendarDayMarks.daily,
      refs: {
        ...calendarDayMarks.refs,
        ...calendar
            .where((e) => e.kind != CalendarItemKind.daily)
            .map((e) => e.date),
      },
    );
  }

  VaultIndex _retainIndex(VaultIndex next) {
    // Bumped for every index assignment, including the in-place path below.
    // Anything derived from the index caches against this, and must not cache
    // against the index *object*: the whole point of retaining is that the
    // identity never changes, so `identical(index, cached)` would be true
    // forever and the cache would never invalidate.
    indexRevision++;
    // Every index assignment funnels through here, which makes this the one
    // place that can guarantee the resolver is never stale-or-absent while an
    // index exists. That matters because the callers that need it run inside
    // build: without a retained resolver they each construct a whole-vault one
    // per link (O(vault) per mention chip per repaint).
    final merged = _mergeExternal(next);
    linkResolver = LinkResolver(merged.notes);
    // From `next`, never `index`: the retain path below mutates the *existing*
    // object in place, so reading `index` here would derive from pre-update
    // contents.
    _publishCalendar(next);
    _startAutoCluster(next);
    final current = index;
    if (current == null ||
        identical(current, next) ||
        current.version != next.version) {
      _mergedSource = next;
      _mergedRevision = indexRevision;
      _mergedIndex = merged;
      return next;
    }
    _mergedSource = current;
    _mergedRevision = indexRevision;
    _mergedIndex = merged;
    current.notesByPath
      ..clear()
      ..addAll(next.notesByPath);
    current.backlinksByTarget
      ..clear()
      ..addAll(next.backlinksByTarget);
    current.attachmentBacklinksByPath
      ..clear()
      ..addAll(next.attachmentBacklinksByPath);
    current.problems
      ..clear()
      ..addAll(next.problems);
    current.tasks
      ..clear()
      ..addAll(next.tasks);
    current.issues
      ..clear()
      ..addAll(next.issues);
    current.issueLines
      ..clear()
      ..addAll(next.issueLines);
    return current;
  }

  /// Re-reads `_system/clusters/snapshot.json` (schema 1) into memory; call
  /// after anything rewrites it, then [refreshDerived].
  Future<void> reloadClusterSnapshot() async {
    final opened = vault;
    Map<String, List<String>>? snapshot;
    try {
      if (opened != null &&
          await opened.storage.exists('_system/clusters/snapshot.json')) {
        final json =
            jsonDecode(
                  await opened.storage.readText(
                    '_system/clusters/snapshot.json',
                  ),
                )
                as Map;
        final raw = json['clusters'];
        if (json['schema'] == 1 &&
            raw is Map &&
            raw.entries.every(
              (e) =>
                  e.key is String &&
                  e.value is List &&
                  (e.value as List).every((tag) => tag is String),
            )) {
          snapshot = {
            for (final e in raw.entries)
              e.key as String: (e.value as List).cast<String>(),
          };
        }
      }
    } catch (_) {
      snapshot = null; // Malformed snapshot: fall back to computing.
    }
    final names = opened == null
        ? const <String, String>{}
        : await _readClusterNames(opened);
    if (identical(vault, opened)) {
      _clusterSnapshot = snapshot;
      _clusterNames = names;
    }
  }

  /// Re-reads `_system/clusters/names.json` (schema {"schema": 1, "names": ...})
  /// into memory. Kept alongside [reloadClusterSnapshot] so a user rename stays
  /// in sync with the snapshot. Malformed or unreadable data falls back to {}.
  Future<Map<String, String>> _readClusterNames(Vault opened) async {
    try {
      if (!await opened.storage.exists('_system/clusters/names.json')) {
        return const {};
      }
      final json =
          jsonDecode(
                await opened.storage.readText('_system/clusters/names.json'),
              )
              as Map;
      final raw = json['names'];
      if (json['schema'] == 1 && raw is Map) {
        return {
          for (final e in raw.entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
        };
      }
    } catch (_) {}
    return const {};
  }

  /// Sets or removes a user-chosen display name for [label]. A trimmed empty
  /// name removes the entry; otherwise it sets it. Persists the whole map back
  /// to `_system/clusters/names.json` and notifies listeners.
  Future<void> renameCluster(String label, String name) async {
    final opened = vault;
    if (opened == null) return;
    final trimmed = name.trim();
    final next = <String, String>{..._clusterNames};
    if (trimmed.isEmpty) {
      next.remove(label);
    } else {
      next[label] = trimmed;
    }
    await opened.storage.createDirectory('_system/clusters');
    await opened.storage.writeText(
      '_system/clusters/names.json',
      '${JsonEncoder.withIndent('  ').convert({'schema': 1, 'names': next})}\n',
    );
    _clusterNames = next;
    notifyListeners();
  }

  void _startAutoCluster(VaultIndex current) {
    if (Platform.environment.containsKey('FLUTTER_TEST') ||
        _autoClusterStarted ||
        !(Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
      return;
    }
    _autoClusterStarted = true;
    unawaited(_autoClusterIfStale(current));
  }

  // shortcut: phones skip automatic clustering to avoid concurrent writes to synced vaults.
  Future<void> _autoClusterIfStale(VaultIndex current) async {
    final opened = vault;
    final generation = _vaultGeneration;
    if (opened == null) return;
    try {
      var stale = true;
      if (await opened.storage.exists('_system/clusters/snapshot.json')) {
        try {
          final snapshot = ClusterSnapshot.fromJson(
            jsonDecode(
                  await opened.storage.readText(
                    '_system/clusters/snapshot.json',
                  ),
                )
                as Map,
          );
          stale =
              DateTime.now().toUtc().difference(
                DateTime.parse(snapshot.generatedAt).toUtc(),
              ) >
              const Duration(hours: 24);
        } on Object {
          stale = true;
        }
      }
      if (stale && _owns(opened, generation)) {
        await runClusterStep(opened.storage, current, now: DateTime.now());
        await reloadClusterSnapshot();
        await refreshDerived();
      }
    } catch (_) {
      // Automatic clustering is best-effort; the Incoming action can retry.
    }
  }

  Future<void> _runIdleMaintenance() async {
    if (_disposed || _copyingVault) return;
    if (dirty) return;
    if (lastEditAt != null &&
        _now().difference(lastEditAt!) < const Duration(seconds: 3)) {
      queueCloudSync();
      return;
    }
    if (syncing) {
      _cloudAutosave = Timer(const Duration(seconds: 1), _runIdleMaintenance);
      return;
    }
    if (cloud?.isReady ?? false) {
      // Conflicted paths are skipped per-path by the sync loop; see pollTick.
      await syncNow(trigger: 'autosave');
      return;
    }
    await refreshIndex();
  }

  Future<void> _sweepSafBackups(Vault opened) =>
      sweepVaultLeftovers(opened.storage);

  void _cancelTimers() {
    _githubPushTimer?.cancel();
    _autosave?.cancel();
    _cloudAutosave?.cancel();
    stopCloudPolling();
  }

  final List<Future<void>> _workerShutdowns = [];

  void _shutdownWorker() {
    final worker = _worker;
    _worker = null;
    _indexing = false;
    if (worker != null) _workerShutdowns.add(worker.dispose());
  }

  Future<void> shutdown() async {
    _cancelTimers();
    // Flush the debounce before invalidating ownership or closing SQLite.
    final pendingSave = dirty ? save(syncAfter: false) : Future.value(false);
    _disposed = true;
    cancelRebuild = true;
    _shutdownWorker();
    await Future.wait<void>([
      pendingSave.then((_) {}),
      ..._vaultOpens,
      ..._workerShutdowns,
      ?_activeScan,
      for (final write in _noteWrites.values) write,
      for (final mutation in _noteMutations.values) mutation.then((_) {}),
      ?_mutationRefreshFuture,
      for (final sync in _syncFlights) sync.then((_) {}),
    ]);
    await vault?.maintenance.flushSearch();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_foregroundGeneration != null) {
      _foregroundGeneration = null;
      unawaited(_stopSyncForeground());
    }
    dirtyNotifier.dispose();
    syncProgressTick.dispose();
    _cancelTimers();
    // The search file is a cache; a vault that vanished mid-close just loses it.
    _workerShutdowns.add(flushSearch().catchError((_) {}));
    _shutdownWorker();
    super.dispose();
  }
}

bool _notComposing() => false;

/// Whether the Today note shown on [openedAt] should be refreshed because
/// [now] falls on a different calendar day (day rollover while backgrounded).
bool shouldRolloverToday({required DateTime openedAt, required DateTime now}) {
  return openedAt.year != now.year ||
      openedAt.month != now.month ||
      openedAt.day != now.day;
}

String friendlySyncError(Object error) {
  if (error is WebDavStatusException &&
      (const {502, 503, 504}.contains(error.statusCode) ||
          error.statusCode >= 520 && error.statusCode <= 530)) {
    return 'Nextcloud server is unreachable (${error.statusCode}). '
        'Your notes are saved on this device; sync will retry.';
  }
  if (error is SocketException || error is TimeoutException) {
    return 'Nextcloud connection was interrupted. Progress was saved; Retry resumes.';
  }
  if (error is HandshakeException) {
    return 'Nextcloud security certificate could not be verified.';
  }
  if (error is FileSystemException) {
    return 'TyLog could not update the local vault: '
        '${error.osError?.message ?? error.message}';
  }
  if (error is FormatException) return 'Sync data could not be read.';
  final text = error is HttpException ? error.message : error.toString();
  if (text.contains('401') || text.contains('403')) {
    return 'Nextcloud rejected the login. Re-enter the app password.';
  }
  if (text.contains('404')) {
    return 'The configured Nextcloud folder was not found.';
  }
  if (text.contains('PROPFIND invalid file metadata')) {
    return 'Nextcloud returned invalid file metadata.';
  }
  if (text.contains('507')) return 'Nextcloud is out of storage space.';
  return 'Sync stopped before completion: $text';
}

/// Top-level entry for `compute()` — runs community detection off the UI
/// thread. Mirrors `runForceLayout` in lib/graph.dart. `computeCommunities` is
/// deterministic and touches nothing but its argument, so it is isolate-safe.
CommunityMap computeCommunitiesIsolate(VaultIndex index) =>
    computeCommunities(index);

CommunityMap communitiesFromSnapshotIsolate(
  (VaultIndex, Map<String, List<String>>) input,
) => communitiesFromSnapshot(input.$1, input.$2);

/// Readable text for a sync engine stage id (`push-local`,
/// `sync-file 3/9 · notes/a.typ`); unknown ids pass through.
String syncStageLabel(String stage) {
  final cut = stage.indexOf(' · ');
  final id = cut < 0 ? stage : stage.substring(0, cut);
  final detail = cut < 0 ? '' : stage.substring(cut);
  if (id.startsWith('sync-file ')) return 'Syncing ${id.substring(10)}$detail';
  final label = const {
    'load-local-state': 'Checking local notes',
    'scan-local-shortcut': 'Checking local notes',
    'scan-local': 'Checking local notes',
    'probe-root': 'Checking server',
    'prepare-remote-folder': 'Connecting to server',
    'list-remote': 'Reading server list',
    'push-local': 'Uploading changes',
    'detect-renames': 'Matching renamed notes',
    'download-archive': 'Downloading vault',
    'validate-archive': 'Checking download',
    'extract-archive': 'Unpacking download',
    'verify-remote-writes': 'Verifying uploads',
    'save-local-state': 'Finishing sync',
    'prune-revisions': 'Finishing sync',
    'index-local-changes': 'Updating index',
  }[id];
  return label == null ? stage : '$label$detail';
}
