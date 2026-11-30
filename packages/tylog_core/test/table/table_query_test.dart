import 'dart:io';

import 'package:test/test.dart';
import 'package:tylog_core/table.dart';

void main() {
  final document = CsvDocument.parse(
    File('../../test/fixtures/students_fake.csv').readAsStringSync(),
  );
  final data = TableData(
    title: 'Students',
    columns: [
      for (var i = 0; i < document.header.length; i++)
        TableColumn(
          document.header[i],
          detectColumnType(document.rows.map((row) => row[i]).toList()),
        ),
    ],
    rows: document.rows,
  );

  group('visibleRows', () {
    test('returns all rows in file order for an empty query', () {
      expect(visibleRows(data), List<int>.generate(300, (i) => i));
    });

    test('matches all query words across a row, case-insensitively', () {
      expect(visibleRows(data, query: 'lopes fernandes'), [3, 12]);
    });

    test('matches accents insensitively', () {
      expect(visibleRows(data, query: 'conceicao'), contains(0));
    });

    test('filters values and combines different columns with AND', () {
      expect(visibleRows(data, filters: {'Status': ['Active']}), hasLength(126));
      expect(visibleRows(data, filters: {'Tags': ['erasmus']}), hasLength(65));
      expect(
        visibleRows(data, filters: {'Scholarship holder': ['Yes']}),
        hasLength(37),
      );
      expect(
        visibleRows(data, filters: {
          'Status': ['Active'],
          'Scholarship holder': ['Yes'],
        }),
        hasLength(15),
      );
      expect(
        visibleRows(data, filters: {
          'Status': ['Active', 'Inactive'],
        }),
        hasLength(300),
      );
    });

    test('sorts by typed values and keeps empty values last', () {
      final sorted = visibleRows(data, sortColumn: 'Average grade', ascending: false);
      expect(sorted.first, 136);
      expect(data.rows[sorted.first][data.columns.indexWhere((c) => c.name == 'Average grade')], '19.5');
      final emptyGrade = data.rows.indexWhere(
        (row) => row[data.columns.indexWhere((c) => c.name == 'Average grade')].isEmpty,
      );
      expect(sorted.last, emptyGrade);
    });

    test('sorts dates ascending', () {
      final sorted = visibleRows(data, sortColumn: 'Birth date');
      expect(
        data.rows[sorted.first][data.columns.indexWhere((c) => c.name == 'Student number')],
        '20214655',
      );
    });
  });

  group('rowsToTsv', () {
    test('writes header and rows separated by tabs and newlines', () {
      expect(rowsToTsv(['Name', 'Age'], [['Ada', '36'], ['Lin', '24']]),
          'Name\tAge\nAda\t36\nLin\t24');
    });

    test('quotes cells with tabs, newlines, or quotes and doubles quotes', () {
      expect(
        rowsToTsv(['A', 'B', 'C'], [['has\ttab', 'has\nline', 'say "hi"']]),
        'A\tB\tC\n"has\ttab"\t"has\nline"\t"say ""hi"""',
      );
    });
  });
}
