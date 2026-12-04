import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/widgets/reading_mode.dart';

void main() {
  tearDown(() {
    TestWidgetsFlutterBinding.ensureInitialized().setSurfaceSize(null);
  });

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

    final scroll = find.byType(SingleChildScrollView);
    await tester.drag(scroll, const Offset(0, -400));
    // The widget times pulls with the wall clock (DateTime.now), so the gap
    // between the two pulls must be real time, not fake pump time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.drag(scroll, const Offset(0, -400));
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
