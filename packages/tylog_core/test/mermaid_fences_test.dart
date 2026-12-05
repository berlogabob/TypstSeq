import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  test('finds a Mermaid fence and its closing line offset', () {
    const text = 'a\n```mermaid\nflowchart TD\nA-->B\n```\nb\n';
    final endOffset = text.indexOf('b\n');

    expect(mermaidFences(text), [
      (index: 0, body: 'flowchart TD\nA-->B', endOffset: endOffset),
    ]);
  });

  test('indexes two Mermaid fences from zero', () {
    const text = '```mermaid\nA\n```\n```mermaid\nB\n```';

    expect(mermaidFences(text), [
      (index: 0, body: 'A', endOffset: 17),
      (index: 1, body: 'B', endOffset: text.length),
    ]);
  });

  test('skips a Dart fence between Mermaid fences', () {
    const text =
        '```mermaid\nA\n```\n```dart\nignored\n```\n```mermaid\nB\n```';

    expect(mermaidFences(text), [
      (index: 0, body: 'A', endOffset: 17),
      (index: 1, body: 'B', endOffset: text.length),
    ]);
  });

  test('uses the text length when the closing line has no newline', () {
    const text = '```mermaid\nA\n```';

    expect(mermaidFences(text), [
      (index: 0, body: 'A', endOffset: text.length),
    ]);
  });

  test('does not return an unclosed fence', () {
    expect(mermaidFences('```mermaid\nA'), isEmpty);
  });

  test('requires a closing fence at least as long as the opener', () {
    const text = '````mermaid\nA\n```\nB\n````';

    expect(mermaidFences(text), [
      (index: 0, body: 'A\n```\nB', endOffset: text.length),
    ]);
  });

  test('does not match a longer language name', () {
    expect(mermaidFences('```mermaidx\nA\n```'), isEmpty);
  });
}
