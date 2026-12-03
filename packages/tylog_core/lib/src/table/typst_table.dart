/// A half-open range of UTF-16 offsets into the source string.
class TypstRange {
  const TypstRange(this.start, this.end);
  final int start;
  final int end;
}

enum TypstChildKind { cell, header, footer, hline, vline }

/// A named argument `name: value`; [range] covers all of it, [value] the value.
/// [entries] are the ranges of a literal tuple value `(a, b,)` (a top-level comma, no
/// top-level colon), else null.
class TypstArg {
  const TypstArg({
    required this.name,
    required this.range,
    required this.value,
    this.entries,
  });
  final String name;
  final TypstRange range;
  final TypstRange value;
  final List<TypstRange>? entries;
}

/// One child of `#table(...)` or of `table.header(...)` / `table.footer(...)`.
/// [range] covers the whole child (`[a]`, `table.cell(colspan: 2)[b]`, `table.header(...)`).
class TypstChild {
  const TypstChild({
    required this.kind,
    required this.range,
    this.args = const [],
    this.body,
    this.children = const [],
  });
  final TypstChildKind kind;
  final TypstRange range;
  final List<TypstArg> args; // named arguments of the call; empty for `[a]`
  final TypstRange?
  body; // inside the brackets of a cell; null for the other kinds
  final List<TypstChild> children; // cells of a header or footer
}

class TypstTable {
  const TypstTable({
    required this.source,
    required this.range,
    required this.args,
    required this.children,
    required this.columns,
    this.columnsValue,
    this.columnEntries,
  });
  final String source; // the string that was parsed; every range points into it
  final TypstRange range; // `#table(` up to and including the closing `)`
  final List<TypstArg>
  args; // the named arguments of the table, `columns` included
  final List<TypstChild> children;
  final int columns; // number of columns (1 when `columns:` is absent)
  final TypstRange? columnsValue; // the value of `columns:`; null when absent
  final List<TypstRange>?
  columnEntries; // entries of a tuple `columns:`; null for an int or absent
}

({TypstTable? table, String? reason}) parseTypstTable(String source) {
  const notTable = 'This is not a #table(...).';
  const unclosed = 'This table is not closed: edit its source.';
  const spread = 'This table builds cells with a spread (..): edit its source.';
  const code =
      'This table has a cell that is code, not [content]: edit its source.';
  const bodyError =
      'This table has a cell whose body is not [content]: edit its source.';
  const numberError =
      'This table has a cell span or position that is not a number: edit its source.';
  const columnsError =
      'This table has columns: that is not a number or a list of sizes: edit its source.';
  final length = source.length;
  bool whitespace(int i) => source[i].trim().isEmpty;
  int trivia(int i, int end) {
    while (i < end) {
      if (whitespace(i)) {
        i++;
      } else if (source.startsWith('//', i)) {
        final next = source.indexOf('\n', i + 2);
        i = next < 0 || next >= end ? end : next + 1;
      } else if (source.startsWith('/*', i)) {
        final next = source.indexOf('*/', i + 2);
        if (next < 0 || next + 2 > end) throw unclosed;
        i = next + 2;
      } else {
        break;
      }
    }
    return i;
  }

  // Returns the offset after a balanced construct, ignoring its quoted text.
  late int Function(int) balanced;
  balanced = (int start) {
    final open = source[start];
    final close = open == '('
        ? ')'
        : open == '['
        ? ']'
        : '}';
    var i = start + 1;
    while (i < length) {
      final c = source[i];
      if (c == r'\') {
        i += 2;
      } else if (open != '[' && c == '"') {
        i++;
        while (i < length && source[i] != '"') {
          i += source[i] == r'\' ? 2 : 1;
        }
        if (i >= length) throw unclosed;
        i++;
      } else if (open != '[' &&
          (source.startsWith('//', i) || source.startsWith('/*', i))) {
        i = trivia(i, length);
      } else if (c == close) {
        return i + 1;
      } else if (c == '[' || (open != '[' && (c == '(' || c == '{'))) {
        i = balanced(i);
      } else if (open == '[' && c == '#') {
        final match = RegExp(
          r'^#[a-zA-Z_][\w.-]*\(',
        ).firstMatch(source.substring(i));
        i = match == null ? i + 1 : balanced(i + match.end - 1);
      } else {
        i++;
      }
    }
    throw unclosed;
  };

  // Split on delimiters only at the current nesting level.
  List<int> delimiters(int start, int end, String delimiter) {
    final result = <int>[];
    var i = start;
    while (i < end) {
      final c = source[i];
      if (c == '"') {
        i++;
        while (i < end && source[i] != '"') {
          i += source[i] == r'\' ? 2 : 1;
        }
        if (i >= end) throw unclosed;
        i++;
      } else if (source.startsWith('//', i) || source.startsWith('/*', i)) {
        i = trivia(i, end);
      } else if (c == '(' || c == '[' || c == '{') {
        i = balanced(i);
        if (i > end) throw unclosed;
      } else {
        if (c == delimiter) result.add(i);
        i++;
      }
    }
    return result;
  }

  TypstRange trimRange(int start, int end) {
    start = trivia(start, end);
    while (end > start && whitespace(end - 1)) {
      end--;
    }
    return TypstRange(start, end);
  }

  TypstArg? argument(TypstRange range) {
    final colons = delimiters(range.start, range.end, ':');
    if (colons.isEmpty) return null;
    final colon = colons.first;
    final name = source.substring(range.start, colon).trim();
    if (!RegExp(r'^[a-zA-Z_][\w-]*$').hasMatch(name)) return null;
    final value = trimRange(colon + 1, range.end);
    List<TypstRange>? entries;
    if (value.start < value.end &&
        source[value.start] == '(' &&
        balanced(value.start) == value.end) {
      final commas = delimiters(value.start + 1, value.end - 1, ',');
      if (commas.isNotEmpty &&
          delimiters(value.start + 1, value.end - 1, ':').isEmpty) {
        entries = [];
        var start = value.start + 1;
        for (final end in [...commas, value.end - 1]) {
          final entry = trimRange(start, end);
          if (entry.start < entry.end) entries.add(entry);
          start = end + 1;
        }
      }
    }
    return TypstArg(name: name, range: range, value: value, entries: entries);
  }

  late TypstChild Function(TypstRange) child;
  late void Function(int, int, List<TypstArg>, List<TypstChild>) parts;
  parts = (start, end, args, children) {
    var partStart = start;
    for (final partEnd in [...delimiters(start, end, ','), end]) {
      final range = trimRange(partStart, partEnd);
      partStart = partEnd + 1;
      if (range.start == range.end) continue;
      if (source.startsWith('..', range.start)) throw spread;
      final arg = argument(range);
      if (arg != null) {
        args.add(arg);
      } else {
        children.add(child(range));
      }
    }
  };
  child = (range) {
    final start = range.start;
    if (source[start] == '[') {
      final end = balanced(start);
      if (end != range.end) throw code;
      return TypstChild(
        kind: TypstChildKind.cell,
        range: range,
        body: TypstRange(start + 1, end - 1),
      );
    }
    final match = RegExp(
      r'^table\.(cell|header|footer|hline|vline)\(',
    ).firstMatch(source.substring(start, range.end));
    if (match == null) throw code;
    final kind = TypstChildKind.values.byName(match.group(1)!);
    final open = start + match.end - 1;
    final close = balanced(open);
    if (close > range.end) throw unclosed;
    final args = <TypstArg>[];
    final children = <TypstChild>[];
    try {
      parts(open + 1, close - 1, args, children);
    } on String catch (error) {
      if (kind == TypstChildKind.cell && error == code) throw bodyError;
      rethrow;
    }
    TypstRange? body;
    if (kind == TypstChildKind.cell) {
      for (final arg in args) {
        if (['colspan', 'rowspan', 'x', 'y'].contains(arg.name) &&
            !RegExp(
              r'^\d+$',
            ).hasMatch(source.substring(arg.value.start, arg.value.end))) {
          throw numberError;
        }
      }
      if (children.length == 1 &&
          children.single.kind == TypstChildKind.cell &&
          children.single.body != null &&
          close == range.end) {
        body = children.single.body;
      } else if (children.isEmpty &&
          close < range.end &&
          source[close] == '[' &&
          balanced(close) == range.end) {
        body = TypstRange(close + 1, range.end - 1);
      } else {
        throw bodyError;
      }
      children.clear();
    } else if (close != range.end) {
      throw code;
    }
    return TypstChild(
      kind: kind,
      range: range,
      args: args,
      body: body,
      children: children,
    );
  };

  try {
    var start = 0;
    while (start < length && whitespace(start)) {
      start++;
    }
    final marker = RegExp(
      r'^(?:[-+] |\d+\. )',
    ).firstMatch(source.substring(start));
    if (marker != null) {
      start += marker.end;
      while (start < length && whitespace(start)) {
        start++;
      }
    }
    if (!source.startsWith('#table(', start)) {
      return (table: null, reason: notTable);
    }
    final end = balanced(start + 6);
    if (source.substring(end).trim().isNotEmpty) {
      return (table: null, reason: notTable);
    }
    final args = <TypstArg>[];
    final children = <TypstChild>[];
    parts(start + 7, end - 1, args, children);
    var columns = 1;
    TypstRange? columnsValue;
    List<TypstRange>? columnEntries;
    for (final arg in args) {
      if (arg.name != 'columns') continue;
      columnsValue = arg.value;
      columnEntries = arg.entries;
      if (columnEntries != null && columnEntries.isNotEmpty) {
        columns = columnEntries.length;
      } else {
        final value = source.substring(arg.value.start, arg.value.end);
        if (!RegExp(r'^\d+$').hasMatch(value)) throw columnsError;
        columns = int.tryParse(value) ?? 0;
        if (columns < 1) throw columnsError;
      }
    }
    return (
      table: TypstTable(
        source: source,
        range: TypstRange(start, end),
        args: args,
        children: children,
        columns: columns,
        columnsValue: columnsValue,
        columnEntries: columnEntries,
      ),
      reason: null,
    );
  } on String catch (reason) {
    return (table: null, reason: reason);
  }
}

enum TypstGroup { header, body, footer }

/// A cell of the placed grid. [child] is null for a filler: an empty slot Typst adds.
class PlacedCell {
  const PlacedCell({required this.child, required this.row, required this.column, required this.rowSpan, required this.colSpan, required this.group});
  final TypstChild? child; // a `[a]` or `table.cell(...)` child (the inner one inside a header or footer)
  final int row;
  final int column;
  final int rowSpan;
  final int colSpan;
  final TypstGroup group;
}

class TypstGrid {
  const TypstGrid({required this.cells, required this.rows, required this.columns, required this.namesRow});
  final List<PlacedCell> cells; // sorted by row, then column; fillers included
  final int rows;
  final int columns;
  final int namesRow; // last row of the first header; 0 when the table has no header
}

class TypstTableModel {
  const TypstTableModel({required this.table, required this.grid});
  final TypstTable table;
  final TypstGrid grid;
}

({TypstGrid? grid, String? reason}) placeTypstTable(TypstTable table) => throw UnimplementedError();

/// parseTypstTable + placeTypstTable; the first failure's reason.
({TypstTableModel? model, String? reason}) loadTypstTable(String source) => throw UnimplementedError();
