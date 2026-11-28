import 'package:material_ui/material_ui.dart';

import '../widgets/constants.dart';
import 'pdf_extraction.dart';

class PdfTextView extends StatefulWidget {
  const PdfTextView({
    super.key,
    required this.page,
    required this.onSaveSelection,
    this.pageLabel,
    this.onPrevious,
    this.onNext,
  });

  final PdfTextPage page;
  final ValueChanged<({int start, int end})> onSaveSelection;

  /// Where the reader is, e.g. "p. 2 of 8".
  final String? pageLabel;

  /// Null disables the button (first or last page).
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  State<PdfTextView> createState() => _PdfTextViewState();
}

class _PdfTextViewState extends State<PdfTextView> {
  TextSelection? _selection;

  @override
  Widget build(BuildContext context) {
    final selection = _selection;
    final hasSelection = selection != null && !selection.isCollapsed;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: kSpace16),
            child: SelectableText(
              widget.page.text,
              style: Theme.of(context).textTheme.bodyMedium,
              onSelectionChanged: (value, _) =>
                  setState(() => _selection = value),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(kSpace8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Previous page',
                icon: const Icon(Icons.chevron_left),
                onPressed: widget.onPrevious,
              ),
              if (widget.pageLabel case final label?) Text(label),
              const Spacer(),
              OutlinedButton(
                onPressed: hasSelection
                    ? () {
                        final selected = _selection!;
                        widget.onSaveSelection((
                          start: selected.start,
                          end: selected.end,
                        ));
                      }
                    : null,
                child: const Text('Save highlight'),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Next page',
                icon: const Icon(Icons.chevron_right),
                onPressed: widget.onNext,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
