import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/rich_editor.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAHgAAAA8CAYAAACtrX6oAAAApUlEQVR4nO3RMQ0AIADAMKQgFWk4Axkko0f/JRtz7UPXeB2AwRiMwZ8yOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjDI4zOM7gOIPjLgwis787iIn5AAAAAElFTkSuQmCC',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('mixed list image takes a full line before following text', (
    tester,
  ) async {
    const source =
        '- 10:49 #tylog.attachment("/assets/s.png", kind: "image")[#align(center, image("/assets/s.png", width: 60%))]error on windows';
    final controller = TyLogEditingController(
      source: source,
      onSourceChanged: (_) {},
      onError: (error) => fail('$error'),
      onProtectedTap: (_) {},
      imageResolver: (_) async => _png,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: TyLogRichEditor(
              controller: controller,
              onInsert: () async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        tester.widget<Image>(find.byType(Image)).image,
        tester.element(find.byType(Image)),
      ),
    );
    await tester.pumpAndSettle();

    final imageRect = tester.getRect(find.byType(Image));
    final textRect = tester.getRect(find.textContaining('error on windows'));
    expect(controller.imageContentWidth, isNotNull);
    expect(imageRect.width, closeTo(controller.imageContentWidth!, 2));
    expect(textRect.top, greaterThanOrEqualTo(imageRect.bottom));
  });
}
