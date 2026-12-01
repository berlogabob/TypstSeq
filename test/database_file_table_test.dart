import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/database_controller.dart';
import 'package:tylog/table/database_screen.dart';
import 'package:tylog/table/table_grid.dart';
import 'package:tylog/widgets/ds/app_sheet.dart';
import 'package:tylog_core/table.dart';

class _Source implements TableSource {
  _Source(this.data);
  TableData data;
  SaveResult next = SaveResult.saved;
  String? copyPath = '/copy.csv';
  final saves = <TableChanges>[];
  final copies = <TableChanges>[];
  int loads = 0;

  @override
  Future<TableData> load() async {
    loads++;
    return data;
  }

  @override
  Future<SaveResult> save(TableChanges changes) async {
    saves.add(changes);
    if (next != SaveResult.saved) return next;
    final columns = changes.header == null
        ? data.columns
        : [for (final name in changes.header!) TableColumn(name, ColumnType.text)];
    final rows = data.rows.map(List<String>.of).toList();
    for (final entry in changes.edited.entries) {
      rows[entry.key] = List.of(entry.value);
    }
    for (final row in changes.deleted.toList()..sort((a, b) => b.compareTo(a))) {
      rows.removeAt(row);
    }
    rows.addAll(changes.added.map(List<String>.of));
    data = TableData(
      title: data.title,
      columns: columns,
      rows: changes.allRows ?? rows,
      readOnly: data.readOnly,
      canDeleteRows: data.canDeleteRows,
      fixedColumns: data.fixedColumns,
      lockedRows: data.lockedRows,
    );
    return next;
  }

  @override
  Future<String?> saveCopy(TableChanges changes) async {
    copies.add(changes);
    return copyPath;
  }

  @override
  TableSettings get settings => const TableSettings();
  @override
  Future<void> saveSettings(TableSettings settings) async {}
}

TableData _data({
  bool fixed = false,
  bool readOnly = false,
  bool canDelete = true,
  Map<int, String> locked = const {},
  List<List<String>>? rows,
  List<TableColumn>? columns,
}) => TableData(
  title: 'People',
  columns: columns ?? const [
    TableColumn('Name', ColumnType.text),
    TableColumn('Qty', ColumnType.number),
  ],
  rows: rows ?? const [['Ana', '1'], ['Bo', '2']],
  fixedColumns: fixed,
  readOnly: readOnly,
  canDeleteRows: canDelete,
  lockedRows: locked,
);

Future<({DatabaseController controller, _Source source})> _loaded(TableData data) async {
  final source = _Source(data);
  final controller = DatabaseController(source);
  await controller.load();
  return (controller: controller, source: source);
}

Future<void> _screen(WidgetTester tester, DatabaseController controller, {
  ViewLayout? layout,
  void Function(DatabaseView)? onViewChanged,
  void Function(String)? onCopySaved,
}) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: DatabaseScreen(
    controller: controller,
    title: 'People',
    icon: Icons.people,
    initialLayout: layout,
    onViewChanged: onViewChanged,
    onCopySaved: onCopySaved,
  ))));
}

void main() {
  testWidgets('file peek edits the first column while kind peek keeps it title only', (tester) async {
    final file = await _loaded(_data());
    await _screen(tester, file.controller);
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.text('Name'), findsOneWidget);
    await tester.tap(find.text('Ana').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('property-edit')), 'Ann');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    expect(file.source.saves.single.edited[0]!.first, 'Ann');

    final kind = await _loaded(_data(fixed: true));
    await _screen(tester, kind.controller);
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.text('Name'), findsNothing);
  });

  testWidgets('file table New opens an empty draft and only commits a changed row', (tester) async {
    final state = await _loaded(_data(rows: const []));
    await _screen(tester, state.controller);
    expect(find.text('New'), findsOneWidget);
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    expect(state.source.saves, isEmpty);
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'Cy');
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    expect(state.source.saves.single.added, [['Cy', '']]);
    expect(state.controller.data!.rows, [['Cy', '']]);
  });

  testWidgets('file peek exposes confirmed delete and honors source delete guards', (tester) async {
    final state = await _loaded(_data());
    await _screen(tester, state.controller);
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('record-delete')), findsOneWidget);
    await tester.tap(find.byKey(const Key('record-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete row?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(state.source.saves, isEmpty);

    final noDelete = await _loaded(_data(canDelete: false));
    await _screen(tester, noDelete.controller);
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('record-delete')), findsNothing);
  });

  testWidgets('file More menu offers Columns and not Add field; read-only hides it', (tester) async {
    final state = await _loaded(_data());
    await _screen(tester, state.controller);
    await tester.tap(find.byKey(const Key('database-more')));
    await tester.pumpAndSettle();
    expect(find.text('Columns…'), findsOneWidget);
    expect(find.text('Add field…'), findsNothing);
    final readOnly = await _loaded(_data(readOnly: true));
    await _screen(tester, readOnly.controller);
    await tester.tap(find.byKey(const Key('database-more')));
    await tester.pumpAndSettle();
    expect(find.text('Columns…'), findsNothing);
  });

  testWidgets('column sheet offers rename, add, delete, and type actions', (tester) async {
    final state = await _loaded(_data());
    await _screen(tester, state.controller);
    await tester.tap(find.byKey(const Key('database-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Columns…'));
    await tester.pumpAndSettle();
    expect(find.text('Name'), findsOneWidget);
    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(find.text('Rename column'), findsOneWidget);
    expect(find.text('Add column'), findsOneWidget);
    expect(find.text('Delete column'), findsOneWidget);
    expect(find.text('Change type'), findsOneWidget);
  });

  testWidgets('conflicted file save offers reload, cancel, and optional copy', (tester) async {
    final state = await _loaded(_data());
    state.source.next = SaveResult.changedOnDisk;
    await _screen(tester, state.controller, onCopySaved: (_) {});
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('property-edit')), '3');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    expect(find.text('File changed on another device'), findsOneWidget);
    expect(find.text('Reload'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Save as copy'), findsOneWidget);
  });

  testWidgets('initial table layout shows the grid; default remains cards', (tester) async {
    final table = await _loaded(_data());
    await _screen(tester, table.controller, layout: ViewLayout.table);
    expect(find.byType(TableGrid), findsOneWidget);
    final cards = await _loaded(_data());
    await _screen(tester, cards.controller);
    expect(find.byType(TableGrid), findsNothing);
  });

  testWidgets('Display reports a changed view once and skips unchanged close', (tester) async {
    final state = await _loaded(_data());
    final changes = <DatabaseView>[];
    await _screen(tester, state.controller, onViewChanged: changes.add);
    await tester.tap(find.byKey(const Key('database-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Display…'));
    await tester.pumpAndSettle();
    expect(find.byType(AppSheet), findsOneWidget);
    await tester.tap(find.text('Table'));
    await tester.pumpAndSettle();
    expect(changes, hasLength(1));
    expect(changes.single.layout, ViewLayout.table);
  });
}
