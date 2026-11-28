import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/models.dart';
import 'package:tylog/widgets/linked_references.dart';

void main() {
  testWidgets('uses a custom title when provided and keeps the default', (
    tester,
  ) async {
    const index = VaultIndex(notesByPath: {}, backlinksByTarget: {});

    Future<void> pump({String? title}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LinkedReferences(
              title: title,
              backlinks: const ['notes/thought.typ'],
              index: index,
              targets: const {'paper'},
              readSource: (_) async => '',
              onOpenPath: (_) {},
            ),
          ),
        ),
      );
    }

    await pump(title: 'Thoughts elsewhere');
    expect(find.text('Thoughts elsewhere (1)'), findsOneWidget);

    await pump();
    expect(find.text('Linked references (1)'), findsOneWidget);
  });
}
