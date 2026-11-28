import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/graph.dart' show NoteOrigin;

import '../atlas.dart';
import 'constants.dart';
import 'ds/app_sheet.dart';

const _originLabels = {
  NoteOrigin.typed: 'Typed',
  NoteOrigin.extracted: 'Extracted',
  NoteOrigin.institutional: 'Institutional',
  NoteOrigin.imported: 'Imported',
};

String _capital(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// One bar for every map: which map, what colour means, and what is included.
class AtlasBar extends StatelessWidget {
  const AtlasBar({
    super.key,
    required this.atlas,
    required this.onChanged,
    required this.kinds,
    required this.origins,
    this.unlinked = 0,
    this.hasSuggestions = false,
  });

  final AtlasState atlas;
  final ValueChanged<AtlasState> onChanged;

  /// Notes per kind and origin in the whole vault, for the filter sheet.
  final Map<String, int> kinds;
  final Map<NoteOrigin, int> origins;

  /// Notes with no edges in the current map, before the unlinked filter.
  final int unlinked;
  final bool hasSuggestions;

  @override
  Widget build(BuildContext context) {
    final territory = atlas.map == 'voronoi';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kSpace8, vertical: 2),
      child: Row(
        children: [
          // Both menus shrink with an ellipsis: the bar must fit a 360 dp
          // phone next to the filter button.
          Flexible(
            child: PopupMenuButton<String>(
              tooltip: 'Graph view',
              initialValue: atlas.map,
              onSelected: (map) => onChanged(atlas.copyWith(map: map)),
              itemBuilder: (_) => [
                for (final entry in atlasMaps.entries)
                  PopupMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              child: _MenuLabel(atlasMaps[atlas.map] ?? atlas.map),
            ),
          ),
          // Territory cells are coloured by topic; the lens does not apply.
          Flexible(
            child: PopupMenuButton<AtlasLens>(
              tooltip: 'Colour by',
              enabled: !territory,
              initialValue: atlas.lens,
              onSelected: (lens) => onChanged(atlas.copyWith(lens: lens)),
              itemBuilder: (_) => [
                for (final entry in atlasLensLabels.entries)
                  PopupMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              child: _MenuLabel(
                atlasLensLabels[territory ? AtlasLens.topic : atlas.lens]!,
                icon: Icons.palette_outlined,
                enabled: !territory,
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Filters',
            onPressed: () => _openFilters(context),
            icon: Badge(
              isLabelVisible: atlas.activeFilters > 0,
              label: Text('${atlas.activeFilters}'),
              child: const Icon(Icons.filter_list),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilters(BuildContext context) => showAppSheet<void>(
    context,
    isScrollControlled: true,
    builder: (context) {
      var state = atlas;
      return StatefulBuilder(
        builder: (context, setSheet) {
          void set(AtlasState next) {
            setSheet(() => state = next);
            onChanged(next);
          }

          final scheme = Theme.of(context).colorScheme;
          final kindOrder = kinds.keys.toList()
            ..sort((a, b) {
              final byCount = kinds[b]!.compareTo(kinds[a]!);
              return byCount != 0 ? byCount : a.compareTo(b);
            });
          return AppSheet(
            title: 'Filters',
            trailing: state.activeFilters == 0 && state.showSuggestions
                ? null
                : TextButton(
                    onPressed: () => set(
                      state.copyWith(
                        hiddenOrigins: const {},
                        hiddenKinds: const {},
                        showSuggestions: true,
                        unlinkedOnly: false,
                      ),
                    ),
                    child: const Text('Reset'),
                  ),
            children: [
              _SectionTitle('Origin'),
              Wrap(
                spacing: kSpace8,
                runSpacing: kSpace8,
                children: [
                  for (final origin in NoteOrigin.values)
                    if (origins[origin] case final count?)
                      FilterChip(
                        showCheckmark: false,
                        avatar: _Swatch(originColor(origin, scheme)),
                        label: Text('${_originLabels[origin]} ($count)'),
                        selected: !state.hiddenOrigins.contains(origin),
                        onSelected: (_) => set(
                          state.copyWith(
                            hiddenOrigins: toggled(state.hiddenOrigins, origin),
                          ),
                        ),
                      ),
                ],
              ),
              _SectionTitle('Kind'),
              Wrap(
                spacing: kSpace8,
                runSpacing: kSpace8,
                children: [
                  for (final kind in kindOrder)
                    FilterChip(
                      showCheckmark: false,
                      avatar: _Swatch(kindColor(kind, scheme)),
                      label: Text('${_capital(kind)} (${kinds[kind]})'),
                      selected: !state.hiddenKinds.contains(kind),
                      onSelected: (_) => set(
                        state.copyWith(
                          hiddenKinds: toggled(state.hiddenKinds, kind),
                        ),
                      ),
                    ),
                ],
              ),
              _SectionTitle('Show'),
              if (hasSuggestions)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Suggested links'),
                  value: state.showSuggestions,
                  onChanged: (value) =>
                      set(state.copyWith(showSuggestions: value)),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Only unlinked notes ($unlinked)'),
                value: state.unlinkedOnly,
                onChanged: (value) => set(state.copyWith(unlinkedOnly: value)),
              ),
            ],
          );
        },
      );
    },
  );
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel(this.text, {this.icon, this.enabled = true});

  final String text;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final color = enabled
        ? Theme.of(context).colorScheme.onSurface
        : Theme.of(context).disabledColor;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: kSpace8,
        vertical: kSpace12,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color),
            const SizedBox(width: kSpace4),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: color),
            ),
          ),
          Icon(Icons.arrow_drop_down, color: color),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: kSpace16, bottom: kSpace8),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
