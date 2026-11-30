import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/table_screen.dart';
import 'package:tylog_core/table.dart';

class CapabilityTableSource implements TableSource {
  CapabilityTableSource({
    bool canDeleteRows = false,
    bool fixedColumns = true,
    bool titleReadOnly = true,
  }) : _data = TableData(
         title: 'people',
         columns: [
           TableColumn('Title', ColumnType.text, readOnly: titleReadOnly),
           const TableColumn('email', ColumnType.text),
         ],
         rows: [
           ['Ana', 'ana@x.pt'],
           ['Bruno', ''],
         ],
         canDeleteRows: canDeleteRows,
         fixedColumns: fixedColumns,
       );

  final TableData _data;
  final saveCalls = <TableChanges>[];

  @override
  Future<TableData> load() async => _data;

  @override
  Future<SaveResult> save(TableChanges changes) async {
    saveCalls.add(changes);
    return SaveResult.saved;
  }

  @override
  Future<String?> saveCopy(TableChanges changes) async => null;

  @override
  TableSettings get settings => const TableSettings();

  @override
  Future<void> saveSettings(TableSettings settings) async {}
}

void main() {
  Future<void> showTable(
    WidgetTester tester,
    CapabilityTableSource source,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(home: TableScreen(source: source, initialEditing: true)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openColumnMenu(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(const Key('table-columns')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }

  testWidgets('table capabilities control row and column actions', (
    tester,
  ) async {
    final source = CapabilityTableSource();
    await showTable(tester, source);

    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Delete row'), findsNothing);
    expect(find.text('Ana'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.controller?.text == 'Ana',
      ),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.controller?.text == 'ana@x.pt',
      ),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openColumnMenu(tester, 'email');
    expect(find.text('Rename column'), findsNothing);
    expect(find.text('Add column'), findsNothing);
    expect(find.text('Delete column'), findsNothing);
    // Close the column sheet the way a user does: tap the scrim above it.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add row'));
    await tester.pumpAndSettle();
    final titleField = find.descendant(
      of: find.byKey(const Key('row-field-Title')),
      matching: find.byType(TextField),
    );
    expect(titleField, findsOneWidget);
    await tester.enterText(titleField, 'Carla');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(source.saveCalls, hasLength(1));
    expect(source.saveCalls.single.added, [
      ['Carla', ''],
    ]);

    final control = CapabilityTableSource(
      canDeleteRows: true,
      fixedColumns: false,
      titleReadOnly: false,
    );
    await showTable(tester, control);
    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Delete row'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openColumnMenu(tester, 'email');
    expect(find.text('Rename column'), findsOneWidget);
  });
}
