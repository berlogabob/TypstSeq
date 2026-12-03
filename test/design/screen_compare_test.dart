import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/widgets/constants.dart';
import 'package:tylog/widgets/ds/library_toolbar.dart';

import 'support/frame_digest.dart';
import 'support/screen_compare.dart';

void main() {
  Future<void> pumpTexts(
    WidgetTester tester,
    List<Widget> children, {
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(MaterialApp(
      theme: tyLogTheme(brightness),
      home: Scaffold(body: Column(children: children)),
    ));
    await tester.pumpAndSettle();
  }

  FrameDigest digest(List<FrameText> texts) =>
      FrameDigest(texts: texts, icons: const [], repeats: const {});

  testWidgets('finds digest texts in screen reading order', (tester) async {
    await pumpTexts(tester, const [Text('A'), Text('intervening'), Text('B')]);
    expect(compareScreen(tester, digest(const [FrameText('A'), FrameText('B')] )).ok, isTrue);
  });

  testWidgets('reports a digest text found only before the previous match', (tester) async {
    await pumpTexts(tester, const [Text('B'), Text('A')]);
    expect(
      compareScreen(tester, digest(const [FrameText('A'), FrameText('B')])).missing,
      ['B'],
    );
  });

  testWidgets('accepts present text with matching styles and colours', (tester) async {
    await pumpTexts(tester, const [Text('Header')]);
    expect(compareScreen(tester, digest(const [FrameText('Header')])).ok, isTrue);
  });

  testWidgets('matches a counted chip against its label in the frame digest', (tester) async {
    await pumpTexts(tester, const [
      LibraryFilterChip(
        label: 'All',
        count: 89,
        selected: false,
        onSelected: _ignoreSelection,
      ),
    ]);
    final chipDigest = frameDigest({
      'body': [
        {'t': 'chip', 'v': 'All', 'count': 89},
      ],
    });

    expect(find.text('All · 89'), findsOneWidget);
    expect(compareScreen(tester, chipDigest).ok, isTrue);
  });

  testWidgets('matches an uncounted chip label when the screen appends a count', (tester) async {
    final recentDigest = frameDigest({
      'body': [
        {'t': 'chip', 'v': 'Recent'},
      ],
    });

    await pumpTexts(tester, const [
      LibraryFilterChip(
        label: 'Recent',
        count: 2,
        selected: false,
        onSelected: _ignoreSelection,
      ),
    ]);
    expect(compareScreen(tester, recentDigest).ok, isTrue);

    await pumpTexts(tester, const [Text('Recent2')]);
    expect(compareScreen(tester, recentDigest).missing, ['Recent']);
  });

  testWidgets('compares the effective font size to the named type token', (tester) async {
    await pumpTexts(tester, [
      Builder(builder: (context) => Text('Header', style: Theme.of(context).textTheme.bodyLarge)),
    ]);
    expect(
      compareScreen(tester, digest(const [FrameText('Header', style: 'labelSmall')])).styleMismatches,
      ['Header: labelSmall'],
    );

    await pumpTexts(tester, [
      Builder(builder: (context) => Text('Header', style: Theme.of(context).textTheme.labelSmall)),
    ]);
    expect(compareScreen(tester, digest(const [FrameText('Header', style: 'labelSmall')])).ok, isTrue);
  });

  testWidgets('compares palette colours in the requested brightness', (tester) async {
    await pumpTexts(tester, [
      Builder(builder: (context) => Text('Header', style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
    ]);
    expect(
      compareScreen(tester, digest(const [FrameText('Header', color: 'onSurfaceVariant')])).colorMismatches,
      ['Header: onSurfaceVariant'],
    );

    await pumpTexts(tester, [
      Builder(builder: (context) => Text('Header', style: TextStyle(color: tyLogColorScheme(Brightness.dark).onSurfaceVariant))),
    ], brightness: Brightness.dark);
    expect(
      compareScreen(tester, digest(const [FrameText('Header', color: 'onSurfaceVariant')]), brightness: Brightness.dark).ok,
      isTrue,
    );
  });

  testWidgets('known drift skips all checks and is recorded even when present', (tester) async {
    await pumpTexts(tester, const [Text('Team B')]);
    final result = compareScreen(tester, digest(const [FrameText('Team B', style: 'labelSmall', color: 'onSurfaceVariant')]), knownDrift: const {'Team B'});
    expect(result.ok, isTrue);
    expect(result.driftUsed, ['Team B']);
  });

  testWidgets('requires repeated frame text to match repeated screen text', (tester) async {
    await pumpTexts(tester, const [Text('A')]);
    expect(
      compareScreen(tester, digest(const [FrameText('A'), FrameText('A')])).missing,
      ['A'],
    );
  });

  testWidgets('an empty digest is ok', (tester) async {
    await pumpTexts(tester, const [Text('anything')]);
    expect(compareScreen(tester, digest(const [])).ok, isTrue);
  });

  testWidgets('rejects unknown palette names', (tester) async {
    await pumpTexts(tester, const [Text('Header')]);
    expect(
      () => compareScreen(tester, digest(const [FrameText('Header', color: 'nonsense')])),
      throwsArgumentError,
    );
  });
}

void _ignoreSelection(bool selected) {}
