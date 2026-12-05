String typstStringLiteral(String text) =>
    '"${text.replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('\n', '\\n').replaceAll('\r', '\\r').replaceAll('\t', '\\t')}"';

String boardTypstSource(Map<String, Object?> data) => throw UnimplementedError();
