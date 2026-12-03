/// Writers store the `[[id|Title]]` form only while this is true (default false, see W61.14).
bool partOfWritesLinks = false;

/// The targets (id, title or alias) in a header `part_of` value: a string or a list whose items are bare, `[[Title]]` or `[[id|Title]]`.
List<String> partOfTargets(Object? raw) => throw UnimplementedError();

/// What a writer stores for [targets]; [resolve] maps a target to its note id and title, or null.
List<String> partOfValue(
  Iterable<String> targets,
  ({String id, String title})? Function(String target) resolve,
) => throw UnimplementedError();
