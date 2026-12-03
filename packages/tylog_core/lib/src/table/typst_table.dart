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
  const TypstArg({required this.name, required this.range, required this.value, this.entries});
  final String name;
  final TypstRange range;
  final TypstRange value;
  final List<TypstRange>? entries;
}

/// One child of `#table(...)` or of `table.header(...)` / `table.footer(...)`.
/// [range] covers the whole child (`[a]`, `table.cell(colspan: 2)[b]`, `table.header(...)`).
class TypstChild {
  const TypstChild({required this.kind, required this.range, this.args = const [], this.body, this.children = const []});
  final TypstChildKind kind;
  final TypstRange range;
  final List<TypstArg> args;   // named arguments of the call; empty for `[a]`
  final TypstRange? body;      // inside the brackets of a cell; null for the other kinds
  final List<TypstChild> children; // cells of a header or footer
}

class TypstTable {
  const TypstTable({required this.source, required this.range, required this.args, required this.children, required this.columns, this.columnsValue, this.columnEntries});
  final String source;          // the string that was parsed; every range points into it
  final TypstRange range;       // `#table(` up to and including the closing `)`
  final List<TypstArg> args;    // the named arguments of the table, `columns` included
  final List<TypstChild> children;
  final int columns;            // number of columns (1 when `columns:` is absent)
  final TypstRange? columnsValue; // the value of `columns:`; null when absent
  final List<TypstRange>? columnEntries; // entries of a tuple `columns:`; null for an int or absent
}

({TypstTable? table, String? reason}) parseTypstTable(String source) => throw UnimplementedError();
