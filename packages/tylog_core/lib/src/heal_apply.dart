import 'heal_record.dart';

/// `projects/thesis/` is never touched: both functions throw [ArgumentError] on such a path.
bool isHealProtectedPath(String path) => throw UnimplementedError();

/// sha1 hex of the UTF-8 bytes of [text].
String healSha(String text) => throw UnimplementedError();

/// [current] with every edit of [r] applied, or null when it cannot be done safely.
String? applyEdits(String current, HealRecord r) => throw UnimplementedError();

/// [current] with [r] undone, or null ("cannot undo automatically").
String? revertEdits(String current, HealRecord r) => throw UnimplementedError();

/// What a card shows: [before] and [after] are the first edit with up to [context]
/// characters of the file on each side (newlines shown as a space, `…` where cut).
({String before, String after}) healPreview(String source, HealRecord r, {int context = 40}) => throw UnimplementedError();
