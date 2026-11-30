import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:tylog/table/table_grid.dart';
import 'package:tylog/table/table_screen.dart';

import 'fake_table_source.dart';

void main() {
  void setScreenSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> showGrid(WidgetTester tester) async {
    setScreenSize(tester);
    final data = await FakeTableSource().load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TableGrid(
            data: data,
            order: List.generate(data.rows.length, (index) => index),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows headers and cell values', (tester) async {
    await showGrid(tester);

    expect(find.byKey(const Key('grid-header-Email')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('grid-cell-0-0')),
        matching: find.text('Tiago'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('keeps the header visible while scrolling down', (tester) async {
    await showGrid(tester);

    expect(find.byKey(const Key('grid-cell-0-1')), findsOneWidget);
    await tester.drag(find.byType(TableView), const Offset(0, -3000));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('grid-header-First name')).hitTestable(),
      findsOneWidget,
    );
    expect(find.byKey(const Key('grid-cell-0-1')), findsNothing);
  });

  testWidgets('keeps the first column visible while scrolling right', (
    tester,
  ) async {
    await showGrid(tester);

    expect(find.byKey(const Key('grid-header-Last name')), findsOneWidget);
    await tester.drag(find.byType(TableView), const Offset(-1500, 0));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('grid-header-First name')).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('grid-header-Last name')).hitTestable(),
      findsNothing,
    );
  });

  testWidgets('toggles between list and grid', (tester) async {
    setScreenSize(tester);
    await tester.pumpWidget(
      MaterialApp(home: TableScreen(source: FakeTableSource())),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('table-row-0')), findsOneWidget);
    expect(find.byType(TableGrid), findsNothing);
    await tester.tap(find.byKey(const Key('table-grid-toggle')));
    await tester.pumpAndSettle();
    expect(find.byType(TableGrid), findsOneWidget);
    expect(find.byKey(const Key('table-row-0')), findsNothing);
    await tester.tap(find.byKey(const Key('table-grid-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('table-row-0')), findsOneWidget);
    expect(find.byType(TableGrid), findsNothing);
  });

  testWidgets('initialGrid opens the grid', (tester) async {
    setScreenSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: TableScreen(source: FakeTableSource(), initialGrid: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TableGrid), findsOneWidget);
    expect(find.byKey(const Key('table-row-0')), findsNothing);
  });
}
