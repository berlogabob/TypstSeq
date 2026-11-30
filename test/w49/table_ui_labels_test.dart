import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/table_screen.dart';

import 'fake_table_source.dart';

void main() {
  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(home: TableScreen(source: FakeTableSource())),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('toolbar actions have tooltips and Edit is labelled', (
    tester,
  ) async {
    await show(tester);
    expect(find.byTooltip('Columns'), findsOneWidget);
    expect(find.byTooltip('Grid view'), findsOneWidget);
    expect(find.byTooltip('Sort'), findsOneWidget);
    expect(find.byTooltip('Edit'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    await tester.tap(find.byKey(const Key('table-edit-switch')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add row'), findsOneWidget);
  });

  testWidgets('row page: empty value shows dash, edit fields are bordered', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();
    final empty = find.descendant(
      of: find.byKey(const Key('row-field-Last instruction day')),
      matching: find.text('—'),
    );
    await tester.scrollUntilVisible(empty, 300);
    expect(empty, findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table-edit-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.decoration!.border, isA<OutlineInputBorder>());
  });
}
