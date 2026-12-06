import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/tylog_core.dart';

/// Edit sheet for one task: text, status, priority, due date, Open note (W67.A2-18).
class TaskEditSheet extends StatefulWidget {
  const TaskEditSheet({
    super.key,
    required this.task,
    required this.onSetText,
    required this.onSetStatus,
    required this.onSetField,
    this.onOpenNote,
  });
  final TaskRef task;
  final Future<void> Function(TaskRef task, String text) onSetText;
  final Future<void> Function(TaskRef task, String status) onSetStatus;
  final Future<void> Function(TaskRef task, String field, String value)
  onSetField;
  final VoidCallback? onOpenNote;

  @override
  State<TaskEditSheet> createState() => _TaskEditSheetState();
}

class _TaskEditSheetState extends State<TaskEditSheet> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
