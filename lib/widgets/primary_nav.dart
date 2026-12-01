import 'package:material_ui/material_ui.dart';

import 'ds/ds.dart';

bool primaryNavIsWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 900 ||
    MediaQuery.sizeOf(context).height < 480;

/// Shared main navigation, opened from the shell and from Search.
class PrimaryNavigationBar extends StatelessWidget {
  const PrimaryNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selectedIndex,
    onDestinationSelected: onSelected,
    destinations: const [
      NavigationDestination(icon: Icon(AppIcons.today), label: 'Today'),
      NavigationDestination(icon: Icon(AppIcons.daily), label: 'Journal'),
      NavigationDestination(icon: Icon(AppIcons.library), label: 'Library'),
      NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
      NavigationDestination(icon: Icon(AppIcons.overflow), label: 'More'),
    ],
  );
}

/// Shared main navigation, opened from the shell and from Search.
class PrimaryNavigationRail extends StatelessWidget {
  const PrimaryNavigationRail({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.compactHeight,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool compactHeight;

  @override
  Widget build(BuildContext context) => NavigationRail(
    selectedIndex: selectedIndex,
    onDestinationSelected: onSelected,
    scrollable: compactHeight,
    labelType: compactHeight
        ? NavigationRailLabelType.none
        : NavigationRailLabelType.all,
    destinations: const [
      NavigationRailDestination(icon: Icon(AppIcons.today), label: Text('Today')),
      NavigationRailDestination(icon: Icon(AppIcons.daily), label: Text('Journal')),
      NavigationRailDestination(
        icon: Icon(AppIcons.library),
        label: Text('Library'),
      ),
      NavigationRailDestination(icon: Icon(Icons.search), label: Text('Search')),
      NavigationRailDestination(icon: Icon(AppIcons.overflow), label: Text('More')),
    ],
  );
}
