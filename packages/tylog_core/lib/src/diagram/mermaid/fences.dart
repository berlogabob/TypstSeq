typedef MermaidFence = ({int index, String body, int endOffset});
List<MermaidFence> mermaidFences(String text) {
  final fences = <MermaidFence>[];
  // Logseq imports put fences inside list items: `- ```mermaid` ... `  ````.
  final fenceLine = RegExp(r'^[ \t]*(?:[-+*][ \t]+)?(`{3,})([^`]*)$');
  int? outerLength;
  int? innerLength;
  var isMermaid = false;
  var bodyStart = 0;
  var lineStart = 0;

  while (lineStart < text.length) {
    final newline = text.indexOf('\n', lineStart);
    final lineEnd = newline == -1 ? text.length : newline;
    final nextLine = newline == -1 ? text.length : newline + 1;
    final contentEnd = lineEnd > lineStart && text.codeUnitAt(lineEnd - 1) == 13
        ? lineEnd - 1
        : lineEnd;
    final match = fenceLine.firstMatch(text.substring(lineStart, contentEnd));
    if (match != null) {
      final length = match.group(1)!.length;
      final info = match.group(2)!;
      if (outerLength == null) {
        outerLength = length;
        isMermaid = RegExp(r'^mermaid[ \t]*$').hasMatch(info);
        bodyStart = nextLine;
      } else if (innerLength != null) {
        if (info.isEmpty && length >= innerLength) innerLength = null;
      } else if (info.isEmpty && length >= outerLength) {
        if (isMermaid) {
          var bodyEnd = lineStart;
          if (bodyEnd > bodyStart && text.codeUnitAt(bodyEnd - 1) == 10) {
            bodyEnd--;
            if (bodyEnd > bodyStart && text.codeUnitAt(bodyEnd - 1) == 13) {
              bodyEnd--;
            }
          }
          fences.add((
            index: fences.length,
            body: text.substring(bodyStart, bodyEnd),
            endOffset: nextLine,
          ));
        }
        outerLength = null;
      } else if (isMermaid && info.isNotEmpty) {
        innerLength = length;
      }
    }
    lineStart = nextLine;
  }
  return fences;
}

String linkBoardUnderFence(String text, int fenceIndex, String link) {
  final offset = mermaidFences(text)[fenceIndex].endOffset;
  if (offset < text.length) {
    final newline = text.indexOf('\n', offset);
    var lineEnd = newline == -1 ? text.length : newline;
    if (lineEnd > offset && text.codeUnitAt(lineEnd - 1) == 13) lineEnd--;
    if (text.substring(offset, lineEnd) == link) return text;
  }
  final separator = offset > 0 && text.codeUnitAt(offset - 1) != 10 ? '\n' : '';
  return '${text.substring(0, offset)}$separator$link\n${text.substring(offset)}';
}

/// The line written under a converted fence: a Typst link whose `board:` target
/// the app routes to the board screen; it prints as plain text.
String boardLinkLine(String id, String title) =>
    '#link("board:$id")[Board: $title]'; // shortcut: id/title are [A-Za-z0-9 -] by construction, no escaping
