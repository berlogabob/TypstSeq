import 'package:material_ui/material_ui.dart';

enum TodaySection { agenda, reading, incoming, refs }

/// A compact row of shortcuts to today's sections.
class TodayDock extends StatelessWidget {
  const TodayDock({
    super.key,
    required this.counts,
    required this.onOpen,
    this.agendaNext,
  });

  final Map<TodaySection, int> counts;
  final ValueChanged<TodaySection> onOpen;
  final String? agendaNext;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
