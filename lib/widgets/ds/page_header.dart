import 'package:material_ui/material_ui.dart';

/// A shared top bar for main pages.
class PageHeader extends StatelessWidget implements PreferredSizeWidget {
  const PageHeader({
    super.key,
    this.title,
    this.titleWidget,
    this.count,
    this.icon,
    this.leading,
    this.onSearch,
    this.searchActive = false,
    this.onMore,
    this.actions = const [],
    this.compact = false,
  });

  final String? title;
  final Widget? titleWidget;
  final int? count;
  final IconData? icon;
  final Widget? leading;
  final VoidCallback? onSearch;
  final bool searchActive;
  final VoidCallback? onMore;
  final List<Widget> actions;
  final bool compact;

  @override
  Size get preferredSize => Size.fromHeight(compact ? 48 : 56);

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
