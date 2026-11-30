import 'dart:convert';

import 'package:test/test.dart';
import 'package:tylog_core/table.dart';

void main() {
  group('TableSettings', () {
    test('uses the table settings sidecar path', () {
      expect(TableSettings.sidecarPath('assets/a.csv'), 'assets/a.csv.table.json');
    });

    test('serializes version 1 and round-trips every setting', () {
      final settings = TableSettings(
        types: const {'Name': ColumnType.text, 'Course': ColumnType.select},
        options: const {'Course': ['Math', 'History']},
        listColumns: const ['Name', 'Course'],
        sortColumn: 'Name',
        sortAscending: false,
        filters: const {'Course': ['Math']},
      );

      final json = settings.toJson();
      expect(json['version'], 1);
      final decoded = TableSettings.fromJson(jsonDecode(jsonEncode(json)));
      expect(decoded.types, settings.types);
      expect(decoded.options, settings.options);
      expect(decoded.listColumns, settings.listColumns);
      expect(decoded.sortColumn, settings.sortColumn);
      expect(decoded.sortAscending, settings.sortAscending);
      expect(decoded.filters, settings.filters);
    });

    test('invalid or unsupported JSON produces defaults', () {
      for (final value in [null, 'x', {'version': 99}]) {
        expect(() => TableSettings.fromJson(value), returnsNormally);
        expect(TableSettings.fromJson(value).types, isEmpty);
      }
    });

    test('skips unknown column type names', () {
      final settings = TableSettings.fromJson({
        'version': 1,
        'types': {'Known': 'text', 'Unknown': 'madeUp'},
      });
      expect(settings.types, {'Known': ColumnType.text});
    });
  });

  test('read-only paths are detected', () {
    for (final path in ['articles/x.typ', 'projects/pt/a.csv', 'screenshots/s.typ']) {
      expect(tableReadOnlyPath(path), isTrue, reason: path);
    }
    for (final path in ['assets/a.csv', 'notes/n.typ']) {
      expect(tableReadOnlyPath(path), isFalse, reason: path);
    }
  });

  test('default list columns include the first three text columns and first select', () {
    final columns = [
      const TableColumn('First name', ColumnType.text),
      const TableColumn('Last name', ColumnType.text),
      const TableColumn('Student number', ColumnType.text),
      const TableColumn('Notes', ColumnType.text),
      const TableColumn('Course', ColumnType.select),
      const TableColumn('Status', ColumnType.select),
    ];
    expect(defaultListColumns(columns), [
      'First name',
      'Last name',
      'Student number',
      'Course',
    ]);
  });

  test('empty changes are empty', () {
    expect(const TableChanges().isEmpty, isTrue);
  });
}
