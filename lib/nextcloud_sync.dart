import 'dart:async';

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:tylog_core/image_identity.dart';
import 'package:tylog_core/safe_file_name.dart';
import 'package:tylog_core/sync_paths.dart' as sync_paths;
import 'package:tylog_core/maintenance.dart';
import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart'
    show compute, listEquals, visibleForTesting;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// ignore: depend_on_referenced_packages
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'nextcloud_sync/chunked_upload.dart';
import 'nextcloud_sync/nfc.dart';
import 'vault.dart';
import 'vault_storage.dart';

export 'package:tylog_core/maintenance.dart'
    show
        isForkedVaultLockPath,
        isOrphanedTempPath,
        isSafBackupPath,
        orphanTempGrace,
        sweepVaultLeftovers;

part 'nextcloud_sync/conflicts.dart';
part 'nextcloud_sync/path_sync.dart';
part 'nextcloud_sync/sync_state.dart';
part 'nextcloud_sync/webdav_client.dart';

class NextcloudConfig {
  const NextcloudConfig({
    required this.serverUrl,
    required this.username,
    required this.password,
    this.remoteFolder = 'TyLogVault',
    this.kind = 'nextcloud',
  });

  final String serverUrl;
  final String username;
  final String password;
  final String remoteFolder;
  final String kind;

  bool get isWebDav => kind == 'webdav';

  bool get isReady {
    final server = Uri.tryParse(serverUrl.trim());
    final folders = _remoteFolders;
    if (server == null) return false;
    // ponytail: https required; http only to loopback (local/test dav). Basic auth
    // over cleartext http to a public host would leak the password on the wire.
    final loopback =
        server.host == 'localhost' ||
        (InternetAddress.tryParse(server.host)?.isLoopback ?? false);
    final schemeOk =
        server.scheme == 'https' || (server.scheme == 'http' && loopback);
    return schemeOk &&
        server.host.isNotEmpty &&
        username.trim().isNotEmpty &&
        password.isNotEmpty &&
        (isWebDav || folders.isNotEmpty) &&
        !folders.any((folder) => folder == '.' || folder == '..');
  }

  List<String> get _remoteFolders => remoteFolder
      .trim()
      .split('/')
      .where((folder) => folder.isNotEmpty)
      .toList();

  Uri get rootUri {
    final base = Uri.parse(serverUrl.trim().replaceFirst(RegExp(r'/+$'), ''));
    if (isWebDav) {
      return base.replace(
        path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}/',
      );
    }
    if (base.path.contains('/remote.php/dav/files/')) {
      return base.path.endsWith('/')
          ? base
          : base.replace(path: '${base.path}/');
    }
    return base.replace(
      path:
          '${base.path.replaceFirst(RegExp(r'/+$'), '')}/remote.php/dav/files/${username.trim()}/${_remoteFolders.join('/')}/',
    );
  }

  bool get usesDirectWebDavUrl =>
      isWebDav ||
      Uri.parse(serverUrl.trim()).path.contains('/remote.php/dav/files/');

  Uri get filesUri {
    if (usesDirectWebDavUrl) return rootUri;
    final base = Uri.parse(serverUrl.trim().replaceFirst(RegExp(r'/+$'), ''));
    return base.replace(
      path:
          '${base.path.replaceFirst(RegExp(r'/+$'), '')}/remote.php/dav/files/${username.trim()}/',
    );
  }

  NextcloudConfig withPassword(String password) => NextcloudConfig(
    serverUrl: serverUrl,
    username: username,
    password: password,
    remoteFolder: remoteFolder,
    kind: kind,
  );

  // ponytail: password lives in the OS keystore only, never in vaults.json /
  // nextcloud.json. `password` is intentionally absent from toJson.
  Map<String, Object?> toJson() => {
    'serverUrl': serverUrl,
    'username': username,
    'remoteFolder': remoteFolder,
    if (kind != 'nextcloud') 'kind': kind,
  };

  static NextcloudConfig fromJson(Map<String, Object?> json) => NextcloudConfig(
    serverUrl: json['serverUrl'] as String? ?? json['url'] as String? ?? '',
    username: json['username'] as String? ?? '',
    // Legacy inline password (pre-keystore files); migrated out on next load/save.
    password: json['password'] as String? ?? '',
    remoteFolder: json['remoteFolder'] as String? ?? 'TyLogVault',
    kind: json['kind'] as String? ?? 'nextcloud',
  );

  static const _secure = FlutterSecureStorage();
  static String _secretKey(String? vaultId) =>
      'nextcloud-password-${vaultId ?? '__default__'}';

  Future<void> saveSecret({String? vaultId}) =>
      _secure.write(key: _secretKey(vaultId), value: password);

  static Future<String?> readSecret({String? vaultId}) =>
      _secure.read(key: _secretKey(vaultId));

  static Future<void> deleteSecret({String? vaultId}) =>
      _secure.delete(key: _secretKey(vaultId));

  static Future<File> settingsFile({String? vaultId}) async {
    final base = await getApplicationDocumentsDirectory();
    final suffix = vaultId == null
        ? ''
        : '-${sha256.convert(utf8.encode(vaultId))}';
    return File('${base.path}/nextcloud$suffix.json');
  }

  static Future<NextcloudConfig?> load({String? vaultId}) async {
    final file = await settingsFile(vaultId: vaultId);
    if (!await file.exists()) return null;
    final config = fromJson(
      jsonDecode(await file.readAsString()) as Map<String, Object?>,
    );
    final secret = await readSecret(vaultId: vaultId);
    if (secret != null) return config.withPassword(secret);
    // Migrate a legacy inline password into the keystore and strip it from disk.
    if (config.password.isNotEmpty) await config.save(vaultId: vaultId);
    return config;
  }

  Future<void> save({String? vaultId}) async {
    await saveSecret(vaultId: vaultId);
    final file = await settingsFile(vaultId: vaultId);
    await writeFileAtomic(file, utf8.encode(jsonEncode(toJson())));
  }
}

enum RemoteVaultKind { missing, empty, validVault, nonVault }

enum InitialSyncMode { uploadLocal, downloadRemote, safeMerge }

InitialSyncMode initialSyncModeFor({
  required bool localHasData,
  required bool remoteHasData,
}) => localHasData && !remoteHasData
    ? InitialSyncMode.uploadLocal
    : !localHasData && remoteHasData
    ? InitialSyncMode.downloadRemote
    : InitialSyncMode.safeMerge;

class RemoteVaultInspection {
  const RemoteVaultInspection(this.kind, {this.userFileCount = 0});

  final RemoteVaultKind kind;
  final int userFileCount;
}

class LocalSyncInspection {
  const LocalSyncInspection({
    required this.userFileCount,
    required this.pristineStarterPaths,
  });

  final int userFileCount;
  final List<String> pristineStarterPaths;

  bool get hasUserContent => userFileCount > 0;
}

Future<LocalSyncInspection> inspectLocalSync(Vault vault) async {
  var userFiles = 0;
  final pristine = <String>[];
  for (final entry in await vault.storage.list(recursive: true)) {
    if (entry.isDirectory || !isSyncableVaultPath(entry.path)) continue;
    if (entry.path.startsWith('_system/')) continue;
    if (entry.path.startsWith('daily/') && entry.path.endsWith('.typ')) {
      final source = await vault.storage.readText(entry.path);
      if (isPristineStarterNote(entry.path, source)) {
        pristine.add(entry.path);
        continue;
      }
    }
    userFiles++;
  }
  pristine.sort();
  return LocalSyncInspection(
    userFileCount: userFiles,
    pristineStarterPaths: pristine,
  );
}

/// A poll is skippable only when both collection etags are known and match,
/// and the caller knows there are no unsaved local edits.
bool canSkipPoll({
  required bool dirty,
  required String? lastEtag,
  required String? currentEtag,
}) {
  if (dirty) return false;
  final previous = NextcloudSync._normEtag(lastEtag);
  final current = NextcloudSync._normEtag(currentEtag);
  return previous != null &&
      previous.isNotEmpty &&
      current != null &&
      current.isNotEmpty &&
      previous == current;
}

/// A WebDAV request that completed with a definitive error status. Unlike a
/// dropped connection (a plain [HttpException]/[SocketException]), retrying
/// cannot change the outcome, so [NextcloudSync._retryTransient] rethrows these
/// at once instead of burning the retry budget at every sync stage.
class WebDavStatusException extends HttpException {
  WebDavStatusException(super.message, this.statusCode);

  final int statusCode;
}

/// A cooperative stop after saving progress for the next run.
class SyncCancelled implements Exception {}

class NextcloudSync {
  NextcloudSync(
    this.config, {
    this.onProgress,
    this.canReplaceLocal,
    this.onLocalContentChanged,
    bool? isWindows,
  }) : isWindows = isWindows ?? Platform.isWindows;

  /// Raised when the remote copy changed into something genuinely different
  /// while the user was deciding, so their choice was made about content that
  /// is no longer there.
  ///
  /// Only reached after one refresh-and-recompare: a file re-uploaded with
  /// identical bytes moves its etag without changing anything the user saw,
  /// and that case now proceeds instead of failing. Named so tests and
  /// [friendlySyncError] can pin it.
  static const remoteMovedDuringResolve =
      'Nextcloud changed this file while you were deciding. '
      'Reopen the conflict to see the new version.';

  final NextcloudConfig config;
  final void Function(String stage, String? path)? onProgress;
  final bool Function(String path)? canReplaceLocal;
  final void Function(String path)? onLocalContentChanged;
  final bool isWindows;
  final _windowsSkippedPaths = <String>{};
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  final _remoteWrites = <String>{};
  bool _localContentChanged = false;
  var _listedFolders = 0;
  var _listedEntries = 0;
  // Where PROPFIND time goes (connect, server wait, body, parse), summed per
  // run. It separates a slow server from a lossy phone link.
  final _propfindMillis = <String, int>{};
  // Concurrent uploads into a new folder wait for the same MKCOL.
  final _ensuredParents = <String, Future<void>>{};

  void _recordLocalContentChange(String path) {
    if (!isDeviceScopedVaultPath(path)) {
      _localContentChanged = true;
      onLocalContentChanged?.call(path);
    }
  }

  /// How often a run may persist its cursor map mid-loop.
  ///
  /// Bounds checkpoint cost by wall-clock instead of by vault size — see the
  /// comment at the call site. `@visibleForTesting` so a test can drive many
  /// checkpoints without waiting real seconds.
  @visibleForTesting
  static Duration checkpointInterval = const Duration(seconds: 5);

  static Duration propfindBodyTimeout = const Duration(seconds: 60);
  static List<Duration> connectionRetryDelays = const [
    Duration(seconds: 1),
    Duration(seconds: 3),
  ];
  // ponytail: fixed schedule (~50 s total) for 423/429/503; honour
  // Retry-After if a server ever needs longer.
  static List<Duration> busyRetryDelays = const [
    Duration(seconds: 2),
    Duration(seconds: 8),
    Duration(seconds: 15),
    Duration(seconds: 25),
  ];

  /// Cheap, conservative preflight for a background poll: uncertain remote
  /// state falls through to a full sync.
  ///
  /// Deliberately does *not* verify the local tree against the cursors. That
  /// check costs a full recursive listing (~2.3s of the storage thread on a
  /// 1700-note SAF vault, every 25s) and this is not the path local edits
  /// travel: an edit schedules its own sync through
  /// `WorkspaceController.queueCloudSync`, and `sync()` still runs the local
  /// check on every startup, resume and manual run. What this gives up is
  /// noticing a local change made by *another app* during a poll — that now
  /// waits for the next full scan (at most ten minutes) instead.

  // Nextcloud quotes the etag in PROPFIND (getetag) but not in the PUT `oc-etag`
  // header, so a stored upload etag never string-matches the next PROPFIND and
  // every upload looks like a remote change → spurious download (ping-pong).
  // Apache also adds `-gzip` to GET etags for compressed representations.
  // Canonicalize those, surrounding quotes and a weak `W/` prefix for compares
  // and cursor storage; the raw etag is still sent verbatim in If-Match.
  static String? _normEtag(String? etag) {
    if (etag == null) return null;
    var value = etag.trim();
    if (value.toLowerCase().startsWith('w/')) value = value.substring(2);
    return value.replaceAll('"', '').replaceFirst(RegExp(r'-gzip$'), '');
  }

  Future<bool> pollIsUnchanged(
    Vault vault, {
    required bool dirty,
    Future<void> Function(bool changed)? onProbe,
  }) async {
    try {
      if (dirty || vault.hasPendingSyncWrites || !vault.syncScanIsFresh) {
        return false;
      }
      final state = await _loadSyncState(vault);
      if (config.isWebDav ||
          state.recovered ||
          state.remoteMismatch ||
          state.rootEtag == null ||
          state.folders[''] == null ||
          state.cursors.values.any((cursor) => !cursor.remoteConfirmed) ||
          (await loadSyncConflicts(vault)).isNotEmpty) {
        return false;
      }
      final currentEtag = await _retryTransient(_rootEtag);
      final unchanged = canSkipPoll(
        dirty: dirty,
        lastEtag: state.rootEtag,
        currentEtag: currentEtag,
      );
      await onProbe?.call(!unchanged);
      return unchanged;
    } catch (_) {
      vault.lastFullSyncScan = null;
      return false;
    } finally {
      _client.close(force: true);
    }
  }

  Future<RemoteVaultInspection> inspectRemoteVault() async {
    try {
      final result = await _remoteFiles(
        allowMissing: true,
        includeNonSyncable: true,
      );
      if (result == null) {
        return const RemoteVaultInspection(RemoteVaultKind.missing);
      }
      final remote = result.files;
      if (remote.isEmpty) {
        return const RemoteVaultInspection(RemoteVaultKind.empty);
      }
      final userFiles = remote.keys
          .where(
            (path) => isSyncableVaultPath(path) && !path.startsWith('_system/'),
          )
          .length;
      return RemoteVaultInspection(
        remote.containsKey('_system/tylog.typ')
            ? RemoteVaultKind.validVault
            : RemoteVaultKind.nonVault,
        userFileCount: userFiles,
      );
    } finally {
      _client.close(force: true);
    }
  }

  static final _vaultRuns = <Object, Future<void>>{};
  static final _lastWindowsSkipped = <Object, List<String>>{};

  Future<SyncResult> sync(
    Vault vault, {
    String trigger = 'manual',
    InitialSyncMode? initialMode,
    bool pushOnly = false,
    bool remoteChanged = false,
    bool Function()? isCancelled,
  }) async {
    final key = vault.storage.syncIdentity;
    final previous = _vaultRuns[key] ?? Future<void>.value();
    final done = Completer<void>();
    _vaultRuns[key] = done.future;
    await previous;
    _windowsSkippedPaths.clear();
    final storage = vault.storage is CompositeVaultStorage
        ? (vault.storage as CompositeVaultStorage).main
        : vault.storage;
    var acquired = false;
    try {
      if (storage is AndroidTreeVaultStorage) {
        await storage.acquireSync();
        acquired = true;
      }
      return await _sync(
        vault,
        trigger: trigger,
        initialMode: initialMode,
        pushOnly: pushOnly,
        remoteChanged: remoteChanged,
        isCancelled: isCancelled,
      );
    } finally {
      try {
        if (acquired) await (storage as AndroidTreeVaultStorage).releaseSync();
      } finally {
        done.complete();
        if (identical(_vaultRuns[key], done.future)) _vaultRuns.remove(key);
      }
    }
  }

  Future<SyncResult> _sync(
    Vault vault, {
    String trigger = 'manual',
    InitialSyncMode? initialMode,
    bool pushOnly = false,
    bool remoteChanged = false,
    bool Function()? isCancelled,
  }) async {
    _localContentChanged = false;
    final runId = DateTime.now().toUtc().microsecondsSinceEpoch.toString();
    var stage = 'start';
    String? currentPath;
    var up = 0;
    var upContent = 0;
    var down = 0;
    var downContent = 0;
    var downReading = false;
    var skip = 0;
    var conflict = 0;
    var repaired = 0;
    var renamed = 0;
    var deletedLocal = 0;
    var deletedRemote = 0;
    var remoteCount = 0;
    var cursorsDirty = false;
    String? freshRootEtag;
    Map<String, String?>? freshFolders;
    var pushRaced = false;
    Map<String, SyncCursor>? syncState;
    RemoteArchiveSnapshot? archiveSnapshot;
    var pristineStarterPaths = const <String>[];
    final decisions = <SyncDecision>[];
    // Per-stage wall time, accumulated through the hook every stage already
    // calls. Measured on a real device, a pass that transferred nothing still
    // took 30-57s and even the no-change shortcut cost 21-25s — with no way to
    // tell which stage that was. The trace is buffered and written once per
    // run, so this costs nothing extra in I/O.
    //
    // Keyed on the stage *name* with the per-file suffix stripped, or the
    // 11,604 `sync-file i/N` transitions would each be their own bucket.
    final stageMillis = <String, int>{};
    final stageWatch = Stopwatch()..start();
    var stageStartedAt = 0;
    void progress(String next, [String? path]) {
      final bucket = stage.startsWith('sync-file')
          ? 'sync-file'
          : stage.startsWith('download-archive')
          ? 'download-archive'
          : stage;
      stageMillis[bucket] =
          (stageMillis[bucket] ?? 0) +
          (stageWatch.elapsedMilliseconds - stageStartedAt);
      stageStartedAt = stageWatch.elapsedMilliseconds;
      stage = next;
      currentPath = path;
      onProgress?.call(next, path);
    }

    /// Closes out the stage in flight so the last one is not lost.
    Map<String, int> stageProfile() {
      progress(stage);
      return {
        for (final entry in stageMillis.entries)
          if (entry.value > 0) entry.key: entry.value,
      };
    }

    // ponytail: trace events are buffered and written once per sync (one SAF
    // write instead of a full read+rewrite per event); a hard process kill
    // loses that run's trace, acceptable for diagnostics.
    // Local writes this pass will have accounted for by the time it completes.
    // Snapshotted before any work so a save landing mid-pass is not cleared
    // unseen.
    final coveredWrites = vault.pendingSyncWrites;
    final hadLocalWrites = coveredWrites.isNotEmpty;
    var skippedLocalScan = false;
    final deferredLocalPaths = <String>{};

    /// The push/shortcut local listing, reused by the full path.
    ({List<VaultStorageEntry> raw, Map<String, VaultStorageEntry> syncable})?
    scannedListing;

    final traceEvents = <Map<String, Object?>>[];
    progress(stage);
    traceEvents.add({
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'runId': runId,
      'event': 'started',
      'trigger': trigger,
    });
    void checkCancellation() {
      if (isCancelled?.call() == true) throw SyncCancelled();
    }

    try {
      if (!config.isReady) throw StateError('Nextcloud settings are empty');
      progress('load-local-state');
      final loadedState = await _loadSyncState(vault);
      // A state file predating `schema`/`remoteKey` is trusted, and an audit
      // was right to call that "absent read as current". The answer is not to
      // reject it — that discards a tested migration — nor to treat it as
      // recovered, which hands the user a comparison per file on their first
      // sync after upgrading. It is to end the ambiguity immediately: force
      // the rewrite, so the cursors are bound to this server from the next
      // pass onward and the window is provably one pass wide.
      cursorsDirty = loadedState.legacy;
      syncState = initialMode == null
          ? loadedState.cursors
          : <String, SyncCursor>{};
      checkCancellation();
      final stateRecovered = initialMode == null && loadedState.recovered;
      final canSkipLocalScan =
          (trigger == 'poll' || trigger == 'autosave') &&
          initialMode == null &&
          !hadLocalWrites &&
          vault.syncScanIsFresh &&
          !stateRecovered &&
          !loadedState.remoteMismatch &&
          !loadedState.legacy;
      if (loadedState.remoteMismatch) {
        traceEvents.add({
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'runId': runId,
          'event': 'state-reset-remote',
          'trigger': trigger,
        });
      }
      if (stateRecovered) {
        traceEvents.add({
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'runId': runId,
          'event': 'state-recovered',
          'trigger': trigger,
        });
      }
      if (initialMode == null &&
          !stateRecovered &&
          !loadedState.remoteMismatch &&
          !loadedState.legacy &&
          syncState.isNotEmpty) {
        final conflicted = {
          for (final conflict in await loadSyncConflicts(vault))
            nfcPath(conflict.path),
        };
        progress('push-local');
        if (coveredWrites.isNotEmpty) {
          // Reject NFC collisions before any upload can overwrite another note.
          scannedListing = await _localFiles(vault.storage);
        }
        for (final path in coveredWrites.toList()) {
          checkCancellation();
          if (_isSyncInternal(path) || conflicted.contains(nfcPath(path))) {
            continue;
          }
          final previous = syncState[nfcPath(path)];
          if (previous != null && previous.remoteEtag == null) continue;
          // The receipt certifies the bytes as of the read, not the PUT's end:
          // an autosave landing during a slow upload must not look synced.
          final readAt = DateTime.now().millisecondsSinceEpoch;
          final stat = await vault.storage.stat(path);
          if (stat == null) continue; // Deletions need the normal sync guards.
          final large = (stat.size ?? 0) > 10 * 1024 * 1024;
          final bytes = large ? null : await vault.storage.readBytes(path);
          final hash = bytes == null
              ? await vault.storage.hash(path)
              : sha256.convert(bytes).toString();
          if (hash != previous?.localSha256) {
            try {
              final etag = await _retryTransient(
                () => _uploadStorage(
                  path,
                  vault.storage,
                  bytes: bytes,
                  localHash: hash,
                  remote: previous == null
                      ? null
                      : _RemoteFile(
                          modified: DateTime.fromMillisecondsSinceEpoch(
                            previous.remoteMillis ?? 0,
                            isUtc: true,
                          ),
                          etag: '"${_normEtag(previous.remoteEtag)}"',
                        ),
                ),
              );
              syncState[nfcPath(path)] = SyncCursor(
                remoteConfirmed: false,
                recordedAt: readAt,
                localMillis: stat.modified?.millisecondsSinceEpoch,
                localSize: bytes?.length ?? stat.size,
                localSha256: hash,
                uploadedSha256: hash,
                remoteMillis: DateTime.now().millisecondsSinceEpoch,
                // A later probe may describe a peer edit, not these bytes.
                remoteEtag: _normEtag(etag),
              );
              cursorsDirty = true;
              up++;
              if (!isDeviceScopedVaultPath(path)) upContent++;
            } on _RemoteChanged {
              pushRaced = true;
              continue; // Re-list and let the existing conflict path decide.
            }
          }
          // A save of this same path may have landed during the PUT.
          if (await vault.storage.hash(path) == hash) {
            vault.clearPendingSyncWrites([path]);
          }
          coveredWrites.remove(path);
        }
        checkCancellation();
        if (pushOnly && !pushRaced) {
          if (_remoteWrites.isNotEmpty) {
            await _refreshWrittenFolders(syncState, loadedState.folders);
          }
          if (cursorsDirty) {
            await _saveSyncState(
              vault,
              syncState,
              rootEtag: loadedState.folders[''],
              folders: loadedState.folders,
            );
          }
          traceEvents.add({
            'timestamp': DateTime.now().toUtc().toIso8601String(),
            'runId': runId,
            'event': 'completed',
            'trigger': trigger,
            'stageMillis': stageProfile(),
            'listedFolders': _listedFolders,
            'listedEntries': _listedEntries,
            'propfindMillis': Map.of(_propfindMillis),
            'uploaded': up,
            'downloaded': 0,
            'remoteCount': syncState.length,
          });
          await _pruneSyncSnapshots(vault.storage);
          if (!loadedState.recovered) {
            await vault.pruneLocalRevisions(
              syncState.keys,
              knownPaths: loadedState.cursors.keys,
            );
          }
          return SyncResult(
            trigger: trigger,
            uploaded: up,
            uploadedContent: upContent,
            downloaded: 0,
            skipped: 0,
            conflicts: 0,
            remoteCount: syncState.length,
            skippedPaths:
                _lastWindowsSkipped[vault.storage.syncIdentity] ?? const [],
          );
        }
      }
      // An unchanged remote root needs no pull. Clean polls reuse a recent
      // full scan; startup/resume/manual and expired polls verify the tree.
      // A changed root falls through to the folder listing below.
      // `!vault.hasPendingSyncWrites` is load-bearing, not belt-and-braces.
      // The shortcut's local check is mtime+size, and SAF reports mtime at
      // second granularity, so a same-size edit landing in the same second as
      // the cursor's recorded mtime looks identical to it. Worse, the failure
      // is permanent rather than transient: the shortcut writes nothing, so the
      // cursor is never updated and every later pass makes the same mistake
      // until something unrelated moves the file's mtime. The scanner has
      // carried a set for this hazard from the start; sync had none.
      if (!remoteChanged &&
          initialMode == null &&
          !stateRecovered &&
          !loadedState.remoteMismatch &&
          !loadedState.legacy &&
          !vault.hasPendingSyncWrites &&
          !pushRaced &&
          syncState.values.every((cursor) => cursor.remoteConfirmed) &&
          loadedState.folders[''] != null &&
          loadedState.rootEtag != null &&
          !config.isWebDav &&
          // First Windows run of this process lists once to find skipped names.
          (!isWindows ||
              _lastWindowsSkipped.containsKey(vault.storage.syncIdentity))) {
        progress('probe-root');
        final unresolvedForShortcut = await loadSyncConflicts(vault);
        if (unresolvedForShortcut.isEmpty ||
            (trigger == 'poll' &&
                !unresolvedForShortcut.any(
                  (c) =>
                      c.path.startsWith('_system/jobs/') ||
                      isRegenerableCachePath(c.path) ||
                      c.path.startsWith('_system/revisions/note-'),
                ))) {
          final probedEtag = await _retryTransient(_rootEtag);
          checkCancellation();
          if (canSkipPoll(
            dirty: false,
            lastEtag: loadedState.rootEtag,
            currentEtag: probedEtag,
          )) {
            progress('scan-local-shortcut');
            // Startup: the remote is unchanged and a local-only change can
            // wait for the first poll. Walking 19.5k files here (~4 s on a
            // P30) ran alongside the worker's own walk and slowed both.
            // lastFullSyncScan stays unset, so that poll does the full check.
            final useCachedLocal =
                (canSkipLocalScan || trigger == 'startup') &&
                !vault.hasPendingSyncWrites;
            if (!useCachedLocal) {
              scannedListing ??= await _localFiles(vault.storage);
              vault.lastFullSyncScan = DateTime.now();
            }
            checkCancellation();
            if (useCachedLocal ||
                _matchesLocalCursorSnapshot(
                  scannedListing!.syncable,
                  syncState,
                  pendingPaths: {
                    for (final c in unresolvedForShortcut) nfcPath(c.path),
                  },
                )) {
              remoteCount = syncState.length;
              traceEvents.add({
                'timestamp': DateTime.now().toUtc().toIso8601String(),
                'runId': runId,
                'event': 'no-change-shortcut',
                'stageMillis': stageProfile(),
                'listedFolders': _listedFolders,
                'listedEntries': scannedListing == null
                    ? _listedEntries
                    : '${scannedListing.syncable.length}/${scannedListing.raw.length} local '
                          '(${_topCounts(scannedListing.raw)})',
                'propfindMillis': Map.of(_propfindMillis),
                'trigger': trigger,
                'uploaded': 0,
                'downloaded': 0,
                'skipped': 0,
                'conflicts': 0,
                'repaired': 0,
                'renamed': 0,
                'deletedLocal': 0,
                'deletedRemote': 0,
                'remoteCount': remoteCount,
              });
              await _pruneSyncSnapshots(vault.storage);
              return SyncResult(
                trigger: trigger,
                uploaded: 0,
                downloaded: 0,
                skipped: 0,
                conflicts: 0,
                remoteCount: remoteCount,
                // Root unchanged: the last full listing's Windows skips still hold.
                skippedPaths:
                    _lastWindowsSkipped[vault.storage.syncIdentity] ?? const [],
              );
            }
          }
        }
      }
      progress('prepare-remote-folder');
      // MKCOLs the configured folder; it answers 405 every run after the
      // first, so it is deliberately below the shortcut rather than above it.
      // The pre-loop stages need the same transient-error protection as the
      // per-file loop: a socket abort here otherwise kills every run at start.
      await _retryTransient(_ensureConfiguredFolder);
      progress('list-remote');
      final pendingConflicts = {
        for (final c in await loadSyncConflicts(vault)) nfcPath(c.path): c,
      };
      // Windows lists fully: the incremental listing rebuilds unchanged folders
      // from cursors, and a skipped name has none, so it would drop off the report.
      final remoteResult = initialMode != null || pushRaced || isWindows
          ? (await _retryTransient(_remoteFiles))!
          : await _retryTransient(
              () => _changedRemoteFiles(
                syncState!,
                loadedState.folders,
                pendingConflicts,
              ),
            );
      final remote = remoteResult.files;
      if (isWindows) {
        for (final path in remote.keys.toList()) {
          if (windowsInvalidPath(path)) {
            _windowsSkippedPaths.add(path);
            remote.remove(path);
          }
        }
        for (final path in _windowsSkippedPaths) {
          if (syncState.remove(path) != null) cursorsDirty = true;
        }
      }
      freshRootEtag = remoteResult.rootEtag;
      freshFolders = remoteResult.folders;
      remoteCount = remote.length;
      checkCancellation();
      final remoteUserCount = remote.keys
          .where((path) => !path.startsWith('_system/'))
          .length;
      // Mirror of the "refusing to propagate deletions" guard below, for the
      // other direction: a remote listing that no longer looks like a TyLog
      // vault, or that lost most of what our cursors remember, is a server
      // incident (wiped folder, wrong mount) — restore it, never mirror the
      // wipe locally. Individual remote deletions pass this easily.
      final allowLocalDeletes =
          remote.containsKey('_system/tylog.typ') &&
          remote.length >= (syncState.length * 0.5).ceil();
      if (initialMode == InitialSyncMode.uploadLocal &&
          (remoteUserCount > 0 ||
              remote.isNotEmpty && !remote.containsKey('_system/tylog.typ'))) {
        throw StateError(
          'The cloud folder changed and is no longer an empty TyLog vault.',
        );
      }
      if (initialMode == InitialSyncMode.downloadRemote &&
          (!remote.containsKey('_system/tylog.typ') || remoteUserCount == 0)) {
        throw StateError(
          'The cloud folder changed and is not a populated TyLog vault.',
        );
      }
      if (initialMode == InitialSyncMode.safeMerge &&
          remote.isNotEmpty &&
          !remote.containsKey('_system/tylog.typ')) {
        throw StateError('The cloud folder is not a TyLog vault.');
      }
      if (initialMode == InitialSyncMode.downloadRemote) {
        final local = await inspectLocalSync(vault);
        if (local.hasUserContent) {
          throw StateError('The local vault changed and is no longer empty.');
        }
        pristineStarterPaths = local.pristineStarterPaths;
      }
      // The shortcut above already walked the tree; on a pass where it found a
      // local change, re-walking cost a second full SAF listing (9.3s of an
      // 18.1s pass on the P30's 11,610 files). Nothing local is written
      // between the two points, so the snapshot is the same one either way.
      progress('scan-local');
      skippedLocalScan =
          canSkipLocalScan &&
          !vault.hasPendingSyncWrites &&
          !pushRaced &&
          scannedListing == null;
      final Map<String, VaultStorageEntry> localEntries;
      if (skippedLocalScan) {
        localEntries = {
          for (final entry in syncState.entries)
            entry.key: VaultStorageEntry(
              path: entry.key,
              isDirectory: false,
              size: entry.value.localSize,
              modified: entry.value.localMillis == null
                  ? null
                  : DateTime.fromMillisecondsSinceEpoch(
                      entry.value.localMillis!,
                    ),
            ),
        };
        final conflictedPaths = {
          for (final c in await loadSyncConflicts(vault)) c.path,
        };
        for (final path in {...syncState.keys, ...remote.keys}) {
          final previous = syncState[path];
          final file = remote[path];
          if (previous != null &&
              file != null &&
              previous.remoteEtag != null &&
              _normEtag(file.etag) == _normEtag(previous.remoteEtag) &&
              !conflictedPaths.contains(path)) {
            continue;
          }
          final stat = await vault.storage.stat(path);
          if (stat != null) {
            localEntries[path] = stat;
          } else if (isRegenerableCachePath(path)) {
            localEntries.remove(path);
          } else if (previous != null) {
            // A partial view cannot prove a local deletion. Defer until full scan.
            deferredLocalPaths.add(path);
          }
        }
      } else {
        final localListing = scannedListing ?? await _localFiles(vault.storage);
        vault.lastFullSyncScan = DateTime.now();
        localEntries = localListing.syncable;
        repaired = await _cleanResolvedConflictCopies(vault, localListing.raw);
      }
      checkCancellation();
      if (syncState.isNotEmpty && remote.isNotEmpty && localEntries.isEmpty) {
        throw StateError(
          'Local vault listed no syncable files; refusing to propagate deletions.',
        );
      }
      progress('detect-renames');
      final renameDetection = deferredLocalPaths.isNotEmpty
          ? const _RenameDetection(
              decisions: [],
              protectedLocalDeletions: <String>{},
            )
          : await _detectRenames(
              vault,
              localEntries,
              remote,
              syncState,
              progress,
              rootEtag: freshRootEtag,
            );
      renamed = renameDetection.decisions.length;
      decisions.addAll(renameDetection.decisions);
      // ponytail: proportional guard against a flaky DocumentsProvider dropping
      // listing entries; threshold max(10, 25%), add a confirmation flow if it
      // ever fires on legitimate bulk deletes.
      final plannedDeletions = syncState.keys
          .where(
            (path) =>
                !localEntries.containsKey(path) && remote.containsKey(path),
          )
          .length;
      final deletionLimit = math.max(10, syncState.length ~/ 4);
      if (plannedDeletions > deletionLimit) {
        throw StateError(
          'Refusing to propagate $plannedDeletions deletions '
          '(limit $deletionLimit); local listing may be incomplete.',
        );
      }
      // Save the bootstrap/reset marker before the first transfer. A retry can
      // then resume even if Android kills the process before the first batch.
      // Only a genuine reset/bootstrap needs this write — a plain steady-state
      // run hasn't changed anything relative to what's already on disk.
      if (stateRecovered || loadedState.remoteMismatch || initialMode != null) {
        await _saveSyncState(vault, syncState, rootEtag: freshRootEtag);
      }
      if (_shouldUseArchive(
        initialMode: initialMode,
        stateRecovered: stateRecovered,
        local: localEntries,
        remote: remote,
        state: syncState,
      )) {
        try {
          archiveSnapshot = await _downloadArchive(remote, progress);
        } on IOException {
          archiveSnapshot = null; // fall back to per-file transfers
        } on TimeoutException {
          archiveSnapshot = null;
        }
      }
      if (archiveSnapshot != null) progress('extract-archive');
      for (final path in pristineStarterPaths) {
        final actualPath = localEntries[path]?.path ?? path;
        await _snapshotBeforeReplacement(vault.storage, actualPath);
        await vault.storage.delete(actualPath);
        _recordLocalContentChange(actualPath);
        localEntries.remove(path);
      }
      final unresolved = {
        for (final conflict in await loadSyncConflicts(vault))
          nfcPath(conflict.path): conflict,
      };
      final allPaths = <String>{
        ...localEntries.keys,
        ...remote.keys,
        ...syncState.keys,
        ...unresolved.keys,
      }.difference(_windowsSkippedPaths).toList();
      allPaths.sort((a, b) {
        // Apply proven absences before transfers; _syncPath keeps the wipe and
        // local-change guards. No second confirmation pull is needed.
        final aMissing = syncState!.containsKey(a) && !remote.containsKey(a);
        final bMissing = syncState.containsKey(b) && !remote.containsKey(b);
        return aMissing == bMissing ? a.compareTo(b) : (aMissing ? -1 : 1);
      });
      checkCancellation();
      final cursors = syncState;
      var completed = 0;
      var nextPath = 0;
      Object? firstError;
      StackTrace? firstStack;
      Future<void> checkpointTail = Future.value();
      var lastCheckpoint = DateTime.now();
      var cancelled = false;
      Future<void> worker() async {
        while (firstError == null) {
          // Finish in-flight files before saving the partial checkpoint.
          if (cancelled || isCancelled?.call() == true) {
            cancelled = true;
            return;
          }
          final index = nextPath++;
          if (index >= allPaths.length) return;
          final path = allPaths[index];
          if (deferredLocalPaths.contains(path)) continue;
          progress('sync-file $completed/${allPaths.length}', path);
          try {
            // Android drops sockets mid-request (power save, network switch);
            // one blip must not abort a multi-minute run.
            final result = await _retryTransient(
              () => _syncPath(
                vault: vault,
                path: localEntries[path]?.path ?? path,
                localStat: localEntries[path],
                remoteFile: remote[path],
                previous: cursors[path],
                stateRecovered: stateRecovered,
                initialMode: initialMode,
                unresolvedConflict: unresolved[path],
                possibleRename: renameDetection.protectedLocalDeletions
                    .contains(path),
                allowLocalDeletes: allowLocalDeletes,
                archive: archiveSnapshot,
              ),
            );
            if (result.updateCursor) {
              if (result.cursor == null) {
                if (cursors.remove(path) != null) cursorsDirty = true;
              } else {
                final previousCursor = cursors[path];
                cursors[path] = result.cursor!;
                if (_cursorNeedsPersist(previousCursor, result.cursor!)) {
                  cursorsDirty = true;
                }
              }
            }
            up += result.uploaded;
            down += result.downloaded;
            if (!isDeviceScopedVaultPath(path)) {
              upContent += result.uploaded;
              downContent += result.downloaded;
            } else if (result.downloaded > 0 &&
                path.startsWith('_system/reading/')) {
              downReading = true;
            }
            skip += result.skipped;
            conflict += result.conflicts;
            repaired += result.repaired;
            deletedRemote += result.deletedRemote;
            deletedLocal += result.deletedLocal;
            // "skip / no-change" is the one decision that carries no
            // information: nothing was transferred and nothing was compared
            // beyond fingerprints, and the same trace event already reports the
            // count as `skipped`. Recording it per path is what makes a
            // steady-state run write ~400 KB of JSON inside a single trace line
            // — enough to push sync_trace.jsonl past its own 512 KB trim
            // threshold on every run — and what makes the sync dashboard build
            // one ListTile per note, eagerly, in a Column. Every other reason,
            // including the other `skip` ones like unresolved-conflict, is kept.
            if (result.decision.action != SyncAction.skip ||
                result.decision.reason != 'no-change') {
              decisions.add(result.decision);
            }
            completed++;
            progress('sync-file $completed/${allPaths.length}', path);
            // Time-based, not every-N-files. A checkpoint re-encodes *every*
            // cursor, not just the ones that changed, so triggering it per N
            // files makes a run scale with vault size squared: measured on a
            // 2061-path vault, one checkpoint is 38 ms of blocked isolate on a
            // P30 and the old `% 10` gate fired 206 times — 2.75 s of encoding,
            // and ~110 MB written through SafBridge's single write thread, whose
            // fair lock blocks every concurrent read while it runs.
            //
            // The trade is what a mid-sync process kill costs, and it is small:
            // the cursors it would lose only save the *next* run from
            // re-comparing those paths, not from re-transferring them, and the
            // post-loop save at the end of this method still persists everything
            // on a clean finish.
            if (cursorsDirty &&
                DateTime.now().difference(lastCheckpoint) >=
                    checkpointInterval) {
              final snapshot = Map<String, SyncCursor>.of(cursors);
              final write = checkpointTail.then(
                (_) => _saveSyncState(vault, snapshot, rootEtag: freshRootEtag),
              );
              checkpointTail = write.catchError((_) {});
              await write;
              cursorsDirty = false;
              lastCheckpoint = DateTime.now();
            }
          } catch (error, stack) {
            firstError ??= error;
            firstStack ??= stack;
          }
        }
      }

      // 8 in-flight requests: local I/O behind these is capped lower anyway
      // (SafBridge runs 4 read threads and 1 write thread), so this mainly
      // buys overlap on network latency. Archive bootstrap stays serial.
      await Future.wait(
        List.generate(
          math.min(archiveSnapshot == null ? 8 : 1, allPaths.length),
          (_) => worker(),
        ),
      );
      await checkpointTail;
      if (firstError != null) {
        Error.throwWithStackTrace(firstError!, firstStack!);
      }

      if (cancelled) throw SyncCancelled();
      checkCancellation();

      if (_remoteWrites.isNotEmpty) {
        progress('verify-remote-writes');
        await _refreshWrittenFolders(syncState, freshFolders);
        freshRootEtag = freshFolders[''];
      }
      await _pruneSyncSnapshots(vault.storage);
      progress('save-local-state');
      if (deferredLocalPaths.isNotEmpty) {
        // Re-list and fully scan next time; these cursors do not describe the
        // freshly listed folder, so its etag cannot safely be cached yet.
        freshFolders = null;
        vault.lastFullSyncScan = null;
      }
      // Folder skips are safe only after every listed file has a cursor.
      // Partial checkpoints deliberately omit folders so a retry re-lists.
      await _saveSyncState(
        vault,
        syncState,
        rootEtag: freshRootEtag,
        folders: freshFolders,
      );
      // Housekeeping: hashes every path and lists every history folder
      // (~10 s on a 19.5k-file vault), so not on every 60 s poll.
      // The background worker builds a fresh Vault per run, so the time is
      // also kept in a device-local marker (.tylog never syncs).
      const pruneMarker = '.tylog/revision_prune.stamp';
      var pruned = vault.lastRevisionPrune;
      if (pruned == null) {
        try {
          pruned = (await vault.storage.stat(pruneMarker))?.modified;
        } catch (_) {}
      }
      if (pruned == null ||
          DateTime.now().difference(pruned) > const Duration(hours: 6)) {
        progress('prune-revisions');
        await vault.pruneLocalRevisions(syncState.keys, knownPaths: allPaths);
        vault.lastRevisionPrune = DateTime.now();
        try {
          await vault.storage.writeText(pruneMarker, '');
        } catch (_) {}
      } else {
        vault.lastRevisionPrune = pruned;
      }
      // Only what this pass actually looked at. A save landing mid-pass stays
      // queued for the next one — the same contract the scan cache uses for
      // its own stale set, and the reason both take a snapshot up front rather
      // than clearing wholesale at the end.
      vault.clearPendingSyncWrites(coveredWrites);
      traceEvents.add({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'runId': runId,
        'event': 'completed',
        'stageMillis': stageProfile(),
        'listedFolders': _listedFolders,
        'listedEntries': _listedEntries,
        'propfindMillis': Map.of(_propfindMillis),
        'trigger': trigger,
        'uploaded': up,
        'downloaded': down,
        'skipped': skip,
        'conflicts': conflict,
        'repaired': repaired,
        'renamed': renamed,
        'deletedLocal': deletedLocal,
        'deletedRemote': deletedRemote,
        'remoteCount': remoteCount,
        'decisions': decisions.map((decision) => decision.toJson()).toList(),
      });
      return SyncResult(
        trigger: trigger,
        uploaded: up,
        uploadedContent: upContent,
        downloaded: down,
        downloadedContent: downContent,
        localContentChanged: _localContentChanged,
        downloadedReadingState: downReading,
        skipped: skip,
        conflicts: conflict,
        remoteCount: remoteCount,
        repaired: repaired,
        renamed: renamed,
        deletedLocal: deletedLocal,
        deletedRemote: deletedRemote,
        skippedPaths: _lastWindowsSkipped[vault.storage.syncIdentity] =
            _windowsSkippedPaths.toList()..sort(),
      );
    } catch (error) {
      vault.lastFullSyncScan = null;
      final checkpoint = syncState;
      if (checkpoint != null) {
        try {
          await _saveSyncState(vault, checkpoint, rootEtag: freshRootEtag);
        } catch (checkpointError) {
          traceEvents.add({
            'timestamp': DateTime.now().toUtc().toIso8601String(),
            'runId': runId,
            'event': 'checkpoint-failed',
            'errorType': checkpointError.runtimeType.toString(),
            'errorMessage': _safeErrorMessage(checkpointError),
          });
        }
      }
      traceEvents.add({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'runId': runId,
        'event': error is SyncCancelled ? 'cancelled' : 'failed',
        'stageMillis': stageProfile(),
        'listedFolders': _listedFolders,
        'listedEntries': _listedEntries,
        'propfindMillis': Map.of(_propfindMillis),
        'trigger': trigger,
        'stage': stage,
        'path': ?currentPath,
        'errorType': error.runtimeType.toString(),
        'errorMessage': _safeErrorMessage(error),
        'uploaded': up,
        'downloaded': down,
        'skipped': skip,
        'conflicts': conflict,
        'repaired': repaired,
        'renamed': renamed,
        'deletedLocal': deletedLocal,
        'deletedRemote': deletedRemote,
        'remoteCount': remoteCount,
        'decisions': decisions.map((decision) => decision.toJson()).toList(),
      });
      rethrow;
    } finally {
      if (archiveSnapshot != null) await archiveSnapshot.close();
      await _trace(vault, traceEvents);
      _client.close(force: true);
    }
  }

  Future<void> resolveConflict(
    Vault vault,
    // Reassigned when the record is refreshed against a moved remote.
    // ignore: parameter_assignments
    SyncConflict conflict,
    SyncConflictResolution resolution, {
    String? mergedText,
  }) async {
    try {
      // Self-heal (loadSyncConflicts) may have already deleted this record's
      // snapshot(s) on disk between when the UI loaded it and now — e.g. the
      // dashboard held a stale in-memory copy. There's nothing left to apply
      // in that case; treat it as already resolved instead of crashing on
      // the missing file.
      if (resolution == SyncConflictResolution.keepRemote &&
          conflict.remoteExists &&
          (conflict.remoteSnapshot == null ||
              !await vault.storage.exists(conflict.remoteSnapshot!))) {
        for (final snapshot in [
          conflict.localSnapshot,
          conflict.remoteSnapshot,
          conflict.recordPath,
        ]) {
          if (snapshot != null) await vault.storage.delete(snapshot);
        }
        return;
      }
      // A single-resource Depth:0 probe instead of a whole-tree PROPFIND —
      // resolving one conflict shouldn't cost a full remote crawl.
      //
      // The record's etag is frozen at write time, so on a vault with a live
      // producer it goes stale constantly — and this used to *throw* whenever
      // it had, which made the common case an error the user could do nothing
      // about. The guard is right to exist; refusing to re-decide was the bug.
      // Refresh the record against the live remote, then compare the bytes the
      // user was actually shown: identical means the file was merely
      // re-uploaded and their choice still applies. Genuinely different means
      // they were deciding about something else, and that has to be said.
      var active = conflict;
      final shownRemote = await _conflictRemoteBytes(vault, active);
      var currentRemote = await _probeRemoteFile(active.path);
      var refreshed = false;
      while (_conflictRemoteMoved(active, currentRemote)) {
        // One refresh, not a loop: a file being rewritten faster than we can
        // read it must surface rather than spin.
        if (refreshed || currentRemote == null) {
          throw StateError(NextcloudSync.remoteMovedDuringResolve);
        }
        refreshed = true;
        await _refreshConflictRemote(vault, active, currentRemote, null);
        final reloaded = await _readConflictRecord(vault, active);
        // The record can only be gone if something outside this resolve
        // removed it, which means there is nothing left to apply.
        if (reloaded == null) return;
        active = reloaded;
        if (!listEquals(
          shownRemote,
          await _conflictRemoteBytes(vault, active),
        )) {
          throw StateError(NextcloudSync.remoteMovedDuringResolve);
        }
        currentRemote = await _probeRemoteFile(active.path);
      }
      conflict = active;

      final state = await _loadSyncState(vault);
      final previous = state.cursors[nfcPath(conflict.path)];
      String? remoteEtag;
      String? resolvedHash;
      VaultStorageEntry? resolvedStat;
      if (resolution == SyncConflictResolution.keepRemote) {
        await _snapshotBeforeReplacement(
          vault.storage,
          conflict.path,
          previous: previous,
        );
        if (conflict.remoteExists) {
          final bytes = await vault.storage.readBytes(conflict.remoteSnapshot!);
          resolvedHash = sha256.convert(bytes).toString();
          _requireLocalReplacementAllowed(conflict.path);
          await vault.storage.writeBytes(conflict.path, bytes);
          remoteEtag = currentRemote?.etag;
        } else {
          await vault.storage.delete(conflict.path);
        }
      } else {
        if (resolution == SyncConflictResolution.merge) {
          if (mergedText == null || mergedText.trim().isEmpty) {
            throw ArgumentError('Merged text cannot be empty');
          }
          await _snapshotBeforeReplacement(
            vault.storage,
            conflict.path,
            previous: previous,
          );
          await vault.storage.writeText(conflict.path, mergedText);
        }
        if (await vault.storage.exists(conflict.path)) {
          resolvedStat = await vault.storage.stat(conflict.path);
          resolvedHash = await vault.storage.hash(conflict.path);
          remoteEtag = await _uploadStorage(
            conflict.path,
            vault.storage,
            localHash: resolvedHash,
            remote: currentRemote,
          );
        } else if (currentRemote != null) {
          await _deleteRemote(conflict.path, currentRemote.etag);
        }
      }

      final localExists = await vault.storage.exists(conflict.path);
      final remoteExists = resolution == SyncConflictResolution.keepRemote
          ? conflict.remoteExists
          : localExists;
      if (localExists && remoteExists) {
        final local = resolvedStat ?? await vault.storage.stat(conflict.path);
        state.cursors[nfcPath(conflict.path)] = SyncCursor(
          remoteConfirmed: resolution == SyncConflictResolution.keepRemote,
          localSize: local?.size,
          localMillis: local?.modified?.millisecondsSinceEpoch,
          remoteMillis: currentRemote?.modified.millisecondsSinceEpoch,
          // Certify the transferred version, even if autosave has since landed.
          localSha256: resolvedHash,
          uploadedSha256: resolution == SyncConflictResolution.keepRemote
              ? previous?.uploadedSha256
              : resolvedHash,
          remoteEtag: NextcloudSync._normEtag(
            remoteEtag ?? currentRemote?.etag,
          ),
        );
      } else {
        state.cursors.remove(nfcPath(conflict.path));
      }
      await _saveSyncState(vault, state.cursors, rootEtag: state.rootEtag);
      for (final snapshot in [
        conflict.localSnapshot,
        conflict.remoteSnapshot,
        conflict.recordPath,
      ]) {
        if (snapshot != null) await vault.storage.delete(snapshot);
      }
    } finally {
      _client.close(force: true);
    }
  }
}

bool _validSyncCursor(Map<String, Object?> json) =>
    (json['remoteConfirmed'] == null || json['remoteConfirmed'] is bool) &&
    (json['recordedAt'] == null || json['recordedAt'] is num) &&
    (json['localMillis'] == null || json['localMillis'] is num) &&
    (json['localSize'] == null || json['localSize'] is num) &&
    (json['remoteMillis'] == null || json['remoteMillis'] is num) &&
    (json['localSha256'] == null || json['localSha256'] is String) &&
    (json['uploadedSha256'] == null || json['uploadedSha256'] is String) &&
    (json['remoteEtag'] == null || json['remoteEtag'] is String);

/// Whether a rebuilt cursor differs from the previous one in a way that
/// actually matters for a future sync decision — i.e. worth a checkpoint
/// write. Deliberately excludes `remoteMillis`: it's derived from the
/// server's `getlastmodified` header, which round-trips through the
/// second-precision HTTP-date format and so drifts by sub-second amounts on
/// every real listing even when nothing changed. `remoteEtag` is the
/// authoritative "did the remote change" signal whenever the server
/// provides one (the common case); comparing raw millis here would mark
/// nearly every steady-state file dirty on every run, defeating the point.
bool _cursorNeedsPersist(SyncCursor? previous, SyncCursor next) =>
    previous == null ||
    previous.recordedAt != next.recordedAt ||
    previous.localMillis != next.localMillis ||
    previous.localSize != next.localSize ||
    previous.localSha256 != next.localSha256 ||
    previous.uploadedSha256 != next.uploadedSha256 ||
    previous.remoteEtag != next.remoteEtag ||
    previous.remoteConfirmed != next.remoteConfirmed;

/// A benign abort: the user started editing the file mid-sync, so the sync
/// backs off instead of replacing local content. Callers should re-queue,
/// not surface an error.
class SyncDeferred implements Exception {
  const SyncDeferred();

  @override
  String toString() => 'Local edit started during sync; retry after autosave';
}

String _safeErrorMessage(Object error) => switch (error) {
  SyncDeferred() => error.toString(),
  HttpException() => error.message,
  FileSystemException() => error.message,
  FormatException() => error.message,
  SocketException() => error.message,
  StateError() => error.message.toString(),
  _ => error.runtimeType.toString(),
};

bool _protectFromEmpty(String path) =>
    path.endsWith('.typ') || path == '_system/bibliography.yml';

Future<String> _sha256(File file) async =>
    (await sha256.bind(file.openRead()).first).toString();

/// Parses a PROPFIND body into remote-file entries. Top-level
/// and dependent only on plain data so it can run inside compute().
({
  Map<String, _RemoteFile> files,
  String? rootEtag,
  Map<String, String?> folders,
})
_parsePropfindBody(
  ({String body, String rootPath, bool includeNonSyncable}) args,
) {
  final files = <String, _RemoteFile>{};
  final folders = <String, String?>{};
  // The root collection's own entry (href ends with '/') is included in a
  // Depth:infinity response alongside every file; its etag changes
  // whenever anything beneath it changes, which is what makes the
  // no-change shortcut in sync() safe to rely on.
  String? rootEtag;
  for (final match in RegExp(
    r'<[^:>]*:?response[^>]*>(.*?)</[^:>]*:?response>',
    dotAll: true,
  ).allMatches(args.body)) {
    final block = match.group(1)!;
    try {
      final hrefValue = _xmlValue(block, 'href');
      if (hrefValue == null) {
        throw const FormatException('missing href');
      }
      final href = Uri.decodeComponent(hrefValue);
      if (href.endsWith('/') ||
          RegExp(r'<[^:>]*:?collection\b').hasMatch(block)) {
        final folder = _isRootHrefFor(href, args.rootPath)
            ? ''
            : _relativeRemotePathFor(href, args.rootPath);
        if (folder != null) {
          folders[folder.endsWith('/') || folder.isEmpty
              ? folder
              : '$folder/'] = NextcloudSync._normEtag(
            _xmlValue(block, 'getetag'),
          );
        }
        if (rootEtag == null && _isRootHrefFor(href, args.rootPath)) {
          rootEtag = _xmlValue(block, 'getetag');
        }
        continue;
      }
      final modifiedValue = _xmlValue(block, 'getlastmodified');
      if (modifiedValue == null) {
        throw const FormatException('missing getlastmodified');
      }
      final path = _relativeRemotePathFor(href, args.rootPath);
      if (path == null) {
        throw const FormatException('path is outside configured folder');
      }
      final lengthValue = _xmlValue(block, 'getcontentlength');
      final length = lengthValue == null ? null : int.tryParse(lengthValue);
      if (lengthValue != null && length == null) {
        throw const FormatException('invalid getcontentlength');
      }
      final syncInternal =
          isSyncInternalPath(path) || !isSyncableVaultPath(path);
      if (args.includeNonSyncable || !syncInternal) {
        final checksum = _xmlSha256Info(block);
        if (files.containsKey(path)) {
          throw const FormatException('remote paths have the same NFC name');
        }
        files[path] = _RemoteFile(
          modified: HttpDate.parse(modifiedValue),
          etag: _xmlValue(block, 'getetag'),
          length: length,
          sha256: checksum?.hash,
          sha256Lowercase: checksum?.lowercase ?? false,
        );
      }
    } catch (error) {
      if (error is! FormatException && error is! HttpException) rethrow;
      final message = error is FormatException
          ? error.message
          : (error as HttpException).message;
      throw HttpException('PROPFIND invalid file metadata: $message');
    }
  }
  if (RegExp(r'<(?!/)[^:>]*:?response\b').allMatches(args.body).length !=
      RegExp(r'</[^:>]*:?response\s*>').allMatches(args.body).length) {
    throw const HttpException('PROPFIND incomplete response entries');
  }
  return (files: files, rootEtag: rootEtag, folders: folders);
}

bool _isRootHrefFor(String href, String root) {
  final normalizedRoot = root.endsWith('/')
      ? root.substring(0, root.length - 1)
      : root;
  final normalizedHref = href.endsWith('/')
      ? href.substring(0, href.length - 1)
      : href;
  return normalizedHref.endsWith(normalizedRoot);
}

String? _relativeRemotePathFor(String href, String root) {
  final start = href.indexOf(root);
  if (start < 0) return null;
  final path = href.substring(start + root.length);
  return path.isEmpty ? null : nfcPath(path);
}

String? _xmlValue(String xml, String name) {
  final match = RegExp(
    '<[^:>]*:?$name[^>]*>(.*?)</[^:>]*:?$name>',
    dotAll: true,
  ).firstMatch(xml);
  return match
      ?.group(1)
      ?.replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .trim();
}

/// Parses the `oc:checksums` PROPFIND block, returning both the hash and
/// whether its `sha256:` type prefix was stored in lowercase — Nextcloud
/// Desktop only recognizes the uppercase `SHA256:` type and otherwise refuses
/// to sync the file, which is what files this app PUT before the header case
/// fix look like server-side.
({String hash, bool lowercase})? _xmlSha256Info(String xml) {
  for (final match in RegExp(
    r'<[^:>]*:?checksum[^>]*>\s*([^<]+)\s*</[^:>]*:?checksum>',
    caseSensitive: false,
  ).allMatches(xml)) {
    final value = match.group(1)!.trim();
    if (value.toLowerCase().startsWith('sha256:')) {
      final colon = value.indexOf(':');
      return (
        hash: value.substring(colon + 1).toLowerCase(),
        lowercase: value.substring(0, colon) == 'sha256',
      );
    }
  }
  return null;
}

class _RemoteFile {
  const _RemoteFile({
    required this.modified,
    this.etag,
    this.length,
    this.sha256,
    this.sha256Lowercase = false,
  });

  final DateTime modified;
  final String? etag;
  final int? length;
  final String? sha256;
  final bool sha256Lowercase;
}

@visibleForTesting
class RemoteArchiveSnapshot {
  const RemoteArchiveSnapshot({
    required this.source,
    required this.input,
    required this.files,
  });

  final File source;
  final InputFileStream input;
  final Map<String, ArchiveFile> files;

  bool contains(String path) => files.containsKey(nfcPath(path));

  Uint8List read(String path) {
    final file = files[nfcPath(path)];
    if (file == null) {
      throw FormatException('Archive file is unreadable: $path');
    }
    // Stream-decompress into a transient buffer and free the entry's cache
    // right away. readBytes() left every transferred file decompressed in
    // the heap until close() at the end of the run — 1.6–2.3 GB resident on
    // a large sync (docs/sync-memory-findings.md, suspect 1). Entries share
    // one FileBuffer, so free only the content cache, never closeSync().
    final out = OutputMemoryStream();
    file.writeContent(out, freeMemory: true);
    return out.getBytes();
  }

  Future<void> close() async {
    for (final file in files.values) {
      await file.close();
    }
    await input.close();
    if (await source.exists()) await source.delete();
  }
}

class _RenameDetection {
  const _RenameDetection({
    required this.decisions,
    required this.protectedLocalDeletions,
  });

  final List<SyncDecision> decisions;
  final Set<String> protectedLocalDeletions;
}

class _PathResult {
  const _PathResult({
    required this.decision,
    required this.updateCursor,
    required this.cursor,
    this.uploaded = 0,
    this.downloaded = 0,
    this.skipped = 0,
    this.conflicts = 0,
    this.repaired = 0,
    this.deletedRemote = 0,
    this.deletedLocal = 0,
  });

  final SyncDecision decision;
  final bool updateCursor;
  final SyncCursor? cursor;
  final int uploaded;
  final int downloaded;
  final int skipped;
  final int conflicts;
  final int repaired;
  final int deletedRemote;
  final int deletedLocal;
}

class _DownloadResult {
  const _DownloadResult({required this.protected, this.etag, this.localSha256});

  /// sha256 of the bytes just written, computed while they were already in
  /// hand — saves re-reading the whole file back to build the sync cursor.
  final String? localSha256;

  final bool protected;
  final String? etag;
}

class _RemoteChanged implements Exception {
  const _RemoteChanged();
}

bool isSyncInternalPath(String path) =>
    !isSyncableVaultPath(path) ||
    path.startsWith('.tylog/') ||
    path.startsWith('_index/') ||
    path.contains('.remote-conflict-') ||
    path.endsWith('.tmp') ||
    isSafBackupPath(path);

/// Appends diagnostic events to `.tylog/sync_trace.jsonl`, trimming the file
/// when it grows past half a megabyte.
///
/// Top-level rather than a method on [NextcloudSync] because indexing needs it
/// too, and indexing happens whether or not a cloud is configured — the case
/// where donor health matters most is a device that cannot sync at all.
Future<void> appendVaultTrace(
  Vault vault,
  List<Map<String, Object?>> events,
) async {
  if (events.isEmpty) return;
  const path = '.tylog/sync_trace.jsonl';
  final storage = await deviceLocalStorage(vault.storage);
  var bytes = await storage.exists(path)
      ? await storage.readBytes(path)
      : <int>[];
  if (bytes.length > 512 * 1024) {
    var start = bytes.length - 256 * 1024;
    while (start < bytes.length && bytes[start] != 10) {
      start++;
    }
    bytes = bytes.sublist(start < bytes.length ? start + 1 : bytes.length);
  }
  await storage.writeBytes(path, [
    ...bytes,
    for (final event in events) ...utf8.encode('${jsonEncode(event)}\n'),
  ]);
}

bool isMachineRevisionPath(String path) =>
    path.startsWith('_system/revisions/') && path.endsWith('.json');

/// A path holding a regenerable cache rather than anything a user wrote.
///
/// Index donors are the only such thing inside the sync allowlist. They matter
/// here because the two halves of the donor mechanism disagree by design:
/// `pruneUnusable` deletes a donor this build cannot read, and the sync engine
/// cannot tell that deletion from a user deleting a file. When a schema bump
/// crosses with the publishing device republishing — exactly what happened on
/// the P30 at 15:47 with `_system/index/cli-7e1afd3ac405.json` — the two race
/// and produce a conflict over a cache file, which is nobody's idea of
/// something to review.
///
/// Nothing is lost by taking the remote copy: a donor is derived data, and the
/// worst case is that this device prunes it again on the next scan.
bool isRegenerableCachePath(String path) =>
    path.startsWith('_system/index/') && path.endsWith('.json');

// The leftover predicates and the sweep itself now live in tylog_core, beside
// the maintenance routine that runs them, so the CLI sweeps too. Notes kept
// there: a `.tmp` that outlives its rename is dead weight nothing will ever
// look at again (three were sitting in the live vault, the oldest three weeks
// old, two of them whole articles that never landed), and the forked-lock
// pattern is matched exactly rather than generalised to "anything with (n)" —
// `Report (1).typ` is perfectly ordinary user content and a broader sweep would
// delete notes.

/// This device's own bookkeeping inside the syncable `_system/` tree: reading
/// progress (rewritten on every note open) and the index donor (rewritten
/// after every scan). Both are per-device by path, so uploading one tells us
/// only that *we* wrote it — never that the vault's content moved.
///
/// Worker heartbeats (`_system/workers/<host>.json`) are the same kind: the
/// Mac worker rewrites its file every minute, and counting that as content
/// made every phone poll sync and rescan the whole vault.
bool isDeviceScopedVaultPath(String path) =>
    path.startsWith('_system/reading/') ||
    path.startsWith('_system/workers/') ||
    path.startsWith('${Vault.indexDonorsPath}/');

bool isSyncableVaultPath(String path) => sync_paths.isSyncableVaultPath(path);

bool isNextcloudManagedVault(
  Directory vault, {
  Map<String, String>? environment,
  bool? desktop,
}) {
  if (!(desktop ?? (Platform.isMacOS || Platform.isLinux))) return false;
  final home = (environment ?? Platform.environment)['HOME'];
  if (home == null) return false;
  final path = vault.absolute.path;
  return path == '$home/Nextcloud' ||
      path.startsWith('$home/Nextcloud${Platform.pathSeparator}') ||
      (path.startsWith('$home/Library/CloudStorage${Platform.pathSeparator}') &&
          path
              .substring('$home/Library/CloudStorage/'.length)
              .split(Platform.pathSeparator)
              .first
              .toLowerCase()
              .contains('nextcloud'));
}

class SyncConflict {
  const SyncConflict({
    required this.id,
    required this.path,
    required this.recordPath,
    required this.createdAt,
    required this.localExists,
    required this.remoteExists,
    this.localSnapshot,
    this.remoteSnapshot,
    this.localModified,
    this.remoteModified,
    this.remoteEtag,
  });

  final String id;
  final String path;
  final String recordPath;
  final DateTime createdAt;
  final bool localExists;
  final bool remoteExists;
  final String? localSnapshot;
  final String? remoteSnapshot;
  final DateTime? localModified;
  final DateTime? remoteModified;
  final String? remoteEtag;

  bool get isText => isTextSyncPath(path);
}

/// Whether a path holds text we may reason about line-wise.
bool isTextSyncPath(String path) => const {
  '.typ',
  '.yml',
  '.yaml',
  '.json',
  '.txt',
  '.md',
  '.csv',
}.any(path.toLowerCase().endsWith);

/// Coalesced envelopes keep their first revision's filename. Compare the
/// current revision and its immutable ancestry, never the filename or snapshots.
SyncConflictResolution? revisionEnvelopeWinner({
  required List<int> local,
  required List<int> remote,
}) {
  try {
    Map envelope(List<int> bytes) {
      final value = jsonDecode(utf8.decode(bytes)) as Map;
      final revision = value['revision'] as Map;
      final id = revision['id'];
      if (id is! String || id.isEmpty) throw const FormatException();
      final parent = revision['parentRevisionId'];
      if (parent != null && (parent is! String || parent.isEmpty)) {
        throw const FormatException();
      }
      for (final row in (value['history'] as List? ?? const [])) {
        final id = (row as Map)['id'];
        if (id is! String || id.isEmpty) throw const FormatException();
      }
      return value;
    }

    final left = envelope(local);
    final right = envelope(remote);
    final leftId = left['revision']['id'];
    final rightId = right['revision']['id'];
    if (leftId == rightId) return SyncConflictResolution.keepRemote;
    bool contains(Map value, String id) =>
        value['revision']['parentRevisionId'] == id ||
        (value['history'] as List? ?? const []).any((row) => row['id'] == id);
    final localDescends = contains(left, rightId as String);
    final remoteDescends = contains(right, leftId as String);
    if (localDescends == remoteDescends) return null;
    return localDescends
        ? SyncConflictResolution.keepLocal
        : SyncConflictResolution.keepRemote;
  } catch (_) {
    return null; // Diverged or invalid envelopes still require review.
  }
}

/// Which side to keep when one copy is byte-for-byte the other plus more
/// appended — an append-only edit, where keeping the longer side is lossless
/// by definition. Null when neither extends the other.
///
/// This is most of what a vault with a live producer generates: the A24's
/// `daily/2026-08-19.typ` was remote 184 bytes against local 294, identical up
/// to an appended `== Reading` block, and it still stopped the user for a
/// decision that had only one safe answer.
///
/// Text only. A truncated binary is a prefix of the whole file too, and
/// keeping the longer side there is luck rather than a merge.
SyncConflictResolution? fastForwardWinner({
  required List<int> local,
  required List<int> remote,
  required String path,
}) {
  final template = emptyDailyTemplate(path);
  if (template != null &&
      (local.isEmpty || listEquals(local, utf8.encode(template)))) {
    return SyncConflictResolution.keepRemote;
  }
  // Note IDs hash entity, parent and content; envelopes also carry local
  // timestamps and node metadata, so identical revisions can differ in bytes.
  if (RegExp(r'^_system/revisions/note-[a-f0-9]{64}\.json$').hasMatch(path)) {
    try {
      final id = path.split('/').last.replaceFirst('.json', '');
      final left = jsonDecode(utf8.decode(local)) as Map;
      final right = jsonDecode(utf8.decode(remote)) as Map;
      if (left['revision']['id'] == id && right['revision']['id'] == id) {
        return SyncConflictResolution.keepRemote;
      }
    } catch (_) {
      // Invalid envelopes still require review.
    }
  }
  if (!isTextSyncPath(path)) return null;
  if (local.length == remote.length) return null;
  final shorter = local.length < remote.length ? local : remote;
  final longer = local.length < remote.length ? remote : local;
  for (var i = 0; i < shorter.length; i++) {
    if (shorter[i] != longer[i]) return null;
  }
  return identical(longer, local)
      ? SyncConflictResolution.keepLocal
      : SyncConflictResolution.keepRemote;
}

Future<List<SyncConflict>> loadSyncConflicts(Vault vault) async {
  final conflicts = <SyncConflict>[];
  for (final entry in await vault.storage.list(path: '.tylog/conflicts')) {
    if (entry.isDirectory || !entry.path.endsWith('.json')) continue;
    try {
      final json = (jsonDecode(await vault.storage.readText(entry.path)) as Map)
          .cast<String, Object?>();
      final path = json['path'] as String?;
      if (path != null && !isSyncableVaultPath(path)) {
        await vault.storage.delete(entry.path);
        continue;
      }
      final localSnapshot = json['localSnapshot'] as String?;
      final remoteSnapshot = json['remoteSnapshot'] as String?;
      // A record that says the remote is gone keeps its snapshot as evidence,
      // not as a side to compare. Self-healing on snapshot equality there would
      // delete a real delete-vs-edit conflict without anyone deciding it.
      // Self-heal compares the **live file** against the remote snapshot, not
      // the two frozen snapshots against each other.
      //
      // localSnapshot is frozen when the record is written; the file keeps
      // moving. Comparing the frozen pair answered "were these two copies once
      // equal", which is not the question — and it deleted live conflicts:
      // record written (local A / remote B), user edits to C, a peer uploads A,
      // the remote snapshot refreshes to A, frozen A == frozen A, record gone,
      // while C never reached the server. The right question is whether the
      // file on disk now equals the remote, in which case there is genuinely
      // nothing left to review.
      //
      // A record whose remote is gone keeps its snapshot only as evidence, so
      // it is never a candidate.
      if (json['remoteExists'] != false &&
          path != null &&
          !isMachineRevisionPath(path) &&
          remoteSnapshot != null &&
          await vault.storage.exists(remoteSnapshot) &&
          await vault.storage.exists(path) &&
          sha256.convert(await vault.storage.readBytes(path)) ==
              sha256.convert(await vault.storage.readBytes(remoteSnapshot))) {
        if (localSnapshot != null &&
            await vault.storage.exists(localSnapshot)) {
          await vault.storage.delete(localSnapshot);
        }
        await vault.storage.delete(remoteSnapshot);
        await vault.storage.delete(entry.path);
        continue;
      }
      conflicts.add(conflictFromRecordJson(json, entry.path));
    } catch (_) {
      // A damaged record remains in diagnostics but cannot block every sync.
    }
  }
  conflicts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return conflicts;
}

/// Builds a [SyncConflict] from one record's JSON.
///
/// Shared by the directory scan and by the single-record read, so the two can
/// never drift on which keys they honour — the field sets the three writers
/// emit already differ, and a parser that disagreed with them would be silent.
SyncConflict conflictFromRecordJson(
  Map<String, Object?> json,
  String recordPath,
) => SyncConflict(
  id: json['id']! as String,
  path: json['path']! as String,
  recordPath: recordPath,
  createdAt: DateTime.parse(json['createdAt']! as String),
  localExists: json['localExists']! as bool,
  remoteExists: json['remoteExists']! as bool,
  localSnapshot: json['localSnapshot'] as String?,
  remoteSnapshot: json['remoteSnapshot'] as String?,
  localModified: json['localModified'] == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          (json['localModified'] as num).toInt(),
        ),
  remoteModified: json['remoteModified'] == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          (json['remoteModified'] as num).toInt(),
        ),
  remoteEtag: json['remoteEtag'] as String?,
);

/// Deletes any existing unresolved conflict record (and its snapshots) for
/// [path] so a fresh record replaces it instead of stacking. Conflicts are
/// per-path: only the newest divergence is ever worth the user's review.
Future<void> _discardConflictsForPath(Vault vault, String path) async {
  for (final entry in await vault.storage.list(path: '.tylog/conflicts')) {
    if (entry.isDirectory || !entry.path.endsWith('.json')) continue;
    Map<String, Object?> json;
    try {
      json = (jsonDecode(await vault.storage.readText(entry.path)) as Map)
          .cast<String, Object?>();
    } catch (_) {
      continue;
    }
    final recordPath = json['path'];
    if (recordPath is! String || nfcPath(recordPath) != nfcPath(path)) {
      continue;
    }
    for (final key in const ['localSnapshot', 'remoteSnapshot']) {
      final snapshot = json[key] as String?;
      if (snapshot != null && await vault.storage.exists(snapshot)) {
        await vault.storage.delete(snapshot);
      }
    }
    await vault.storage.delete(entry.path);
  }
}

// ponytail: conflict records are rare, so one in-isolate queue is enough;
// use per-vault locks only if concurrent conflict throughput matters.
Future<void> _conflictWriteTail = Future.value();

Future<T> _serializeConflictWrite<T>(Future<T> Function() write) async {
  final previous = _conflictWriteTail;
  final done = Completer<void>();
  _conflictWriteTail = done.future;
  await previous;
  try {
    return await write();
  } finally {
    done.complete();
  }
}

Future<void> createSyncConflict(
  Vault vault,
  String path, {
  required List<int> localBytes,
  required List<int>? remoteBytes,
}) => _serializeConflictWrite(
  () => _createSyncConflictUnlocked(
    vault,
    path,
    localBytes: localBytes,
    remoteBytes: remoteBytes,
  ),
);

Future<void> _createSyncConflictUnlocked(
  Vault vault,
  String path, {
  required List<int> localBytes,
  required List<int>? remoteBytes,
}) async {
  await _discardConflictsForPath(vault, path);
  final id = sha256
      .convert(utf8.encode('$path:${DateTime.now().microsecondsSinceEpoch}'))
      .toString()
      .substring(0, 20);
  final base = '.tylog/conflicts/$id';
  await vault.storage.writeBytes('$base.local', localBytes);
  if (remoteBytes != null) {
    await vault.storage.writeBytes('$base.remote', remoteBytes);
  }
  await vault.storage.writeText(
    '$base.json',
    jsonEncode({
      'id': id,
      'path': path,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'localExists': true,
      'remoteExists': remoteBytes != null,
      'localSnapshot': '$base.local',
      if (remoteBytes != null) 'remoteSnapshot': '$base.remote',
    }),
  );
}

enum SyncConflictResolution { keepLocal, keepRemote, merge }

enum SyncAction {
  upload,
  download,
  rename,
  deleteLocal,
  deleteRemote,
  skip,
  conflict,
}

class SyncResult {
  const SyncResult({
    required this.trigger,
    required this.uploaded,
    required this.downloaded,
    required this.skipped,
    required this.conflicts,
    required this.remoteCount,
    int? uploadedContent,
    int? downloadedContent,
    this.downloadedReadingState = false,
    this.localContentChanged = false,
    this.repaired = 0,
    this.renamed = 0,
    this.deletedLocal = 0,
    this.deletedRemote = 0,
    this.skippedPaths = const [],
  }) : uploadedContent = uploadedContent ?? uploaded,
       downloadedContent = downloadedContent ?? downloaded;

  final String trigger;
  final int uploaded;

  /// The subset of [uploaded] that was real vault content — every upload that
  /// was not one of this device's own bookkeeping files. See
  /// [isDeviceScopedVaultPath].
  final int uploadedContent;
  final int downloaded;

  /// The subset of [downloaded] that was real vault content. A peer's reading
  /// file or index donor arriving says nothing about the vault's content.
  final int downloadedContent;

  /// A peer's `_system/reading/<device>.json` arrived, so cross-device reading
  /// progress needs reloading — on its own, without a rescan.
  final bool downloadedReadingState;
  final int skipped;
  final int conflicts;
  final int remoteCount;
  final int repaired;
  final int renamed;
  final int deletedLocal;
  final int deletedRemote;
  final List<String> skippedPaths;

  /// Local content written, deleted or renamed by sync, including repairs.
  final bool localContentChanged;

  /// Uploads change no local bytes. Editor saves track their own index revision.
  bool get requiresIndexRefresh =>
      localContentChanged || downloadedContent > 0 || deletedLocal > 0;

  @override
  String toString() =>
      'Sync($trigger): ↑$uploaded ↓$downloaded ↪$renamed =$skipped !$conflicts, remote $remoteCount';
}

class SyncCursor {
  const SyncCursor({
    this.remoteConfirmed = true,
    this.localMillis,
    this.recordedAt,
    this.localSize,
    this.remoteMillis,
    this.localSha256,
    this.uploadedSha256,
    this.remoteEtag,
  });

  // A PUT receipt alone cannot prove deletion after an origin rollback.
  final bool remoteConfirmed;
  final int? localMillis;
  final int? recordedAt;
  final int? localSize;
  final int? remoteMillis;
  final String? localSha256;
  final String? uploadedSha256;
  final String? remoteEtag;

  factory SyncCursor.fromJson(Map<String, Object?> json) => SyncCursor(
    remoteConfirmed: json['remoteConfirmed'] as bool? ?? true,
    recordedAt: (json['recordedAt'] as num?)?.toInt(),
    localMillis: (json['localMillis'] as num?)?.toInt(),
    localSize: (json['localSize'] as num?)?.toInt(),
    remoteMillis: (json['remoteMillis'] as num?)?.toInt(),
    localSha256: json['localSha256'] as String?,
    uploadedSha256:
        json['uploadedSha256'] as String? ?? json['localSha256'] as String?,
    remoteEtag: json['remoteEtag'] as String?,
  );

  Map<String, Object?> toJson() => {
    if (!remoteConfirmed) 'remoteConfirmed': false,
    if (recordedAt != null) 'recordedAt': recordedAt,
    'localMillis': localMillis,
    if (localSize != null) 'localSize': localSize,
    'remoteMillis': remoteMillis,
    if (localSha256 != null) 'localSha256': localSha256,
    if (uploadedSha256 != null) 'uploadedSha256': uploadedSha256,
    if (remoteEtag != null) 'remoteEtag': remoteEtag,
  };
}

class SyncDecision {
  const SyncDecision({
    required this.path,
    required this.action,
    required this.reason,
    this.localMillis,
    this.remoteMillis,
  });

  final String path;
  final SyncAction action;
  final String reason;
  final int? localMillis;
  final int? remoteMillis;

  Map<String, Object?> toJson() => {
    'path': path,
    'action': action.name,
    'reason': reason,
    'localMillis': localMillis,
    'remoteMillis': remoteMillis,
  };
}
