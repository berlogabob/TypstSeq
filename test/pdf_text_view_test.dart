import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/pdf/pdf_extraction.dart';
import 'package:tylog/pdf/pdf_text_view.dart';

void main() {
  const page = PdfTextPage(
    page: 0,
    text: 'Page text to read',
    start: 0,
    end: 17,
  );

  Widget host(ValueChanged<({int start, int end})> onSave) => MaterialApp(
    home: Scaffold(
      body: PdfTextView(page: page, onSaveSelection: onSave),
    ),
  );

  testWidgets('renders the extracted page text', (tester) async {
    await tester.pumpWidget(host((_) {}));
    expect(find.text(page.text), findsOneWidget);
  });

  testWidgets('Save highlight is disabled without a selection', (tester) async {
    await tester.pumpWidget(host((_) {}));
    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Save highlight'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('saves the selected text range in page-local offsets', (
    tester,
  ) async {
    ({int start, int end})? saved;
    await tester.pumpWidget(host((range) => saved = range));
    final selectable = tester.state<EditableTextState>(
      find.byType(EditableText),
    );
    selectable.selectAll(SelectionChangedCause.toolbar);
    await tester.pump();
    await tester.tap(find.text('Save highlight'));
    expect(saved, (start: 0, end: page.text.length));
  });

  testWidgets('page buttons turn pages and show where you are', (tester) async {
    var moved = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfTextView(
            page: page,
            pageLabel: 'p. 2 of 3',
            onPrevious: () => moved--,
            onNext: () => moved++,
            onSaveSelection: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('p. 2 of 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Next page'));
    await tester.tap(find.byTooltip('Next page'));
    await tester.tap(find.byTooltip('Previous page'));
    expect(moved, 1);
  });

  testWidgets('page buttons are disabled at the ends', (tester) async {
    await tester.pumpWidget(host((_) {}));
    final next = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right),
    );
    expect(next.onPressed, isNull);
  });
}
