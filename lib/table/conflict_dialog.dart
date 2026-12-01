import 'package:material_ui/material_ui.dart';

/// What the user chose after a save was refused because the file changed.
enum ConflictChoice { reload, copy }

/// Asks what to do with a refused save; null means Cancel.
/// [canCopy] adds `Save as copy` (the screen can open the copy).
Future<ConflictChoice?> showConflictDialog(
  BuildContext context, {
  required bool canCopy,
}) => showDialog<ConflictChoice>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('File changed on another device'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Reload drops your unsaved edits.'),
        // Two actions at most: Reload is the primary one unless a copy is offered.
        if (canCopy)
          TextButton(
            onPressed: () => Navigator.pop(context, ConflictChoice.reload),
            child: const Text('Reload'),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          canCopy ? ConflictChoice.copy : ConflictChoice.reload,
        ),
        child: Text(canCopy ? 'Save as copy' : 'Reload'),
      ),
    ],
  ),
);
