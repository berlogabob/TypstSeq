/// One line of an ASCII folder tree.
class AsciiTreeRow {
  const AsciiTreeRow({
    required this.depth,
    required this.name,
    required this.isDir,
    this.comment,
  });
  final int depth;
  final String name;
  final bool isDir;
  final String? comment;
}

/// Rows of an ASCII folder tree; null unless at least two lines use tree glyphs.
List<AsciiTreeRow>? parseAsciiTree(String text) => throw UnimplementedError();
