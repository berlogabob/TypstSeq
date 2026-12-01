import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tylog_core/table.dart';
import 'package:tylog/table/database_controller.dart';

class _Source implements TableSource {
  _Source({TableData? initial}) : _data = initial ?? _initialData();

  TableData _data;
  SaveResult nextResult = SaveResult.saved;
  final saveCalls = <TableChanges>[];
  int loadCalls = 0;
  bool throwOnSave = false;
  Completer<SaveResult>? pendingSave;

  @override
  Future<TableData> load() async {
    loadCalls++;
    return _data;
  }

  @override
  Future<SaveResult> save(TableChanges changes) async {
    saveCalls.add(changes);
    if (throwOnSave) throw StateError('save failed');
    final result = pendingSave == null ? nextResult : await pendingSave!.future;
    if (result == SaveResult.saved) {
      final rows = _data.rows.map(List<String>.of).toList();
      for (final entry in changes.edited.entries) {
        rows[entry.key] = List<String>.of(entry.value);
      }
      _data = TableData(
        title: _data.title,
        columns: _data.columns,
        rows: rows,
        lockedRows: _data.lockedRows,
      );
    }
    return result;
  }

  @override
  Future<String?> saveCopy(TableChanges changes) async => null;

  @override
  TableSettings get settings => const TableSettings();

  @override
  Future<void> saveSettings(TableSettings settings) async {}
}

TableData _initialData({Map<int, String> lockedRows = const {}}) => TableData(
  title: 'People',
  columns: const [
    TableColumn('Name', ColumnType.text),
    TableColumn('Qty', ColumnType.number),
    TableColumn('Status', ColumnType.select),
  ],
  rows: const [
    ['Ann', '10', 'open'],
    ['Bob', '2', 'done'],
    ['Cy', '30', 'open'],
  ],
  lockedRows: lockedRows,
);

void main() {
  group('DatabaseController', () {
    test('loads and notifies listeners', () async {
      final controller = DatabaseController(_Source());
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.load();

      expect(controller.data!.rows, hasLength(3));
      expect(controller.rows, [0, 1, 2]);
      expect(controller.canUndo, isFalse);
      expect(controller.hasConflict, isFalse);
      expect(notifications, greaterThanOrEqualTo(1));
    });

    test('searches, filters, sorts, and groups rows', () async {
      final controller = DatabaseController(_Source());
      await controller.load();
      controller.setSearch('bob');
      expect(controller.rows, [1]);
      controller.setSearch('');
      controller.setView(const DatabaseView(
        id: 'v',
        name: 'V',
        filter: FilterCondition('Status', FilterOp.equals, 'open'),
        sort: [SortKey('Qty', ascending: false)],
      ));
      expect(controller.rows, [2, 0]);
      // Groups keep the order of the view's own sort (Qty, high to low).
      controller.setView(const DatabaseView(
        id: 'g',
        name: 'G',
        group: 'Status',
        sort: [SortKey('Qty', ascending: false)],
      ));
      expect(controller.groups.map((group) => group.name), ['done', 'open']);
      expect(controller.groups.map((group) => group.rows).toList(), [
        [1],
        [2, 0],
      ]);
    });

    test('memoises query computations until inputs or data change', () async {
      final source = _Source();
      final controller = DatabaseController(source);
      await controller.load();
      controller.rows;
      controller.rows;
      expect(controller.queryComputations, 1);
      controller.setSearch('x');
      controller.rows;
      expect(controller.queryComputations, 2);
      controller.setSearch('x');
      controller.rows;
      expect(controller.queryComputations, 2);
      await controller.commitRow(0, ['Ann', '11', 'open']);
      controller.rows;
      expect(controller.queryComputations, 3);
    });

    test('commits edits and skips identical values', () async {
      final source = _Source();
      final controller = DatabaseController(source);
      await controller.load();
      expect(await controller.commitRow(1, ['Bob', '3', 'done']), SaveResult.saved);
      expect(source.saveCalls.single.edited, {1: ['Bob', '3', 'done']});
      expect(controller.data!.rows[1], ['Bob', '3', 'done']);
      expect(controller.canUndo, isTrue);
      expect(await controller.commitRow(1, ['Bob', '3', 'done']), SaveResult.saved);
      expect(source.saveCalls, hasLength(1));
      expect(controller.canUndo, isTrue);
    });

    test('undoes and restores multiple commits in reverse order', () async {
      final source = _Source();
      final controller = DatabaseController(source);
      await controller.load();
      await controller.commitRow(1, ['Bob', '3', 'done']);
      expect(await controller.undo(), SaveResult.saved);
      expect(source.saveCalls[1].edited, {1: ['Bob', '2', 'done']});
      expect(controller.data!.rows[1], ['Bob', '2', 'done']);
      expect(controller.canUndo, isFalse);

      await controller.commitRow(0, ['Ann', '11', 'open']);
      await controller.commitRow(2, ['Cy', '31', 'open']);
      await controller.undo();
      await controller.undo();
      expect(controller.data!.rows, _initialData().rows);
    });

    test('tracks conflicts and reloads source data', () async {
      final source = _Source();
      final controller = DatabaseController(source);
      await controller.load();
      source.nextResult = SaveResult.changedOnDisk;
      expect(await controller.commitRow(0, ['Ann', '11', 'open']), SaveResult.changedOnDisk);
      expect(controller.hasConflict, isTrue);
      expect(controller.data!.rows[0], ['Ann', '10', 'open']);
      expect(controller.canUndo, isFalse);
      controller.clearConflict();
      expect(controller.hasConflict, isFalse);
      source.nextResult = SaveResult.saved;
      await controller.commitRow(1, ['Bob', '3', 'done']);
      source.nextResult = SaveResult.changedOnDisk;
      await controller.reload();
      expect(controller.hasConflict, isFalse);
      expect(source.loadCalls, 2);
      expect(controller.canUndo, isFalse);
    });

    test('handles failed saves and retains undo after failed undo', () async {
      final source = _Source();
      final controller = DatabaseController(source);
      await controller.load();
      source.nextResult = SaveResult.failed;
      expect(await controller.commitRow(0, ['Ann', '11', 'open']), SaveResult.failed);
      expect(controller.data!.rows[0], ['Ann', '10', 'open']);
      expect(controller.canUndo, isFalse);
      source.nextResult = SaveResult.saved;
      await controller.commitRow(0, ['Ann', '11', 'open']);
      source.nextResult = SaveResult.failed;
      expect(await controller.undo(), SaveResult.failed);
      expect(controller.canUndo, isTrue);
      source.nextResult = SaveResult.saved;
      source.throwOnSave = true;
      expect(await controller.commitRow(2, ['Cy', '31', 'open']), SaveResult.failed);
    });

    test('guards invalid, locked, and concurrent commits', () async {
      final source = _Source(initial: _initialData(lockedRows: const {2: 'pack'}));
      final controller = DatabaseController(source);
      await controller.load();
      expect(await controller.commitRow(9, ['x', 'x', 'x']), SaveResult.failed);
      expect(await controller.commitRow(0, ['Ann']), SaveResult.failed);
      expect(await controller.commitRow(2, ['Cy', '31', 'open']), SaveResult.readOnly);
      expect(source.saveCalls, isEmpty);

      final pending = Completer<SaveResult>();
      // Hold the first source save open to verify the controller's busy guard.
      source.pendingSave = pending;
      final first = controller.commitRow(0, ['Ann', '11', 'open']);
      expect(controller.busy, isTrue);
      expect(await controller.commitRow(1, ['Bob', '3', 'done']), SaveResult.failed);
      pending.complete(SaveResult.saved);
      expect(await first, SaveResult.saved);
      expect(controller.busy, isFalse);
    });
  });
}
