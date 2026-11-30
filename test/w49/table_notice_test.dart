import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/table/table_screen.dart';
import 'package:tylog_core/table.dart';

class _NoticeTableSource implements TableSource {
  @override
  TableSettings get settings => const TableSettings();

  @override
  Future<TableData> load() async => TableData(
    title: 'x',
    columns: [TableColumn('A', ColumnType.text)],
    rows: [<String>['1']],
    readOnly: true,
    notice: 'Not UTF-8: opened read-only',
  );

  @override
  Future<SaveResult> save(TableChanges changes) async => SaveResult.saved;

  @override
  Future<String?> saveCopy(TableChanges changes) async => null;

  @override
  Future<void> saveSettings(TableSettings settings) async {}
}

class _NoNoticeTableSource extends _NoticeTableSource {
  @override
  Future<TableData> load() async => TableData(
    title: 'x',
    columns: [TableColumn('A', ColumnType.text)],
    rows: [<String>['1']],
    readOnly: true,
  );
}

void main() {
  Future<void> showTable(WidgetTester tester, TableSource source) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: TableScreen(source: source)));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the read-only notice under the search toolbar', (
    tester,
  ) async {
    await showTable(tester, _NoticeTableSource());

    final notice = find.byKey(const Key('table-notice'));
    expect(notice, findsOneWidget);
    expect(
      find.descendant(
        of: notice,
        matching: find.text('Not UTF-8: opened read-only'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: notice,
        matching: find.byIcon(Icons.info_outline),
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(notice).dy,
      greaterThan(
        tester.getBottomLeft(find.byKey(const Key('table-search'))).dy,
      ),
    );
  });

  testWidgets('does not show a notice when none is provided', (tester) async {
    await showTable(tester, _NoNoticeTableSource());

    expect(find.byKey(const Key('table-notice')), findsNothing);
  });
}
