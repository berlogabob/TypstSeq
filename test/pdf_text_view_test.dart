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
}
