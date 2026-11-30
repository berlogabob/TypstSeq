import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/table_screen.dart';
import 'package:tylog_core/table.dart';

class _TableSource implements TableSource {
  @override
  Future<TableData> load() async => TableData(
    title: 'Test',
    columns: [
      TableColumn('Name', ColumnType.text),
      TableColumn('Status', ColumnType.select, options: ['A', 'B']),
    ],
    rows: [
      ['x', ''],
    ],
  );

  @override
  Future<SaveResult> save(TableChanges changes) async => SaveResult.saved;

  @override
  Future<String?> saveCopy(TableChanges changes) async => null;

  @override
  TableSettings get settings => const TableSettings();

  @override
  Future<void> saveSettings(TableSettings settings) async {}
}

void main() {
  testWidgets('empty select shows hint and accepts a new value', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TableScreen(source: _TableSource(), initialEditing: true),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();

    expect(find.text('Select'), findsOneWidget);
    expect(find.text('New value…'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New value…').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'C',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('C'), findsOneWidget);
  });
}
