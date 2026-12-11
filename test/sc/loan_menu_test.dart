import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/rich_editor.dart';

// SC.2 (ADR 0005): /loan is in the slash menu and writes `/loan ` for the
// typed loan line.
void main() {
  testWidgets('/lo offers /loan and picking it writes the command', (
    tester,
  ) async {
    final c = TyLogEditingController(
      source: '',
      onSourceChanged: (_) {},
      onError: (e) => fail('$e'),
      onProtectedTap: (_) {},
      nextTaskId: (_) async => 'new',
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TyLogRichEditor(controller: c, onInsert: () async {}),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('rich-journal-editor')));
    await tester.pump();
    const typed = 'student Petya /lo';
    c.value = const TextEditingValue(
      text: typed,
      selection: TextSelection.collapsed(offset: typed.length),
    );
    await tester.pump();
    expect(find.byKey(const Key('autocomplete-task-loan')), findsOneWidget);
    expect(find.text('Lend equipment: name /loan item, item'), findsOneWidget);
    await tester.tap(find.byKey(const Key('autocomplete-task-loan')));
    await tester.pump();
    expect(c.text, 'student Petya /loan ');
    expect(c.selection.extentOffset, c.text.length);
    expect(find.byKey(const Key('autocomplete-popup')), findsNothing);
    expect(c.document.toSource(), contains('student Petya /loan'));
  });
}
