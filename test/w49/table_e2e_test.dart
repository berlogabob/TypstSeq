import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/csv_table_source.dart';
import 'package:tylog/table/table_screen.dart';
import 'package:tylog_core/src/storage.dart';
import 'package:tylog_core/table.dart';

void main() {
  late Directory root;
  late LocalVaultStorage storage;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('table-e2e-');
    storage = LocalVaultStorage(root);
    await Directory('${root.path}/assets').create();
    await File('test/fixtures/students_fake.csv').copy(
      '${root.path}/assets/students_fake.csv',
    );
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  testWidgets('saves a row edit to the real CSV', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final original = await tester.runAsync(
      () => File('test/fixtures/students_fake.csv').readAsString(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TableScreen(
          source: CsvTableSource(
            storage: storage,
            path: 'assets/students_fake.csv',
          ),
        ),
      ),
    );
    final title = find.byKey(const Key('table-title'));
    for (var i = 0; i < 100 && title.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(title, findsOneWidget);

    await tester.tap(find.byKey(const Key('table-edit-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();
    final status = find.byKey(const Key('row-field-Status'));
    await tester.scrollUntilVisible(
      status,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(
      find.descendant(
        of: status,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DropdownButton || widget is DropdownButtonFormField,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspended').last);
    await tester.pumpAndSettle();
    await tester.pageBack();
    // Wait for the write itself, not just the list reappearing.
    String? saved;
    for (var i = 0; i < 100 && (saved == null || saved == original); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      saved = await tester.runAsync(
        () => File('${root.path}/assets/students_fake.csv').readAsString(),
      );
    }
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    final before = CsvDocument.parse(original!);
    final after = CsvDocument.parse(saved!);
    expect(after.header, before.header);
    expect(after.rows.skip(1), before.rows.skip(1));
    final expectedRow = List<String>.of(before.rows[0]);
    expectedRow[before.header.indexOf('Status')] = 'Suspended';
    expect(after.rows[0], expectedRow);
    const rowOne = '\nTiago,Oliveira Santos,20243557,';
    expect(original, contains(rowOne));
    expect(saved, contains(rowOne));
    expect(
      saved.substring(saved.indexOf(rowOne)),
      original.substring(original.indexOf(rowOne)),
    );
    expect(tester.takeException(), isNull);
  });
}
