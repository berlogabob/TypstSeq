import 'package:flutter/widgets.dart';
import 'package:tylog_core/tylog_core.dart';

class SlmCard extends StatelessWidget {
  const SlmCard({super.key, required this.readiness, required this.onAnswer});

  final ClassReadiness readiness;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
