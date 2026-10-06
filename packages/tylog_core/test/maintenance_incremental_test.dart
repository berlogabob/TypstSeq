import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tylog_core/maintenance.dart';
import 'package:tylog_core/scanner.dart';
import 'package:tylog_core/vault.dart';
import 'package:tylog_core/storage.dart';

class _Storage extends LocalVaultStorage {
  _Storage(super.root);

  int listings = 0;
  final hashes = <String>[];
  final stats = <String>[];
  bool delayReads = false;

  @override
  Future<List<VaultStorageEntry>> list({
    String path = '',
    bool recursive = false,
  }) {
    if (recursive) listings++;
    return super.list(path: path, recursive: recursive);
  }

  @override
  Future<String> hash(String path) {
    hashes.add(path);
    return super.hash(path);
  }

  @override
  Future<VaultStorageEntry?> stat(String path) {
    stats.add(path);
    return super.stat(path);
  }

  @override
  Future<Uint8List> readBytes(String path) async {
    if (delayReads) await Future<void>.delayed(const Duration(milliseconds: 3));
    return super.readBytes(path);
  }
}

class _Inspector implements TypstInspector {
  String title = 'Before';

  @override
  Future<List<TypstMetadataRecord>> inspect(TypstDocumentInput input) async => [
    TypstMetadataRecord(
      label: '<tylog-note>',
      value: {
        'schema': 1,
        'entity': 'note',
        'id': input.path,
        'title': title,
        'kind': 'note',
      },
    ),
  ];
}

void main() {
  late Directory root;
  late _Storage storage;
  late VaultMaintenance maintenance;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('tylog-incremental-');
    storage = _Storage(root);
    maintenance = VaultMaintenance(storage, publishDonor: false);
    for (final name in ['a', 'b', 'c']) {
      await storage.writeText('notes/$name.typ', '= $name\n');
    }
  });
  tearDown(() => root.delete(recursive: true));

  test(
    'sync delta stats only changed paths, merges additions and deletes',
    () async {
      final previous = await maintenance.buildIndex();
      final stamp = (await storage.stat('notes/a.typ'))!.modified!;
      await storage.writeText('notes/a.typ', '= Z\n');
      await File('${root.path}/notes/a.typ').setLastModified(stamp);
      await storage.delete('notes/b.typ');
      await storage.writeText('notes/d.typ', '= d\n');
      // A second process's write is not in sync's delta, but has a durable marker.
      await storage.writeText('notes/e.typ', '= e\n');
      storage.stats.clear();
      storage.hashes.clear();
      var total = 0;
      final next = await maintenance.buildIndex(
        changedPaths: {'notes/a.typ', 'notes/b.typ', 'notes/d.typ'},
        onProgress: (_, count) => total = count,
      );
      expect(storage.listings, 1);
      expect(storage.stats.toSet(), {
        'notes/a.typ',
        'notes/b.typ',
        'notes/d.typ',
        'notes/e.typ',
      });
      expect(
        total,
        3,
        reason: 'only the three surviving affected notes are checked',
      );
      expect(storage.hashes, isNot(contains('notes/c.typ')));
      expect(
        next.notesByPath.keys,
        unorderedEquals([
          'notes/a.typ',
          'notes/c.typ',
          'notes/d.typ',
          'notes/e.typ',
        ]),
      );
      expect(next.notesByPath['a'], isNull);
      expect(
        next.notesByPath['notes/a.typ']!.contentHash,
        isNot(previous.notesByPath['notes/a.typ']!.contentHash),
      );
      expect(
        identical(
          next.notesByPath['notes/c.typ'],
          previous.notesByPath['notes/c.typ'],
        ),
        isTrue,
      );
      expect(maintenance.parsedNotes, 3);
    },
  );

  test(
    'cold, manual and ten-minute audit passes discover unreported files',
    () async {
      final start = DateTime.now().microsecondsSinceEpoch;
      await maintenance.buildIndex(
        changedPaths: {'notes/a.typ'},
        scanStartedAt: start,
      );
      expect(storage.listings, 1, reason: 'a cold pass always lists fully');
      // Raw external writes have no dirty markers and need the audit listing.
      await File(
        '${root.path}/notes/external.typ',
      ).writeAsString('= external\n');
      final warm = await maintenance.buildIndex(
        changedPaths: {},
        scanStartedAt: start + 1,
      );
      expect(warm.notesByPath, isNot(contains('notes/external.typ')));
      expect(storage.listings, 1);
      final audit = await maintenance.buildIndex(
        changedPaths: {},
        scanStartedAt: start + VaultMaintenance.fullScanInterval.inMicroseconds,
      );
      expect(audit.notesByPath, contains('notes/external.typ'));
      expect(storage.listings, 2);
      await File('${root.path}/notes/manual.typ').writeAsString('= manual\n');
      final manual = await maintenance.buildIndex();
      expect(manual.notesByPath, contains('notes/manual.typ'));
      expect(storage.listings, 3);
    },
  );

  test(
    'shared-input changes list fully and invalidate every note query',
    () async {
      final inspector = _Inspector();
      await maintenance.run(inspector: inspector).toList();
      inspector.title = 'After';
      await storage.writeText('_system/helper.typ', '#let value = 2');
      final events = await maintenance
          .run(inspector: inspector, changedPaths: {'_system/helper.typ'})
          .toList();
      expect(storage.listings, 2);
      expect(maintenance.parsedNotes, 3);
      final written = decodeVaultIndexBytes(
        await storage.readBytes(TylogVaultPaths.index),
      );
      expect(written.notes.every((note) => note.title == 'After'), isTrue);
      final search = events.whereType<MaintenanceSearchBuilt>().single.search;
      expect(search.search('After'), hasLength(3));
    },
  );

  test('stage profile covers scan, validation, search and writes', () async {
    storage.delayReads = true;
    final events = await maintenance.run().toList();
    final profile = events.whereType<MaintenanceIndexed>().single.stageMillis;
    expect(
      profile.keys,
      containsAll([
        'list-stat',
        'dirty-markers',
        'sync-receipts',
        'load-index',
        'load-donor',
        'recover-writes',
        'scan-prepare',
        'reuse-checks',
        'parse-notes',
        'support-files',
        'build-links',
        'scan-total',
        'compare-index',
        'encode-index',
        'write-index',
        'clear-markers',
        'publish-donor',
        'validate',
        'load-search',
        'build-search',
        'write-search',
        'sweep',
      ]),
    );
    expect(profile.values.every((value) => value >= 0), isTrue);
    expect(profile['parse-notes'], greaterThan(0));
  });

  test(
    'partial scan rebuilds global backlinks and drops deleted tasks',
    () async {
      await storage.writeText('notes/a.typ', '= a\n#tylog.ref-note("b")[b]\n');
      await storage.writeText(
        'notes/b.typ',
        '#show: tylog.note.with(id: "b", title: "b")\n- #tylog.task(id: "t1", text: "deleted task", status: "todo")\n',
      );
      final first = await scanVaultStorage(storage);
      expect(first.tasks, isNotEmpty);
      await storage.delete('notes/b.typ');
      final next = await scanVaultStorage(
        storage,
        previous: first,
        scanPaths: {'notes/b.typ'},
      );
      expect(next.notesByPath, isNot(contains('notes/b.typ')));
      expect(
        next.tasks.where((task) => task.notePath == 'notes/b.typ'),
        isEmpty,
      );
      expect(next.backlinksByTarget, isNot(contains('notes/b.typ')));
      expect(
        next.problems.where(
          (problem) =>
              problem.code == 'broken-link' && problem.subject == 'notes/a.typ',
        ),
        isNotEmpty,
      );
    },
  );
}
