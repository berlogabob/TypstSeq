import 'dart:typed_data';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_flutter/src/widgets/typst_view.dart';

void main() {
  test('all-white opaque SVG raster has no content', () {
    final rgba = Uint8List.fromList([255, 255, 255, 255]);

    expect(svgRasterHasContent(rgba), isFalse);
  });

  test('all-transparent SVG raster has no content', () {
    final rgba = Uint8List.fromList([0, 0, 0, 0]);

    expect(svgRasterHasContent(rgba), isFalse);
  });

  test('SVG raster with a dark pixel has content', () {
    final rgba = Uint8List.fromList([255, 255, 255, 255, 0, 0, 0, 255]);

    expect(svgRasterHasContent(rgba), isTrue);
  });

  testWidgets('a full text page of glyph <use>s loads once inlined', (
    tester,
  ) async {
    final uses = List.generate(
      1200,
      (i) =>
          '<use xlink:href="#g1" x="${i % 40}" y="${i ~/ 40}" fill="#000000" fill-rule="nonzero"/>',
    ).join();
    final svg =
        '<svg viewBox="0 0 100 100" width="100pt" height="100pt" '
        'xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
        '<g>$uses</g><defs><symbol id="g1" overflow="visible">'
        '<path d="M 0 0h 1v 1h -1Z "/></symbol></defs></svg>';
    await tester.runAsync(() async {
      await expectLater(
        vg.loadPicture(SvgStringLoader(svg), null),
        throwsA(isA<StateError>()),
      );
      final inlined = inlineTypstGlyphUses(svg);
      expect(inlined, isNot(contains('<use')));
      expect(inlined, contains('transform="translate(39 29)" fill="#000000"'));
      final info = await vg.loadPicture(SvgStringLoader(inlined), null);
      info.picture.dispose();
    });
  });

  test('a short page keeps its <use>s', () {
    const svg = '<use xlink:href="#g1" x="1" y="0"/>';
    expect(inlineTypstGlyphUses(svg), svg);
  });
}
