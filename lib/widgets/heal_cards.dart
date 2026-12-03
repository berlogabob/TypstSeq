import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/tylog_core.dart' show HealRecord;

/// One review card: [before] and [after] are the span with context (`healPreview`).
class HealCard {
  const HealCard(this.record, this.before, this.after);
  final HealRecord record;
  final String before, after;
}

/// Short plain label of a detector name, e.g. 'journal-date' -> 'Journal date'; an unknown name is returned as is.
String healDetectorLabel(String detector) => throw UnimplementedError();

class HealCardsPanel extends StatelessWidget {
  const HealCardsPanel({super.key, required this.cards, required this.recent, required this.onAccept,
    required this.onDecline, required this.onLater, required this.onUndo});
  final List<HealCard> cards;
  final List<HealRecord> recent; // auto-fixed lately, newest first
  final Future<void> Function(HealCard) onAccept, onDecline, onLater;
  final Future<void> Function(HealRecord) onUndo;
  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
