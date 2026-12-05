import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  test('parses nodes, labels and labelled edges', () {
    final diagram = parseFlowchart(
      'flowchart TD\n  A[Start] --> B{Is it?}\n  B -->|Yes| C[OK]\n  B -- No --> D[End]',
    );

    expect(diagram.kind, 'flowchart');
    expect(diagram.direction, 'TD');
    expect(diagram.nodes, const [
      MermaidNode('A', 'Start'),
      MermaidNode('B', 'Is it?', shape: 'diamond'),
      MermaidNode('C', 'OK'),
      MermaidNode('D', 'End'),
    ]);
    expect(diagram.edges, const [
      MermaidEdge(from: 'A', to: 'B'),
      MermaidEdge(from: 'B', to: 'C', label: 'Yes'),
      MermaidEdge(from: 'B', to: 'D', label: 'No'),
    ]);
  });

  test('parses graph direction', () {
    expect(parseFlowchart('graph LR\nA-->B').direction, 'LR');
  });

  test('normalizes TB to TD', () {
    expect(parseFlowchart('flowchart TB\nA-->B').direction, 'TD');
  });

  test('defaults direction when the header omits it', () {
    expect(parseFlowchart('flowchart\nA-->B').direction, 'TD');
  });

  test('parses a dashed arrow', () {
    expect(parseFlowchart('A -.-> B').edges, const [
      MermaidEdge(from: 'A', to: 'B', style: 'dashed'),
    ]);
  });

  test('parses a labelled dashed arrow', () {
    expect(parseFlowchart('A -. Yes .-> B').edges, const [
      MermaidEdge(from: 'A', to: 'B', label: 'Yes', style: 'dashed'),
    ]);
  });

  test('parses a double-line arrow as solid', () {
    expect(parseFlowchart('A ==> B').edges, const [
      MermaidEdge(from: 'A', to: 'B'),
    ]);
  });

  test('parses a labelled double-line arrow', () {
    expect(parseFlowchart('A == Yes ==> B').edges, const [
      MermaidEdge(from: 'A', to: 'B', label: 'Yes'),
    ]);
  });

  test('parses an edge without a head', () {
    expect(parseFlowchart('A --- B').edges, const [
      MermaidEdge(from: 'A', to: 'B', head: 'none'),
    ]);
  });

  test('parses a dashed edge without a head', () {
    expect(parseFlowchart('A -.- B').edges, const [
      MermaidEdge(from: 'A', to: 'B', head: 'none', style: 'dashed'),
    ]);
  });

  test('parses a chain as adjacent edges', () {
    expect(parseFlowchart('A --> B --> C').edges, const [
      MermaidEdge(from: 'A', to: 'B'),
      MermaidEdge(from: 'B', to: 'C'),
    ]);
  });

  test('skips comments and blank lines', () {
    final diagram = parseFlowchart('\n%% note\n\nA --> B');
    expect(diagram.nodes.map((node) => node.id), ['A', 'B']);
  });

  test('accepts a trailing semicolon', () {
    expect(parseFlowchart('A --> B;').edges, const [
      MermaidEdge(from: 'A', to: 'B'),
    ]);
  });

  test('an explicit label replaces a bare reference label', () {
    final diagram = parseFlowchart('A[One] --> B\nA --> C');
    expect(diagram.nodes.first, const MermaidNode('A', 'One'));
  });

  test('reports unsupported statements with line and trimmed text', () {
    expect(
      () => parseFlowchart('flowchart TD\nA-->B\nsubgraph X'),
      throwsA(
        isA<MermaidParseError>()
            .having((error) => error.line, 'line', 3)
            .having((error) => error.text, 'text', 'subgraph X'),
      ),
    );
  });

  test('skips styling statements after the header (real vault fence)', () {
    final diagram = parseFlowchart(
      'flowchart LR\nA:::hot-->B(Bee):::cold\nclassDef blue fill:#66deff,stroke:#000\nclass A blue\nstyle B fill:#f9f\nlinkStyle 0 stroke:#f00\nclick A callback',
    );
    expect(diagram.nodes.map((node) => node.id), ['A', 'B']);
    expect(diagram.edges, hasLength(1));
  });

  test('rejects style statements', () {
    expect(
      () => parseFlowchart('style A fill:#f9f'),
      throwsA(isA<MermaidParseError>()),
    );
  });

  test('rejects ampersand node lists', () {
    expect(
      () => parseFlowchart('A & B --> C'),
      throwsA(isA<MermaidParseError>()),
    );
  });

  test('rejects a non-flowchart header', () {
    expect(
      () => parseFlowchart('pie title X'),
      throwsA(
        isA<MermaidParseError>()
            .having((error) => error.line, 'line', 1)
            .having((error) => error.text, 'text', 'pie title X'),
      ),
    );
  });
}
