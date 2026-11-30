import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/table/table_entry.dart';
import 'package:tylog/table/table_screen.dart';
import 'package:tylog/vault_storage.dart';

void main() {
  late Directory root;
  late LocalVaultStorage storage;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('table-entry-');
    storage = LocalVaultStorage(root);
    await Directory('${root.path}/assets').create();
    await File('test/fixtures/students_fake.csv').copy(
      '${root.path}/assets/students_fake.csv',
    );
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('formats a CSV chip with an optional row count', () {
    expect(csvChipLabel('students_fake.csv', 300), 'students_fake.csv · 300 rows');
    expect(csvChipLabel('students_fake.csv', 1), 'students_fake.csv · 1 row');
    expect(csvChipLabel('students_fake.csv', null), 'students_fake.csv');
  });

  test('counts CSV rows and returns null for an unparsable file', () async {
    expect(await csvRowCount(storage, 'assets/students_fake.csv'), 300);
    await storage.writeBytes('assets/unparsable.csv', [0x66, 0x6f, 0x80]);
    expect(await csvRowCount(storage, 'assets/unparsable.csv'), isNull);
  });

  testWidgets('opens a CSV attachment as a table only for CSV files', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final opened = await openTableForAttachment(
                  context,
                  storage,
                  'assets/students_fake.csv',
                );
                expect(opened, isTrue);
              },
              child: const Text('Open CSV'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open CSV'));
    // Real file I/O only completes outside the fake-async zone.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TableScreen), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final opened = await openTableForAttachment(
                  context,
                  storage,
                  'assets/a.pdf',
                );
                expect(opened, isFalse);
              },
              child: const Text('Open PDF'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open PDF'));
    await tester.pumpAndSettle();
    expect(find.byType(TableScreen), findsNothing);
  });
}
