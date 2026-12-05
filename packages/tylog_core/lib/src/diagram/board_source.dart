import 'dart:convert';

String typstStringLiteral(String text) =>
    '"${text.replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('\n', '\\n').replaceAll('\r', '\\r').replaceAll('\t', '\\t')}"';

String boardTypstSource(Map<String, Object?> data) =>
    '#import "@preview/tylog-diagram:0.1.0": board\n'
    '#board(json(bytes(${typstStringLiteral(jsonEncode(data))})))\n';
