import 'package:material_ui/material_ui.dart';

import 'database_controller.dart';
import 'database_view_store.dart';

/// A database destination embedded in the Library shell.
class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({
    super.key,
    required this.controller,
    required this.title,
    required this.icon,
    this.store,
    this.onOpenPath,
    this.onNew,
  });

  final DatabaseController controller;
  final String title;
  final IconData icon;
  final DatabaseViewStore? store;
  final void Function(String path)? onOpenPath;
  final VoidCallback? onNew;

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

class _DatabaseScreenState extends State<DatabaseScreen> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
