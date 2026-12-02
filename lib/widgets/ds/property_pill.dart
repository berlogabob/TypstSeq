import 'package:material_ui/material_ui.dart';

import '../app_icons.dart';
import '../constants.dart';

/// The color treatment used by a property pill.
enum PropertyPillTone { neutral, primary, tertiary }

/// A compact label for select, status, or relation values.
class PropertyPill extends StatelessWidget {
  /// Creates a property pill with [label] and an optional tap callback.
  const PropertyPill(
    this.label, {
    super.key,
    this.tone = PropertyPillTone.neutral,
    this.onTap,
    this.onRemove,
    this.removeKey,
  });

  /// The text shown inside the pill.
  final String label;

  /// The color treatment applied to the pill.
  final PropertyPillTone tone;

  /// Called when the pill is tapped.
  final VoidCallback? onTap;

  /// When set, the pill ends with a close control that calls it.
  final VoidCallback? onRemove;

  /// The key of the close control.
  final Key? removeKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (background, foreground) = switch (tone) {
      PropertyPillTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurface,
      ),
      PropertyPillTone.primary => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      PropertyPillTone.tertiary => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
    };
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelMedium?.copyWith(color: foreground),
    );
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(kRadiusSmall),
      ),
      child: onRemove == null
          ? Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: kSpace8,
                vertical: kSpace4,
              ),
              child: text,
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(left: kSpace8),
                    child: text,
                  ),
                ),
                IconButton(
                  key: removeKey,
                  tooltip: 'Remove',
                  constraints: const BoxConstraints.tightFor(
                    width: kMinTapTarget,
                    height: kMinTapTarget,
                  ),
                  iconSize: kIconSmall,
                  color: foreground,
                  icon: const Icon(AppIcons.close),
                  onPressed: onRemove,
                ),
              ],
            ),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      child: ConstrainedBox(
        key: const Key('property-pill-hit'),
        constraints: const BoxConstraints(
          minWidth: kMinTapTarget,
          minHeight: kMinTapTarget,
        ),
        child: InkWell(
          onTap: onTap,
          child: Align(heightFactor: 1, widthFactor: 1, child: pill),
        ),
      ),
    );
  }
}
