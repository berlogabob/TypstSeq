import 'package:material_ui/material_ui.dart';

/// The color treatment used by a property pill.
enum PropertyPillTone { neutral, primary, tertiary }

/// A compact label for a property value.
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
    throw UnimplementedError();
  }
}
