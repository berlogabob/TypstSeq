import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/tylog_core.dart' show HealRecord;

import 'app_icons.dart';
import 'constants.dart';

/// One review card: [before] and [after] are the span with context (`healPreview`).
class HealCard {
  const HealCard(this.record, this.before, this.after);
  final HealRecord record;
  final String before, after;
}

/// Short plain label of a detector name, e.g. 'journal-date' -> 'Journal date'; an unknown name is returned as is.
String healDetectorLabel(String detector) => switch (detector) {
  'empty-target' => 'Empty link',
  'journal-date' => 'Journal date',
  'literal-code' => 'Literal text',
  'case-only' => 'Capitalisation',
  'md-path' => 'Markdown path',
  'anchor' => 'Heading link',
  'redirect' => 'Moved page',
  'raw-ref' => 'Link in code',
  'same-name' => 'Same page',
  'create-page' => 'Missing page',
  'needs-import' => 'Needs import',
  'drop-link' => 'Dead link',
  'deleted-target' => 'Deleted page',
  _ => detector,
};

/// What, where and why for a repair, in words ([noteTitle] = title of the note named by `record.subject`).
({String what, String where, String why}) healSentence(
  HealRecord record,
  String noteTitle,
) {
  final target = record.evidence['target'] as String? ?? '';
  return switch (record.detector) {
    'create-page' => (
      what: "Create page '$target'",
      where: 'linked from $noteTitle',
      why: 'the link points to a page that does not exist',
    ),
    'drop-link' || 'deleted-target' => (
      what: "Unlink '$target'",
      where: 'in $noteTitle',
      why: 'the page was deleted',
    ),
    'empty-target' => (
      what: 'Remove empty link',
      where: 'in $noteTitle',
      why: 'the link has no target',
    ),
    'journal-date' => (
      what: 'Fix date link',
      where: 'in $noteTitle',
      why: 'the date link does not match a daily page',
    ),
    'literal-code' => (
      what: 'Show text literally',
      where: 'in $noteTitle',
      why: 'the text was read as code',
    ),
    'case-only' => (
      what: 'Fix capitalisation of link',
      where: 'in $noteTitle',
      why: 'the link differs from the page name only in capitals',
    ),
    'md-path' => (
      what: 'Fix Markdown path link',
      where: 'in $noteTitle',
      why: 'the link uses a Markdown path',
    ),
    'anchor' => (
      what: 'Fix heading link',
      where: 'in $noteTitle',
      why: 'the heading the link points to changed',
    ),
    'redirect' => (
      what: 'Point link to moved page',
      where: 'in $noteTitle',
      why: 'the page was renamed or moved',
    ),
    'raw-ref' => (
      what: 'Fix link inside code',
      where: 'in $noteTitle',
      why: 'the link sits inside code',
    ),
    'same-name' => (
      what: 'Link to the page of the same name',
      where: 'in $noteTitle',
      why: 'a page with this name exists',
    ),
    'needs-import' => (
      what: 'Page needs import',
      where: 'in $noteTitle',
      why: 'the page lacks the TyLog import line',
    ),
    _ => (
      what: record.detector,
      where: 'in $noteTitle',
      why: 'the repair was detected automatically',
    ),
  };
}

/// Cards shown at first and added per "Show more": a vault with thousands of
/// broken links built every card at once (FR recheck on the P30).
const kHealCardsPage = 20;

class HealCardsPanel extends StatefulWidget {
  const HealCardsPanel({
    super.key,
    required this.cards,
    required this.recent,
    required this.onAccept,
    required this.onDecline,
    required this.onLater,
    required this.onUndo,
    this.onOpen,
    this.titleOf,
  });
  final List<HealCard> cards;
  final List<HealRecord> recent; // auto-fixed lately, newest first
  final Future<void> Function(HealCard) onAccept, onDecline, onLater;
  final Future<void> Function(HealRecord) onUndo;

  /// Tap on the note title opens its path.
  final ValueChanged<String>? onOpen;
  /// Title lookup by path.
  final String Function(String path)? titleOf;

  @override
  State<HealCardsPanel> createState() => _HealCardsPanelState();
}

class _HealCardsPanelState extends State<HealCardsPanel> {
  var _shown = kHealCardsPage;

  @override
  Widget build(BuildContext context) {
    final HealCardsPanel(
      :cards,
      :recent,
      :onAccept,
      :onDecline,
      :onLater,
      :onUndo,
    ) = widget;
    final text = Theme.of(context).textTheme;
    final left = cards.length - _shown;
    Widget action(
      String name,
      String id,
      String tip,
      IconData icon,
      VoidCallback onTap,
    ) => IconButton(
      key: Key('heal-$name-$id'),
      tooltip: tip,
      icon: Icon(icon),
      constraints: const BoxConstraints(
        minWidth: kMinTapTarget,
        minHeight: kMinTapTarget,
      ),
      onPressed: onTap,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final card in cards.take(_shown))
          Padding(
            key: Key('heal-card-${card.record.id}'),
            padding: const EdgeInsets.symmetric(
              horizontal: kSpace16,
              vertical: kSpace8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  healDetectorLabel(card.record.detector),
                  style: text.titleSmall,
                ),
                const SizedBox(height: kSpace4),
                Text(card.before, style: text.bodySmall),
                Text(card.after, style: text.bodySmall),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (card.record.edits.isNotEmpty)
                      action(
                        'accept',
                        card.record.id,
                        'Accept',
                        Icons.check,
                        () => onAccept(card),
                      ),
                    action(
                      'decline',
                      card.record.id,
                      'Decline',
                      AppIcons.close,
                      () => onDecline(card),
                    ),
                    action(
                      'later',
                      card.record.id,
                      'Later',
                      AppIcons.schedule,
                      () => onLater(card),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (left > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kSpace8),
            child: TextButton(
              key: const Key('heal-more'),
              onPressed: () => setState(() => _shown += kHealCardsPage),
              child: Text('Show more ($left left)'),
            ),
          ),
        if (recent.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: kSpace16,
              vertical: kSpace8,
            ),
            child: Text('Recently auto-fixed', style: text.titleSmall),
          ),
        for (final record in recent)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kSpace16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    healDetectorLabel(record.detector),
                    style: text.bodyMedium,
                  ),
                ),
                action(
                  'undo',
                  record.id,
                  'Undo',
                  Icons.undo,
                  () => onUndo(record),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
