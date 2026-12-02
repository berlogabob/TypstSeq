part of '../scanner.dart';

/// [source] with links pointed at new targets.
///
/// [links] maps an old wiki-link target to its new target: `[[old]]` and
/// `[[old|label]]` anywhere in the header or the text (never inside code,
/// raw text or comments) get the new target and keep their label. With
/// [keepWords], a link that had no label keeps the old target as its label.
/// [plain] maps a plain header value to its new value for the header keys in
/// [plainKeys] (a string value, or the items of a list), compared ignoring case.
/// Nothing else in [source] changes.
String retargetLinks(
  String source, {
  Map<String, String> links = const {},
  bool keepWords = false,
  Map<String, String> plain = const {},
  Set<String> plainKeys = const {},
}) => throw UnimplementedError();
