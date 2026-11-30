class CsvDialect {
  const CsvDialect({this.delimiter = ',', this.eol = '\n', this.bom = false});

  final String delimiter;
  final String eol;
  final bool bom;
}

class _CsvRecord {
  const _CsvRecord(this.cells, this.start, this.end);

  final List<String> cells;
  final int start;
  final int end;
}

class CsvDocument {
  CsvDocument._(
    this._text,
    this._dialect,
    this._header,
    this._headerEnd,
    this._records,
  );

  factory CsvDocument.parse(String text) {
    final bom = text.startsWith('\uFEFF');
    final source = bom ? text.substring(1) : text;
    final eolIndex = source.indexOf('\n');
    final eol = eolIndex > 0 && source.codeUnitAt(eolIndex - 1) == 13
        ? '\r\n'
        : '\n';
    var delimiter = ',';
    if (source.isNotEmpty) {
      final counts = <String, int>{',': 0, ';': 0, '\t': 0};
      var quoted = false;
      final lineEnd = source.indexOf('\n');
      final limit = lineEnd < 0 ? source.length : lineEnd;
      for (var i = 0; i < limit; i++) {
        final char = source[i];
        if (char == '"') {
          if (quoted && i + 1 < limit && source[i + 1] == '"') {
            i++;
          } else {
            quoted = !quoted;
          }
        } else if (!quoted && counts.containsKey(char)) {
          counts[char] = counts[char]! + 1;
        }
      }
      for (final candidate in [';', '\t']) {
        if (counts[candidate]! > counts[delimiter]!) delimiter = candidate;
      }
    }
    final records = _parseRecords(source, delimiter);
    final header = records.isEmpty ? <String>[] : records.first.cells;
    return CsvDocument._(
      source,
      CsvDialect(delimiter: delimiter, eol: eol, bom: bom),
      header,
      records.isEmpty ? 0 : records.first.end,
      records.length < 2 ? <_CsvRecord>[] : records.sublist(1),
    );
  }

  final String _text;
  final CsvDialect _dialect;
  final List<String> _header;
  final int _headerEnd;
  final List<_CsvRecord> _records;

  String get text => _text;
  CsvDialect get dialect => _dialect;
  List<String> get header => List.unmodifiable(_header);

  /// Data rows, each padded with '' to the header length (a blank or short
  /// line must not make callers index past the end).
  List<List<String>> get rows => List.unmodifiable(
    _records.map(
      (record) => List<String>.unmodifiable([
        ...record.cells,
        for (var i = record.cells.length; i < _header.length; i++) '',
      ]),
    ),
  );

  String toText({
    Map<int, List<String>> edits = const {},
    List<List<String>> added = const [],
    Set<int> deleted = const {},
  }) {
    final out = StringBuffer();
    if (_dialect.bom) out.write('\uFEFF');
    out.write(_text.substring(0, _headerEnd));
    for (var i = 0; i < _records.length; i++) {
      if (deleted.contains(i)) continue;
      final record = _records[i];
      final replacement = edits[i];
      if (replacement == null) {
        out.write(_text.substring(record.start, record.end));
      } else {
        // Keep this row's own line ending (files can mix \r\n and \n).
        final raw = _text.substring(record.start, record.end);
        out
          ..write(encodeCsvRow(replacement, _dialect))
          ..write(
            raw.endsWith('\r\n')
                ? '\r\n'
                : raw.endsWith('\n') || raw.endsWith('\r')
                ? raw[raw.length - 1]
                : '',
          );
      }
    }
    for (final row in added) {
      final current = out.toString();
      if (current.isNotEmpty &&
          !current.endsWith('\n') &&
          !current.endsWith('\r')) {
        out.write(_dialect.eol);
      }
      out
        ..write(encodeCsvRow(row, _dialect))
        ..write(_dialect.eol);
    }
    return out.toString();
  }

  static String encode(
    List<String> header,
    List<List<String>> rows,
    CsvDialect dialect,
  ) =>
      [
        header,
        ...rows,
      ].map((row) => encodeCsvRow(row, dialect)).join(dialect.eol) +
      dialect.eol;
}

List<_CsvRecord> _parseRecords(String source, String delimiter) {
  if (source.isEmpty) return [];
  final records = <_CsvRecord>[];
  var rowStart = 0;
  var i = 0;
  var quoted = false;
  var afterQuote = false;
  var field = StringBuffer();
  final cells = <String>[];

  void finishField() {
    cells.add(field.toString());
    field = StringBuffer();
    afterQuote = false;
  }

  void finishRecord(int end) {
    finishField();
    records.add(_CsvRecord(List.unmodifiable(cells), rowStart, end));
    cells.clear();
    rowStart = end;
  }

  while (i < source.length) {
    final char = source[i];
    if (quoted) {
      if (char == '"') {
        if (i + 1 < source.length && source[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        quoted = false;
        afterQuote = true;
      } else {
        field.write(char);
      }
    } else if (char == '\r' || char == '\n') {
      final end = char == '\r' && i + 1 < source.length && source[i + 1] == '\n'
          ? i + 2
          : i + 1;
      finishRecord(end);
      i = end;
      continue;
    } else if (char == delimiter) {
      finishField();
    } else if (char == '"' && field.isEmpty && !afterQuote) {
      quoted = true;
    } else {
      // Lenient like spreadsheet apps: text after a closing quote is kept.
      field.write(char);
    }
    i++;
  }
  if (quoted) throw const FormatException('Unclosed quoted CSV field');
  if (rowStart < source.length ||
      cells.isNotEmpty ||
      field.isNotEmpty ||
      afterQuote) {
    finishRecord(source.length);
  }
  return records;
}

String encodeCsvRow(List<String> cells, CsvDialect dialect) => cells
    .map((cell) {
      if (cell.contains(dialect.delimiter) ||
          cell.contains('"') ||
          cell.contains('\r') ||
          cell.contains('\n')) {
        return '"${cell.replaceAll('"', '""')}"';
      }
      return cell;
    })
    .join(dialect.delimiter);
