import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/table_screen.dart';
import 'package:tylog_core/table.dart';

import 'fake_table_source.dart';

class CountingTableSource extends FakeTableSource {
  int loadCalls = 0;

  @override
  Future<TableData> load() {
    loadCalls++;
    return super.load();
  }
}

void main() {
  late CountingTableSource source;

  Future<void> showTable(WidgetTester tester, {bool editing = true}) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    source = CountingTableSource();
    await tester.pumpWidget(MaterialApp(home: TableScreen(source: source)));
    await tester.pumpAndSettle();
    if (editing) {
      await tester.tap(find.byKey(const Key('table-edit-switch')));
      await tester.pumpAndSettle();
    }
  }

  Future<void> openRow(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();
  }

  Finder firstNameField() => find.descendant(
    of: find.byKey(const Key('row-field-First name')),
    matching: find.byType(TextField),
  );

  Future<void> editFirstName(WidgetTester tester) async {
    await openRow(tester);
    await tester.enterText(firstNameField(), 'Ada');
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  Future<void> openColumnMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('table-grid-toggle')));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('grid-header-First name')));
    await tester.pumpAndSettle();
  }

  testWidgets('adding a row saves all 15 cells', (tester) async {
    await showTable(tester);
    await tester.tap(find.byKey(const Key('table-add-row')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(firstNameField()).controller?.text ?? '',
      '',
    );
    await tester.enterText(firstNameField(), 'Ada');
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(source.saveCalls, hasLength(1));
    expect(source.saveCalls.single.added, [
      ['Ada', '', '', '', '', '', '', '', '', '', '', '', '', '', ''],
    ]);
    expect(source.saveCalls.single.edited, isEmpty);
    expect(source.saveCalls.single.deleted, isEmpty);
  });

  testWidgets('deleting a row requires confirmation and saves its index', (
    tester,
  ) async {
    await showTable(tester);
    await openRow(tester);
    await tester.tap(find.byKey(const Key('row-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this row?'), findsOneWidget);
    expect(source.saveCalls, isEmpty);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(source.saveCalls, hasLength(1));
    expect(source.saveCalls.single.deleted, {0});
    expect(source.saveCalls.single.added, isEmpty);
    expect(source.saveCalls.single.edited, isEmpty);
  });

  testWidgets('a conflict can be saved as a copy', (tester) async {
    await showTable(tester);
    source.changedOnDisk = true;
    await editFirstName(tester);
    expect(find.text('File changed on another device'), findsOneWidget);
    expect(find.text('Reload'), findsOneWidget);
    expect(find.text('Save as copy'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Save as copy'));
    await tester.pumpAndSettle();
    expect(source.saveCopyCalls, hasLength(1));
    expect(source.saveCopyCalls.single.edited[0]!.first, 'Ada');
    expect(find.textContaining('students_fake (conflict)'), findsOneWidget);
  });

  testWidgets('reloading a conflict reloads the source and discards the edit', (
    tester,
  ) async {
    await showTable(tester);
    source.changedOnDisk = true;
    await editFirstName(tester);
    expect(find.text('File changed on another device'), findsOneWidget);
    final loadsBeforeReload = source.loadCalls;
    await tester.tap(find.text('Reload'));
    await tester.pumpAndSettle();
    expect(source.loadCalls, loadsBeforeReload + 1);
    expect(source.saveCopyCalls, isEmpty);
    expect(find.text('Ada'), findsNothing);
    await openRow(tester);
    expect(
      tester.widget<TextField>(firstNameField()).controller!.text,
      'Tiago',
    );
  });

  testWidgets('edit mode column menu renames the header and preserves rows', (
    tester,
  ) async {
    await showTable(tester);
    final data = await source.load();
    await openColumnMenu(tester);
    for (final label in [
      'Rename column',
      'Add column',
      'Delete column',
      'Change type',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Rename column'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Given name');
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    expect(source.saveCalls, hasLength(1));
    final changes = source.saveCalls.single;
    expect(changes.header, [
      'Given name',
      ...data.columns.skip(1).map((column) => column.name),
    ]);
    expect(changes.allRows, data.rows);
  });

  testWidgets('changing a column type saves settings', (tester) async {
    await showTable(tester);
    await openColumnMenu(tester);
    await tester.tap(find.text('Change type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text').last);
    await tester.pumpAndSettle();
    expect(source.saveSettingsCalls, isNotEmpty);
    expect(source.saveSettingsCalls.last.types['First name'], ColumnType.text);
  });

  testWidgets('read mode column menu only offers type and list visibility', (
    tester,
  ) async {
    await showTable(tester, editing: false);
    await openColumnMenu(tester);
    expect(find.text('Change type'), findsOneWidget);
    expect(find.text('Show in list'), findsOneWidget);
    expect(find.text('Rename column'), findsNothing);
    expect(find.text('Add column'), findsNothing);
    expect(find.text('Delete column'), findsNothing);
  });

  testWidgets('initialEditing starts with the edit switch on', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: TableScreen(source: FakeTableSource(), initialEditing: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Switch>(find.byKey(const Key('table-edit-switch'))).value,
      isTrue,
    );
    expect(find.byKey(const Key('table-add-row')), findsOneWidget);
  });
}
