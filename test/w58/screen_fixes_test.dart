// W58.15b: the differences the render compare found against the approved frames.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/database_controller.dart';
import 'package:tylog/table/database_screen.dart';
import 'package:tylog_core/table.dart';

const _reason =
    "This row holds a merged cell: edit the table's source to delete it.";

class _Source implements TableSource, RefusingTableSource {
  String? _refusal;

  @override
  String? get lastRefusal => _refusal;

  @override
  Future<TableData> load() async => TableData(
    title: 'Roster',
    columns: const [
      TableColumn('Name', ColumnType.text),
      TableColumn('Role', ColumnType.text),
    ],
    rows: const [
      ['Team A', 'Team B'],
      ['Mara', 'Engineer'],
      ['Ines', 'Designer'],
      ['Total', '2'],
    ],
    fixedRows: const {0: 'Header', 3: 'Footer'},
    namesRow: 1,
  );

  @override
  Future<SaveResult> save(TableChanges changes) async {
    _refusal = changes.deleted.isEmpty ? null : _reason;
    return changes.deleted.isEmpty ? SaveResult.saved : SaveResult.failed;
  }

  @override
  Future<String?> saveCopy(TableChanges changes) async => null;

  @override
  TableSettings get settings => const TableSettings();

  @override
  Future<void> saveSettings(TableSettings settings) async {}
}

Future<DatabaseController> _mount(
  WidgetTester tester,
  Size size,
  ViewLayout layout,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = DatabaseController(_Source());
  await controller.load();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: DatabaseScreen(
          controller: controller,
          title: 'Roster',
          icon: Icons.table_chart,
          initialLayout: layout,
          onNew: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('the count leaves out header and footer rows', (tester) async {
    await _mount(tester, const Size(400, 800), ViewLayout.cards);
    expect(
      tester.widget<Text>(find.byKey(const Key('database-count'))).data,
      ' · 2',
    );
  });

  testWidgets('header and footer rows are shaded like the names row', (
    tester,
  ) async {
    await _mount(tester, const Size(1280, 800), ViewLayout.table);
    Color? fill(String key) => (tester
                .widget<DecoratedBox>(
                  find
                      .ancestor(
                        of: find.byKey(Key(key)),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration)
        .color;
    final high = Theme.of(
      tester.element(find.byKey(const Key('grid-header-Name'))),
    ).colorScheme.surfaceContainerHigh;
    expect(fill('grid-header-Name'), high);
    expect(fill('grid-cell-0-0'), high);
    expect(fill('grid-cell-3-0'), high);
    expect(fill('grid-cell-2-0'), isNull);
  });

  testWidgets('a refused row delete closes the sheet and says why', (
    tester,
  ) async {
    await _mount(tester, const Size(400, 800), ViewLayout.cards);
    await tester.tap(find.byKey(const Key('record-card-2')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete row'));
    await tester.tap(find.text('Delete row'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete row'), findsNothing);
    expect(find.text(_reason), findsOneWidget);
  });
}
