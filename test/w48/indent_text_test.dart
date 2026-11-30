@Skip('W48.19 waits for the user: Typst joins an unmarked indented line into the bullet paragraph')
library;

import 'package:flutter/services.dart' show TextSelection;
import 'package:flutter/rendering.dart' show RenderEditable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/rich_editor.dart';

import 'typst_compile.dart';

void main() {
  testWidgets('indent continues a bullet without adding a marker', (
    tester,
  ) async {
    const expected = '- item\n  more text';
    final saved = <String>[];
    final controller = TyLogEditingController(
      source: '- item\nmore text',
      onSourceChanged: saved.add,
      onError: (error) => fail('$error'),
      onProtectedTap: (_) {},
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: TyLogRichEditor(controller: controller, onInsert: () async {}),
        ),
      ),
    );
    await tester.tap(find.byType(EditableText));
    await tester.pumpAndSettle();
    controller.selection = TextSelection.collapsed(
      offset: controller.text.indexOf('more text'),
    );

    await tester.tap(find.byTooltip('Indent'));
    await tester.pump();

    expect(saved, [expected]);
    expect(controller.document.toSource(), expected);
    expect(controller.text, contains('more text'));
    final editable = tester.renderObject<RenderEditable>(
      find.byType(EditableText),
    );
    final textStart = controller.text.indexOf('more text');
    final textBoxes = editable.getBoxesForSelection(
      TextSelection(baseOffset: textStart, extentOffset: textStart + 9),
    );
    final itemStart = controller.text.indexOf('item');
    final itemBoxes = editable.getBoxesForSelection(
      TextSelection(baseOffset: itemStart, extentOffset: itemStart + 4),
    );
    expect(textBoxes, isNotEmpty);
    expect(itemBoxes, isNotEmpty);
    expect(textBoxes.first.left, greaterThan(itemBoxes.first.left));
    await expectTypstCompiles(tester, expected);
  });

  testWidgets('indent turns plain text after a paragraph into a bullet', (
    tester,
  ) async {
    const expected = 'para\n  - more text';
    final saved = <String>[];
    final controller = TyLogEditingController(
      source: 'para\nmore text',
      onSourceChanged: saved.add,
      onError: (error) => fail('$error'),
      onProtectedTap: (_) {},
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: TyLogRichEditor(controller: controller, onInsert: () async {}),
        ),
      ),
    );
    await tester.tap(find.byType(EditableText));
    await tester.pumpAndSettle();
    controller.selection = TextSelection.collapsed(
      offset: controller.text.indexOf('more text'),
    );

    await tester.tap(find.byTooltip('Indent'));
    await tester.pump();

    expect(saved, [expected]);
    expect(controller.document.toSource(), expected);
    await expectTypstCompiles(tester, expected);
  });

  testWidgets('outdent removes continuation indentation under a bullet', (
    tester,
  ) async {
    const expected = '- item\nmore text';
    final saved = <String>[];
    final controller = TyLogEditingController(
      source: '- item\n  more text',
      onSourceChanged: saved.add,
      onError: (error) => fail('$error'),
      onProtectedTap: (_) {},
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: TyLogRichEditor(controller: controller, onInsert: () async {}),
        ),
      ),
    );
    await tester.tap(find.byType(EditableText));
    await tester.pumpAndSettle();
    controller.selection = TextSelection.collapsed(
      offset: controller.text.indexOf('more text'),
    );

    await tester.tap(find.byTooltip('Outdent'));
    await tester.pump();

    expect(saved, [expected]);
    expect(controller.document.toSource(), expected);
    await expectTypstCompiles(tester, expected);
  });
}
