import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/table/table_screen.dart';

import 'fake_table_source.dart';

void main() {
  Future<void> showTable(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(home: TableScreen(source: FakeTableSource())),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the title and lazily builds student rows', (tester) async {
    await showTable(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('table-title')),
        matching: find.text('students_fake · 300 rows'),
      ),
      findsOneWidget,
    );
    final first = find.byKey(const Key('table-row-0'));
    expect(
      find.descendant(
        of: first,
        matching: find.text('Tiago Oliveira Conceição'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: first, matching: find.text('20255168 · Game Design')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('table-row-299')), findsNothing);
  });

  testWidgets('search matches words across rows and shows an empty state', (
    tester,
  ) async {
    await showTable(tester);
    await tester.enterText(
      find.byKey(const Key('table-search')),
      'lopes fernandes',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('table-row-3')), findsOneWidget);
    expect(find.byKey(const Key('table-row-12')), findsOneWidget);
    expect(find.byKey(const Key('table-row-0')), findsNothing);
    final rows = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('table-row-'),
    );
    // Row 262 'Ana Lopes Fernandes' matches both words too.
    expect(find.byKey(const Key('table-row-262')), findsOneWidget);
    expect(rows, findsNWidgets(3));

    await tester.enterText(find.byKey(const Key('table-search')), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No rows match'), findsOneWidget);
  });

  testWidgets('filters by status', (tester) async {
    await showTable(tester);
    await tester.tap(find.byKey(const Key('table-filter-Status')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Active').last);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('table-title')),
        matching: find.text('students_fake · 126 of 300 rows'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sorts average grade descending', (tester) async {
    await showTable(tester);
    await tester.tap(find.byKey(const Key('table-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Average grade').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descending').last);
    await tester.pumpAndSettle();

    final rows = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('table-row-'),
    );
    expect(rows, findsWidgets);
    // Rows 80, 134, 136 tie at 19.5; ties keep file order.
    expect(tester.widget(rows.first).key, const Key('table-row-80'));
  });

  testWidgets('long notes do not overflow a row', (tester) async {
    await showTable(tester);
    await tester.enterText(find.byKey(const Key('table-search')), '20269888');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('table-row-7')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
