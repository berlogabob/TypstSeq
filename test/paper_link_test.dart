import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/pdf/paper_link.dart';
import 'package:tylog_core/models.dart';

void main() {
  const pdfPath = 'projects/thesis/articles/a.pdf';

  NoteRef paper(
    String path, {
    List<String> refs = const [],
    Map<String, Object?> properties = const {},
  }) => NoteRef(
    id: path,
    path: 'papers/$path.typ',
    title: path,
    kind: 'paper',
    outgoingLinks: const [],
    fileRefs: refs,
    properties: properties,
  );

  VaultIndex index(List<NoteRef> notes) => VaultIndex(
    notesByPath: {for (final note in notes) note.path: note},
    backlinksByTarget: const {},
  );

  test('returns every paper page attaching the PDF', () {
    final result = paperPagesForPdf(
      index([
        paper('a', refs: const [pdfPath]),
        paper('b', refs: const [pdfPath]),
      ]),
      pdfPath,
    );
    expect(result.map((note) => note.id), ['a', 'b']);
  });

  test('pdf-primary selects only its paper page', () {
    final result = paperPagesForPdf(
      index([
        paper('a', refs: const [pdfPath]),
        paper(
          'b',
          refs: const [pdfPath],
          properties: const {'pdf-primary': pdfPath},
        ),
      ]),
      pdfPath,
    );
    expect(result.map((note) => note.id), ['b']);
  });

  test('does not return non-paper notes', () {
    final result = paperPagesForPdf(
      index([
        NoteRef(
          id: 'note',
          path: 'notes/note.typ',
          title: 'note',
          outgoingLinks: const [],
          fileRefs: const [pdfPath],
        ),
      ]),
      pdfPath,
    );
    expect(result, isEmpty);
  });

  test('matches file references with or without a leading slash', () {
    expect(
      paperPagesForPdf(
        index([
          paper('slash', refs: const ['/projects/thesis/articles/a.pdf']),
        ]),
        pdfPath,
      ).map((note) => note.id),
      ['slash'],
    );
    expect(
      paperPagesForPdf(
        index([
          paper('plain', refs: const [pdfPath]),
        ]),
        '/$pdfPath',
      ).map((note) => note.id),
      ['plain'],
    );
  });
}
