import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/table_screen.dart';
import 'package:tylog_core/table.dart';

import 'fake_table_source.dart';

void main() {
  late FakeTableSource source;
  String? clipboard;

  Future<void> showTable(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    source = FakeTableSource();
    clipboard = null;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(MaterialApp(home: TableScreen(source: source)));
    await tester.pumpAndSettle();
  }

  Future<void> openFirstRow(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();
  }

  testWidgets('opens all 15 fields in read mode', (tester) async {
    await showTable(tester);
    await openFirstRow(tester);
    expect(find.text('Tiago Oliveira Conceição'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(DropdownButton), findsNothing);

    final data = await source.load();
    expect(data.columns, hasLength(15));
    for (final column in data.columns) {
      final field = find.byKey(Key('row-field-${column.name}'));
      await tester.scrollUntilVisible(field, 300);
      expect(field, findsOneWidget);
    }
  });

  testWidgets('copies a field to the clipboard', (tester) async {
    await showTable(tester);
    await openFirstRow(tester);
    final email = find.byKey(const Key('row-field-Email'));
    await tester.scrollUntilVisible(email, 300);
    await tester.tap(email);
    await tester.pump();
    expect(clipboard, '20255168@fakeiad.pt');
    expect(find.text('Copied'), findsOneWidget);
  });

  testWidgets('navigates between rows with previous disabled initially', (
    tester,
  ) async {
    await showTable(tester);
    await openFirstRow(tester);
    final semantics = tester.ensureSemantics();
    final previous = find.byKey(const Key('row-prev'));
    expect(
      tester
          .getSemantics(previous)
          .getSemanticsData()
          .flagsCollection
          .isEnabled,
      Tristate.isFalse,
    );
    await tester.tap(find.byKey(const Key('row-next')));
    await tester.pumpAndSettle();
    expect(find.text('Tiago Oliveira Santos'), findsOneWidget);
    await tester.tap(previous);
    await tester.pumpAndSettle();
    expect(find.text('Tiago Oliveira Conceição'), findsOneWidget);
    // Must be disposed inside the test body: teardowns run after the handle check.
    semantics.dispose();
  });

  testWidgets('scrolls to display the complete long note', (tester) async {
    await showTable(tester);
    await tester.enterText(find.byKey(const Key('table-search')), '20269888');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table-row-7')));
    await tester.pumpAndSettle();
    final note = (await source.load()).rows[7].last;
    final noteText = find.text(note);
    await tester.scrollUntilVisible(noteText, 300);
    final text = tester.widget<Text>(noteText);
    expect(text.maxLines, isNull);
    expect(text.overflow, isNot(TextOverflow.ellipsis));
    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).last,
    );
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -10000));
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, scrollable.position.maxScrollExtent);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long press copies the row as TSV', (tester) async {
    await showTable(tester);
    final data = await source.load();
    await tester.longPress(find.byKey(const Key('table-row-0')));
    await tester.pump();
    expect(
      clipboard,
      rowsToTsv(data.columns.map((column) => column.name).toList(), [
        data.rows[0],
      ]),
    );
    expect(find.text('Row copied'), findsOneWidget);
  });
}
