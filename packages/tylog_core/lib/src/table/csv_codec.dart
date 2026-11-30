class CsvDialect {
  const CsvDialect({this.delimiter = ',', this.eol = '\n', this.bom = false});

  final String delimiter;
  final String eol;
  final bool bom;
}

class CsvDocument {
  factory CsvDocument.parse(String text) => throw UnimplementedError();

  String get text => throw UnimplementedError();
  CsvDialect get dialect => throw UnimplementedError();
  List<String> get header => throw UnimplementedError();
  List<List<String>> get rows => throw UnimplementedError();

  String toText({
    Map<int, List<String>> edits = const {},
    List<List<String>> added = const [],
    Set<int> deleted = const {},
  }) => throw UnimplementedError();

  static String encode(
    List<String> header,
    List<List<String>> rows,
    CsvDialect dialect,
  ) => throw UnimplementedError();
}

String encodeCsvRow(List<String> cells, CsvDialect dialect) =>
    throw UnimplementedError();
