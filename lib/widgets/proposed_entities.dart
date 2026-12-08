import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/tylog_core.dart';

typedef ProposedMention = ({
  String path,
  String title,
  String subtitle,
  String line,
});

class ProposedEntityCard extends StatelessWidget {
  const ProposedEntityCard({
    super.key,
    required this.entity,
    required this.exampleLine,
    required this.onCreate,
    required this.onReject,
    required this.onChangeType,
    required this.onOpenGraph,
  });

  final ProposedEntity entity;
  final String exampleLine;
  final VoidCallback onCreate;
  final VoidCallback onReject;
  final VoidCallback onChangeType;
  final VoidCallback onOpenGraph;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

class ProposedEntitySheet extends StatefulWidget {
  const ProposedEntitySheet({
    super.key,
    required this.entity,
    required this.mentions,
    required this.onCreate,
    required this.onReject,
  });

  final ProposedEntity entity;
  final List<ProposedMention> mentions;
  final void Function(String type) onCreate;
  final VoidCallback onReject;

  @override
  State<ProposedEntitySheet> createState() => _ProposedEntitySheetState();
}

class _ProposedEntitySheetState extends State<ProposedEntitySheet> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
