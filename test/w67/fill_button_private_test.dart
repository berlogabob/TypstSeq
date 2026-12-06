import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/widgets/entity_header.dart';
import 'package:tylog_core/tylog_core.dart';

NoteRef note(String kind, [Map<String, Object?> properties = const {}]) =>
    NoteRef(
      id: 'n1',
      path: 'notes/n1.typ',
      title: 'Ana Silva',
      kind: kind,
      outgoingLinks: const [],
      properties: properties,
    );

Future<void> pump(WidgetTester tester, NoteRef n) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: EntityHeader(note: n, onOpenUrl: (_) {}, onFillInfo: () {}),
    ),
  ),
);

void main() {
  const fill = Key('entity-fill-info');

  testWidgets('a person without public: true has no Fill info', (
    tester,
  ) async {
    await pump(tester, note('person'));
    expect(find.byKey(fill), findsNothing);
  });

  testWidgets('a person with public: true keeps Fill info', (tester) async {
    await pump(tester, note('person', {'public': true}));
    expect(find.byKey(fill), findsOneWidget);
  });

  testWidgets('the flag also works as the string true', (tester) async {
    await pump(tester, note('person', {'public': 'true'}));
    expect(find.byKey(fill), findsOneWidget);
  });

  testWidgets('a place keeps Fill info', (tester) async {
    await pump(tester, note('place'));
    expect(find.byKey(fill), findsOneWidget);
  });
}
