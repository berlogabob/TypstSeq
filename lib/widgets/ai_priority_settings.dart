import 'package:material_ui/material_ui.dart';

import '../ai/ai_settings.dart';

class AiPrioritySection extends StatelessWidget {
  const AiPrioritySection({
    super.key,
    required this.settings,
    required this.onChanged,
  });
  final AiSettings settings;
  final ValueChanged<AiSettings> onChanged;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
