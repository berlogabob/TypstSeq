import 'package:material_ui/material_ui.dart';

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
  });

  /// The text shown inside the pill.
  final String label;

  /// The color treatment applied to the pill.
  final PropertyPillTone tone;

  /// Called when the pill is tapped.
  final VoidCallback? onTap;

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
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(kRadiusSmall),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: kSpace8,
          vertical: kSpace4,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(color: foreground),
        ),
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
