import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/widgets/reading_mode.dart';

void main() {
  Future<void> expectRatingSheet(WidgetTester tester, String source) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? rating;
    await tester.pumpWidget(
      MaterialApp(
        home: ReadingMode(
          source: source,
          path: null,
          fontScale: 1,
          nightMode: false,
          onExit: () {},
          onPreferencesChanged: (_, _) async {},
          onProgress: (_, _) async {},
          canRate: true,
          onRate: (value) async => rating = value,
        ),
      ),
    );

    final scroll = find.byKey(const Key('reading-scroll'));
    // Reach the end first, then pull past it twice with real-time gaps
    // (the widget times pulls with DateTime.now()).
    await tester.fling(scroll, const Offset(0, -5000), 5000);
    await tester.pumpAndSettle();
    Future<void> pull() async {
      final g = await tester.startGesture(tester.getCenter(scroll));
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pump();
    }

    await pull();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await pull();
    await tester.pumpAndSettle();

    expect(find.text('Rate this article'), findsOneWidget);
    expect(rating, isNull);
  }

  testWidgets('a short article can be rated from the reading screen', (
    tester,
  ) async {
    await expectRatingSheet(tester, 'First paragraph.\n\nSecond paragraph.');
  });

  testWidgets('a long article can still be rated from the reading screen', (
    tester,
  ) async {
    await expectRatingSheet(
      tester,
      List.generate(60, (index) => 'Paragraph ${index + 1}.').join('\n\n'),
    );
  });
}
