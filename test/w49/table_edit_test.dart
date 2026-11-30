import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/table_screen.dart';

import 'fake_table_source.dart';

void main() {
  late FakeTableSource source;

  Future<void> showTable(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    source = FakeTableSource();
    await tester.pumpWidget(MaterialApp(home: TableScreen(source: source)));
    await tester.pumpAndSettle();
  }

  Future<void> openRow(WidgetTester tester, {bool editing = true}) async {
    if (editing) {
      await tester.tap(find.byKey(const Key('table-edit-switch')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('table-row-0')));
    await tester.pumpAndSettle();
  }

  Future<Finder> field(WidgetTester tester, String name) async {
    final result = find.byKey(Key('row-field-$name'));
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 10000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(result, 300);
    return result;
  }

  Finder dropdown(Finder parent) => find.descendant(
    of: parent,
    matching: find.byWidgetPredicate(
      (widget) => widget is DropdownButton || widget is DropdownButtonFormField,
    ),
  );

  Future<void> changeStatus(WidgetTester tester) async {
    final status = await field(tester, 'Status');
    await tester.tap(dropdown(status));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspended').last);
    await tester.pumpAndSettle();
  }

  Future<void> leaveRow(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets('edit switch off keeps the row read-only', (tester) async {
    await showTable(tester);
    expect(find.byKey(const Key('table-edit-switch')), findsOneWidget);
    await openRow(tester, editing: false);
    expect(find.byType(TextField), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is DropdownButton || w is DropdownButtonFormField,
      ),
      findsNothing,
    );
    expect(find.byType(Checkbox), findsNothing);
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('edit mode shows controls for each column type', (tester) async {
    await showTable(tester);
    final data = await source.load();
    await openRow(tester);

    final course = await field(tester, 'Course');
    expect(dropdown(course), findsOneWidget);
    await tester.tap(dropdown(course));
    await tester.pumpAndSettle();
    final options = data.columns.firstWhere((c) => c.name == 'Course').options;
    expect(options, hasLength(6));
    for (final option in options) {
      expect(find.text(option), findsWidgets);
    }
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(dropdown(await field(tester, 'Status')), findsOneWidget);
    final tags = await field(tester, 'Tags');
    expect(
      find.descendant(
        of: tags,
        matching: find.byWidgetPredicate(
          (w) => w is InputChip && w.onDeleted != null,
        ),
      ),
      findsWidgets,
    );
    expect(
      find.descendant(
        of: tags,
        matching: find.byWidgetPredicate(
          (w) => w is ActionChip || w is InputChip && w.onPressed != null,
        ),
      ),
      findsWidgets,
    );

    final birth = await field(tester, 'Birth date');
    final dateButton = find.descendant(
      of: birth,
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(dateButton, findsOneWidget);
    await tester.tap(dateButton);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final scholarship = await field(tester, 'Scholarship holder');
    expect(
      find.descendant(
        of: scholarship,
        matching: find.byWidgetPredicate((w) => w is Checkbox || w is Switch),
      ),
      findsOneWidget,
    );
    final notes = await field(tester, 'Notes');
    final notesField = find.descendant(
      of: notes,
      matching: find.byType(TextField),
    );
    expect(notesField, findsOneWidget);
    expect(tester.widget<TextField>(notesField).maxLines, isNot(1));
    final advisor = await field(tester, 'Advisor');
    expect(
      find.descendant(of: advisor, matching: find.text('Prof. Rita Cardoso')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: advisor, matching: find.byType(TextField)),
      findsNothing,
    );
    expect(dropdown(advisor), findsNothing);
  });

  testWidgets('leaving an unchanged row does not save', (tester) async {
    await showTable(tester);
    await openRow(tester);
    await leaveRow(tester);
    expect(source.saveCalls, isEmpty);
  });

  testWidgets('status edit is marked, saved on leave, and undo restores it', (
    tester,
  ) async {
    await showTable(tester);
    final data = await source.load();
    final original = List<String>.from(data.rows[0]);
    final edited = List<String>.from(original);
    edited[data.columns.indexWhere((c) => c.name == 'Status')] = 'Suspended';
    await openRow(tester);
    await changeStatus(tester);
    expect(find.byKey(const Key('row-unsaved-Status')), findsOneWidget);
    await leaveRow(tester);
    expect(source.saveCalls, hasLength(1));
    expect(source.saveCalls.single.edited, {0: edited});
    expect(source.saveCalls.single.added, isEmpty);
    expect(source.saveCalls.single.deleted, isEmpty);

    await tester.tap(find.byKey(const Key('table-undo')));
    await tester.pumpAndSettle();
    expect(source.saveCalls, hasLength(2));
    expect(source.saveCalls.last.edited, {0: original});
    expect(source.saveCalls.last.added, isEmpty);
    expect(source.saveCalls.last.deleted, isEmpty);
  });

  testWidgets('date picker saves the selected date in display format', (
    tester,
  ) async {
    await showTable(tester);
    final data = await source.load();
    final edited = List<String>.from(data.rows[0]);
    edited[data.columns.indexWhere((c) => c.name == 'Birth date')] =
        '1 February 2003';
    await openRow(tester);
    final birth = await field(tester, 'Birth date');
    await tester.tap(
      find.descendant(
        of: birth,
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('2007').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('2003'),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('2003'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('1').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await leaveRow(tester);
    expect(source.saveCalls, hasLength(1));
    expect(source.saveCalls.single.edited, {0: edited});
    expect(source.saveCalls.single.added, isEmpty);
    expect(source.saveCalls.single.deleted, isEmpty);
  });
}
