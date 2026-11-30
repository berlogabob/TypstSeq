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
      // Row 262 is 'Ana Lopes Fernandes': both words appear in its cells too.
      expect(visibleRows(data, query: 'lopes fernandes'), [3, 12, 262]);
    });

    test('matches accents insensitively', () {
      expect(visibleRows(data, query: 'conceicao'), contains(0));
    });

    test('filters values and combines different columns with AND', () {
      expect(
        visibleRows(
          data,
          filters: {
            'Status': ['Active'],
          },
        ),
        hasLength(126),
      );
      expect(
        visibleRows(
          data,
          filters: {
            'Tags': ['erasmus'],
          },
        ),
        hasLength(65),
      );
      expect(
        visibleRows(
          data,
          filters: {
            'Scholarship holder': ['Yes'],
          },
        ),
        hasLength(37),
      );
      expect(
        visibleRows(
          data,
          filters: {
            'Status': ['Active'],
            'Scholarship holder': ['Yes'],
          },
        ),
        hasLength(15),
      );
      expect(
        visibleRows(
          data,
          filters: {
            'Status': ['Active', 'Graduated', 'Suspended'],
          },
        ),
        hasLength(300),
      );
    });

    test('sorts by typed values and keeps empty values last', () {
      final sorted = visibleRows(
        data,
        sortColumn: 'Average grade',
        ascending: false,
      );
      final grade = data.columns.indexWhere((c) => c.name == 'Average grade');
      // Rows 80, 134 and 136 share the top grade, so check the value, not the index.
      expect(data.rows[sorted.first][grade], '19.5');
      final empties = data.rows.where((row) => row[grade].isEmpty).length;
      expect(empties, greaterThan(0));
      final tail = sorted.sublist(sorted.length - empties);
      expect(tail.every((i) => data.rows[i][grade].isEmpty), isTrue);
      expect(data.rows[sorted[sorted.length - empties - 1]][grade], isNotEmpty);
    });

    test('sorts dates ascending', () {
      final sorted = visibleRows(data, sortColumn: 'Birth date');
      expect(
        data.rows[sorted.first][data.columns.indexWhere(
          (c) => c.name == 'Student number',
        )],
        '20214655',
      );
    });
  });

  group('rowsToTsv', () {
    test('writes header and rows separated by tabs and newlines', () {
      expect(
        rowsToTsv(
          ['Name', 'Age'],
          [
            ['Ada', '36'],
            ['Lin', '24'],
          ],
        ),
        'Name\tAge\nAda\t36\nLin\t24',
      );
    });

    test('quotes cells with tabs, newlines, or quotes and doubles quotes', () {
      expect(
        rowsToTsv(
          ['A', 'B', 'C'],
          [
            ['has\ttab', 'has\nline', 'say "hi"'],
          ],
        ),
        'A\tB\tC\n"has\ttab"\t"has\nline"\t"say ""hi"""',
      );
    });
  });
}
