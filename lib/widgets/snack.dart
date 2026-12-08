import 'package:material_ui/material_ui.dart';

import 'constants.dart';

/// Shows a simple text [SnackBar] via the nearest [ScaffoldMessenger].
///
/// [duration] overrides the default display time, for messages the user has to
/// act on elsewhere before they disappear.
/// [content] replaces the text, for a message that updates while it shows.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnack(
  BuildContext context,
  String message, {
  Widget? content,
  SnackBarAction? action,
  Duration? duration,
  // Flutter keeps a snack with an action until dismissed; false lets it go.
  bool? persist,
  // Floats the snack this far above the bottom edge, clear of a button there.
  double? bottomInset,
}) {
  return ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: content ?? Text(message),
      action: action,
      duration: duration ?? const Duration(milliseconds: 4000),
      persist: persist,
      behavior: bottomInset == null ? null : SnackBarBehavior.floating,
      margin: bottomInset == null
          ? null
          : EdgeInsets.fromLTRB(kSpace16, 0, kSpace16, bottomInset),
    ),
  );
}

/// Tells the user once, after the next frame, that a settings file was
/// unreadable and moved aside (e.g. `VaultRegistry.loadWarning`).
void showLoadWarning(BuildContext context, String? warning) {
  if (warning == null) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) showSnack(context, warning);
  });
}
