import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'index_donor.dart';
import 'models.dart';
import 'scanner.dart';
import 'search_index.dart';
import 'storage.dart';
import 'validation.dart';
import 'vault.dart';

/// Everything a vault needs done after its files change, in one place.
///
/// Four processes write this vault — the UI isolate, the worker isolate, the
/// Android background service and the CLI — and each grew its own version of
/// the same routine. That is not a tidiness problem: the most frequent bug
/// shape in this codebase is a fix landing in one of the four and being
/// invisible in the other three. The identity guard that stops a no-op scan
/// rewriting twelve megabytes of gzip lived only in the worker for months; the
/// orphan sweep only in the UI, which is the process *least* likely to be
/// killed mid-write; the donor load only in the app, so the CLI — running on
/// the one machine fast enough to index in seconds — recompiled everything
/// every time and consumed nothing its peers had published.
///
/// So the routine lives here, and the genuine differences are parameters. A
/// stream rather than a future because the order matters and one step must not
/// gate another: the index is published the moment it exists, before validation
/// and the search build, which on a SAF vault read thousands of files and would
/// otherwise keep the Journal empty for minutes after the data was ready.
sealed class VaultMaintenanceEvent {
  const VaultMaintenanceEvent();
}

class MaintenanceProgress extends VaultMaintenanceEvent {
  const MaintenanceProgress(this.complete, this.total);

  final int complete;
  final int total;
}

/// The scan's result, emitted as soon as the index is on disk and donated.
class MaintenanceIndexed extends VaultMaintenanceEvent {
  const MaintenanceIndexed(
    this.index, {
    required this.donorReuse,
    this.donorPublishError,
    this.parsedNotes = 0,
    this.durationMs = 0,
    this.stageMillis = const {},
  });

  final VaultIndex index;
  final int parsedNotes;
  final int durationMs;
  final Map<String, int> stageMillis;

  /// What this scan took from other devices' donors.
  final DonorReuse donorReuse;

  /// Why this device could not share its own index, if it could not.
  final Object? donorPublishError;
}

class MaintenanceValidated extends VaultMaintenanceEvent {
  const MaintenanceValidated(this.report);

  final PkmsValidationReport report;
}

class MaintenanceSearchBuilt extends VaultMaintenanceEvent {
  const MaintenanceSearchBuilt(this.search, {required this.written});

  final PkmsSearchIndex search;

  /// False when the build returned the previous instance unchanged, so nothing
  /// was written. Reported because "we skipped a 12 MB rewrite" and "we failed
  /// to write" look identical from outside otherwise.
  final bool written;
}

class MaintenanceSwept extends VaultMaintenanceEvent {
  const MaintenanceSwept(this.deleted);

  final int deleted;
}

/// Holds the caches that make a repeat pass cheap, so it is created once per
/// process and reused — not per call.
class VaultMaintenance {
  VaultMaintenance(this.storage, {bool? publishDonor})
    : publishDonor = publishDonor ?? !(Platform.isAndroid || Platform.isIOS);

  final bool publishDonor;
  final stageMillis = <String, int>{};
  Map<String, VaultStorageEntry>? _lastEntries;
  int? _lastFullScanStartedAt;
  static const fullScanInterval = Duration(minutes: 10);
  int parsedNotes = 0;
  int durationMs = 0;
  bool rebuildSearch = false;

  final VaultStorage storage;

  late final IndexDonorStore donors = IndexDonorStore(storage);

  /// The index this instance built last: byte-equivalent to what is on disk, so
  /// the next pass never re-reads and re-decodes it.
  VaultIndex? _lastBuiltIndex;

  /// sha256 of the last index bytes written, so a pass that re-derives
  /// identical bytes skips the multi-megabyte rewrite.
  String? _lastIndexDigest;

  /// The search index this instance built last, so a warm pass skips the
  /// gzip-decode/jsonDecode round trip through disk.
  PkmsSearchIndex? _lastSearch;

  /// When this instance last swept, so a long-lived process does not walk the
  /// whole vault on every incremental refresh.
  DateTime? _lastSweep;

  /// How often the sweep is worth running. Not a guess: a `.tmp` is only
  /// removable once it is [orphanTempGrace] old, so a second sweep inside that
  /// window cannot find anything the first one left. It costs a full recursive
  /// listing — 22 s on an A24 without the SAF listing cache — and the worker
  /// refreshes many times an hour.
  static const sweepInterval = orphanTempGrace;

  /// What the last donor load actually reused, for the status line.
  DonorReuse get donorReuse => donors.lastReuse;

  /// Why the last donor publish failed, or null if it succeeded.
  Object? get donorPublishError => donors.lastPublishError;

  VaultIndex? get lastBuiltIndex => _lastBuiltIndex;

  /// Scan and write the local index. Consumers reuse donors younger than 24 h;
  /// publishers accept donors up to 14 days old and share their own shard.
  Future<VaultIndex> buildIndex({
    List<VaultStorageEntry>? entries,
    Set<String>? changedPaths,
    int? scanStartedAt,
    TypstInspector? inspector,
    bool force = false,
    String? deviceId,
    Set<String> stale = const {},
    Set<String>? hashStale,
    void Function(int complete, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final scanStarted = scanStartedAt ?? DateTime.now().microsecondsSinceEpoch;
    final timer = Stopwatch()..start();
    stageMillis
      ..clear()
      ..addAll({'encode-index': 0, 'write-index': 0});
    final stageWatch = Stopwatch()..start();
    void stage(String key) {
      stageMillis[key] = stageWatch.elapsedMilliseconds;
      stageWatch.reset();
    }

    final incremental =
        entries == null &&
        !force &&
        changedPaths != null &&
        _lastBuiltIndex?.version == kVaultIndexVersion &&
        _lastBuiltIndex?.queryVersion == kVaultQueryVersion &&
        _lastEntries != null &&
        _lastFullScanStartedAt != null &&
        scanStarted - _lastFullScanStartedAt! <
            fullScanInterval.inMicroseconds &&
        changedPaths.every(isIndexedNotePath) &&
        stale.every(isIndexedNotePath);
    final paths = {...?changedPaths, ...stale};
    if (incremental) {
      // Always discover persistent writes from other processes too.
      final markers = await storage.list(path: indexDirtyPath);
      for (final marker in markers) {
        if (marker.isDirectory) continue;
        final value = jsonDecode(await storage.readText(marker.path));
        paths.add(value is String ? value : value['path'] as String);
      }
      final updated = Map<String, VaultStorageEntry>.of(_lastEntries!);
      updated.removeWhere((path, _) => path.startsWith('$indexDirtyPath/'));
      for (final path in paths) {
        final entry = await storage.stat(path);
        if (entry == null) {
          updated.remove(path);
        } else {
          updated[path] = entry;
        }
      }
      for (final marker in markers) {
        updated[marker.path] = marker;
      }
      entries = updated.values.toList();
    } else {
      entries ??= await storage.list(recursive: true);
    }
    stage('list-stat');
    final dirtyMarkers = <String, String>{};
    final committedMarkers = <String>[];
    for (final entry in entries) {
      if (!entry.isDirectory && entry.path.startsWith('$indexDirtyPath/')) {
        final marker = jsonDecode(await storage.readText(entry.path));
        dirtyMarkers[entry.path] = marker is String
            ? marker
            : marker['path'] as String;
        if (marker is Map &&
            marker['committedAt'] is int &&
            (marker['committedAt'] as int) < scanStarted) {
          committedMarkers.add(entry.path);
        }
      }
    }
    stage('dirty-markers');
    // Shared compile inputs can alter every note's metadata; donors describe
    // the old inputs too, so neither local nor donated facts are reusable.
    final sharedChanged = {
      ...?changedPaths,
      ...stale,
      ...dirtyMarkers.values,
    }.any((path) => !isIndexedNotePath(path));
    final forceScan = force || sharedChanged;
    final hashStaleNow = {
      ...stale,
      ...paths,
      ...?hashStale,
      ...dirtyMarkers.values,
    };
    final knownHashes = await _syncedHashes(storage, entries, hashStaleNow);
    stage('sync-receipts');
    final staleNow = {...stale, ...hashStaleNow};
    parsedNotes = 0;
    final previous = _lastBuiltIndex ?? await loadVaultIndex(storage);
    stage('load-index');
    // Only *our own* last index says anything about what our donor holds; a
    // peer's donated index does not, so it must not suppress a republish.
    final ownPrevious = previous?.version == kVaultIndexVersion
        ? previous
        : null;
    final donor = await donors.load(
      deviceId,
      maxAge: publishDonor
          ? IndexDonorStore.readableDonorAge
          : IndexDonorStore.freshDonorAge,
    );
    stage('load-donor');
    var reusedNotes = 0;
    var reusedTasks = 0;
    final index = await scanVaultStorage(
      storage,
      entries: entries,
      scanPaths: incremental ? {...paths, ...dirtyMarkers.values} : null,
      stageMillis: stageMillis,
      inspector: inspector,
      previous: previous,
      donor: sharedChanged || (publishDonor && force) ? null : donor,
      knownHashes: knownHashes,
      onParsed: () => parsedNotes++,
      onDonorReused: (tasks) {
        reusedNotes++;
        reusedTasks += tasks;
      },
      force: forceScan,
      stale: staleNow,
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
    stage('scan-total');
    // Skip the *encode*, not just the write: jsonEncode + gzip of the whole
    // index ran unconditionally just to compute a digest to compare against.
    // Comparing note content hashes answers the same question for the price of
    // one pass over a map already in memory. The existence check keeps an
    // externally-deleted `_index/` from being treated as already-written.
    final unchanged =
        !sharedChanged &&
        sameIndexedContent(_lastBuiltIndex, index) &&
        await storage.exists(TylogVaultPaths.index);
    stage('compare-index');
    if (!unchanged) {
      final encoded = encodeVaultIndexBytes(index);
      final digest = sha256.convert(encoded).toString();
      stage('encode-index');
      if (digest != _lastIndexDigest ||
          !await storage.exists(TylogVaultPaths.index)) {
        await storage.writeBytes(TylogVaultPaths.index, encoded);
        _lastIndexDigest = digest;
      }
    }
    stage('write-index');
    for (final marker in committedMarkers) {
      await storage.delete(marker);
    }
    stage('clear-markers');
    _lastBuiltIndex = index;
    rebuildSearch |= sharedChanged;
    _lastEntries = {for (final entry in entries) entry.path: entry};
    if (!incremental) {
      _lastFullScanStartedAt = scanStarted;
    }
    if (publishDonor && deviceId != null && deviceId.isNotEmpty) {
      await donors.publish(
        deviceId,
        index,
        previous: sharedChanged ? null : ownPrevious,
      );
    }
    stage('publish-donor');
    donors.lastReuse = DonorReuse(
      notes: reusedNotes,
      tasks: reusedTasks,
      devices: reusedNotes > 0 ? 1 : 0,
      skipped: donors.lastReuse.skipped,
    );
    durationMs = timer.elapsedMilliseconds;
    return index;
  }

  /// The whole routine: index, validate, search, sweep.
  ///
  /// Every step after the index is opt-out rather than opt-in, so a new context
  /// gets the complete pass by default and has to say what it is dropping. The
  /// four that existed before this each opted *in*, one step at a time, and
  /// between them managed to skip every step at least once.
  ///
  /// [extraProblems] is for validation this package cannot do — task recurrence
  /// rules are parsed with `rrule`, which lives in the app layer — and for a
  /// context reporting its own degradations (a dead Typst engine) through the
  /// same list.
  Stream<VaultMaintenanceEvent> run({
    TypstInspector? inspector,
    bool force = false,
    String? deviceId,
    Set<String> stale = const {},
    Set<String>? hashStale,
    Set<String>? changedPaths,
    bool Function()? isCancelled,
    bool validate = true,
    bool buildSearch = true,
    bool sweep = true,
    List<PkmsProblem> Function(VaultIndex index)? extraProblems,
  }) {
    final out = StreamController<VaultMaintenanceEvent>();
    out.onListen = () async {
      try {
        final scanStarted = DateTime.now().microsecondsSinceEpoch;
        final timer = Stopwatch()..start();
        final index = await buildIndex(
          changedPaths: changedPaths,
          scanStartedAt: scanStarted,
          inspector: inspector,
          force: force,
          deviceId: deviceId,
          stale: stale,
          hashStale: hashStale,
          onProgress: (complete, total) {
            if (!out.isClosed) out.add(MaintenanceProgress(complete, total));
          },
          isCancelled: isCancelled,
        );
        final entries = _lastEntries!.values.toList();
        out.add(
          MaintenanceIndexed(
            index,
            stageMillis: stageMillis,
            donorReuse: donorReuse,
            parsedNotes: parsedNotes,
            durationMs: timer.elapsedMilliseconds,
            donorPublishError: donorPublishError,
          ),
        );
        if (isCancelled?.call() ?? false) throw const IndexBuildCancelled();

        final stageWatch = Stopwatch()..start();
        void stage(String key) {
          stageMillis[key] = stageWatch.elapsedMilliseconds;
          stageWatch.reset();
        }

        if (validate) {
          final report = await validatePkmsStorage(
            storage,
            index,
            entries: entries,
            isCancelled: isCancelled,
          );
          if (isCancelled?.call() ?? false) throw const IndexBuildCancelled();
          report.problems.addAll(extraProblems?.call(index) ?? const []);
          report.problems.addAll(donorProblems(index));
          stage('validate');
          out.add(MaintenanceValidated(report));
        }

        if (buildSearch) {
          final cached =
              _lastSearch ??
              await PkmsSearchIndex.loadStorage(
                storage,
                TylogVaultPaths.searchIndex,
              );
          stage('load-search');
          final search = await PkmsSearchIndex.buildStorage(
            storage,
            index,
            previous: rebuildSearch ? null : cached,
            isCancelled: isCancelled,
          );
          if (isCancelled?.call() ?? false) throw const IndexBuildCancelled();
          // buildStorage returns the *same instance* when every note hit the
          // cache and the key set is unchanged, so identity is an exact
          // "nothing to write" test. Without it a no-op pass re-encoded ~43 MB
          // of JSON and rewrote ~12 MB of gzip for a file byte-identical to the
          // one already there.
          stage('build-search');
          final written = !identical(search, cached);
          if (written) {
            await search.saveStorage(storage, TylogVaultPaths.searchIndex);
          }
          if (isCancelled?.call() ?? false) throw const IndexBuildCancelled();
          stage('write-search');
          _lastSearch = search;
          rebuildSearch = false;
          out.add(MaintenanceSearchBuilt(search, written: written));
        }

        if (isCancelled?.call() ?? false) throw const IndexBuildCancelled();
        final lastSweep = _lastSweep;
        if (sweep &&
            (lastSweep == null ||
                DateTime.now().difference(lastSweep) >= sweepInterval)) {
          _lastSweep = DateTime.now();
          out.add(
            MaintenanceSwept(
              await sweepVaultLeftovers(storage, entries: entries),
            ),
          );
          if (isCancelled?.call() ?? false) throw const IndexBuildCancelled();
        }
        stage('sweep');
      } catch (error, stack) {
        out.addError(error, stack);
      } finally {
        await out.close();
      }
    };
    return out.stream;
  }

  /// Problems about the donor mechanism itself — the channel by which one
  /// device saves every other device a full recompile.
  List<PkmsProblem> donorProblems(VaultIndex index) {
    final problems = <PkmsProblem>[];
    final publishError = donorPublishError;
    if (publishError != null) {
      problems.add(
        PkmsProblem(
          code: 'donor-publish-failed',
          severity: PkmsSeverity.warning,
          subject: TylogVaultPaths.indexDonors,
          message:
              'This device could not share its index with your other devices, '
              'so they will each rebuild it from scratch.',
          fix:
              'Usually a full disk or a vault folder this app cannot write to. '
              'Check free space and the folder permission.',
          detail: '$publishError',
        ),
      );
    }
    final reuse = donorReuse;
    // Only when *nothing* was usable. A fleet mid-upgrade always has some
    // skipped donors while peers catch up, and that is a healthy, self-healing
    // state — raising it every scan for a week would be noise, and validation's
    // summary puts warnings in the status line.
    if (reuse.skipped > 0 && reuse.devices == 0) {
      problems.add(
        PkmsProblem(
          code: 'donor-skipped',
          severity: PkmsSeverity.info,
          subject: TylogVaultPaths.indexDonors,
          message:
              'None of your other devices shared a usable index, so this one '
              'rebuilt everything itself.',
          fix:
              'Normal right after an update — it clears once the other devices '
              'reindex. Persisting means their format never caught up.',
          detail: 'skipped ${reuse.skipped} donor(s)',
        ),
      );
    }
    return problems;
  }
}

/// The saved index, or null if there is none or it cannot be decoded.
Future<VaultIndex?> loadVaultIndex(VaultStorage storage) async {
  if (!await storage.exists(TylogVaultPaths.index)) return null;
  try {
    return decodeVaultIndexBytes(
      await storage.readBytes(TylogVaultPaths.index),
    );
  } catch (_) {
    return null;
  }
}

// ── Leftovers ────────────────────────────────────────────────────────────────

/// Deletes what interrupted writes and SAF rename collisions leave behind:
/// `.backup` orphans, forked vault locks, and `.tmp` files old enough to prove
/// no write is still using them.
///
/// Returns how many it removed. Every item is attempted on its own — one locked
/// file used to abort the whole pass through a single `catch (_)` around the
/// loop, so an unlucky third file out of 11,610 meant nothing after it was ever
/// swept, silently, on every open forever.
Future<int> sweepVaultLeftovers(
  VaultStorage storage, {
  List<VaultStorageEntry>? entries,
}) async {
  final tempCutoff = DateTime.now().subtract(orphanTempGrace);
  var deleted = 0;
  List<VaultStorageEntry> items;
  try {
    items = entries ?? await storage.list(recursive: true);
  } catch (_) {
    return 0;
  }
  for (final item in items) {
    if (item.isDirectory) continue;
    final backup =
        isSafBackupPath(item.path) || isForkedVaultLockPath(item.path);
    // An unknown mtime is never old enough.
    final modified = item.modified;
    final staleTemp =
        isOrphanedTempPath(item.path) &&
        modified != null &&
        modified.isBefore(tempCutoff);
    if (!backup && !staleTemp) continue;
    try {
      final copy = _safWriteCopy.firstMatch(item.path);
      if (copy != null &&
          !await storage.exists(
            item.path.substring(0, copy.start) +
                copy.group(1)! +
                copy.group(2)!,
          )) {
        continue; // The scanner must recover this copy first.
      }
      await storage.delete(item.path);
      deleted++;
    } catch (_) {
      // This one is in use or gone; the rest of the sweep still runs.
    }
  }
  return deleted;
}

/// Orphan of an interrupted SAF atomic replace: `.<name>.tylog-<nanos>.backup`.
bool isSafBackupPath(String path) {
  final name = path.split('/').last;
  return name.startsWith('.') &&
      name.endsWith('.backup') &&
      name.contains('.tylog-');
}

/// A temp file from an interrupted atomic write: `<name>.<nanos>.tmp`.
bool isOrphanedTempPath(String path) =>
    _orphanTempPattern.hasMatch(path.split('/').last);

final _safWriteCopy = RegExp(r'(^|/)\.(.+)\.tylog-\d+\.(tmp|backup)$');

final RegExp _orphanTempPattern = RegExp(r'\.(?:tylog-)?\d+\.tmp$');

/// How long a `.tmp` must sit untouched before the sweep will remove it. The
/// background service is a separate process writing the same vault, so a temp
/// file created seconds ago may be an atomic write still in flight.
const orphanTempGrace = Duration(hours: 1);

/// A vault lock forked by a SAF rename collision: `.tylog/vault (1).lock`.
bool isForkedVaultLockPath(String path) => _forkedVaultLock.hasMatch(path);

final RegExp _forkedVaultLock = RegExp(r'^\.tylog/vault \(\d+\)\.lock$');

/// Device-local sync receipts are usable only while the listing still matches.
Future<Map<String, String>> _syncedHashes(
  VaultStorage storage,
  List<VaultStorageEntry>? entries,
  Set<String> stale,
) async {
  if (entries == null) return const {};
  try {
    const receiptPath = '.tylog/sync_state.json';
    final state = jsonDecode(await storage.readText(receiptPath));
    if (state is! Map || state['schema'] != 2 || state['cursors'] is! Map) {
      return const {};
    }
    final cursors = state['cursors'] as Map;
    final hashes = <String, String>{};
    final validHash = RegExp(r'^[a-f0-9]{64}$');
    for (final entry in entries) {
      if (stale.contains(entry.path) || !entry.path.endsWith('.typ')) {
        continue;
      }
      final cursor = cursors[entry.path];
      if (cursor is! Map || entry.modified == null || entry.size == null) {
        continue;
      }
      // Only this file's receipt can prove its timestamp was already stable.
      final recordedAt = cursor['recordedAt'];
      if (recordedAt is! int ||
          recordedAt - entry.modified!.millisecondsSinceEpoch < 2000) {
        stale.add(entry.path);
        continue;
      }
      final hash = cursor['localSha256'];
      if (hash is String &&
          validHash.hasMatch(hash) &&
          cursor['localMillis'] == entry.modified!.millisecondsSinceEpoch &&
          cursor['localSize'] == entry.size) {
        hashes[entry.path] = hash;
      }
    }
    return hashes;
  } catch (_) {
    return const {};
  }
}
