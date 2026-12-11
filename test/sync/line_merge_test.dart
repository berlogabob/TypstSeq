import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/nextcloud_sync/line_merge.dart';

String? merge(
  String local,
  String remote, {
  String path = 'daily/2026/12/2026-12-11.typ',
}) {
  final bytes = mergeAddedLines(
    local: utf8.encode(local),
    remote: utf8.encode(remote),
    path: path,
  );
  return bytes == null ? null : utf8.decode(bytes);
}

void main() {
  const head = '#show: tylog.note.with(id: "2026-12-11", kind: "daily")\n\n';

  test('two devices adding entries to one daily keep both, in time order', () {
    // 2026-12-11: the PC added 17:38, the A24 17:45 to a fresh daily.
    expect(
      merge(
        '$head- 17:38 student Petya /loan esp32\n',
        '$head- 17:45 https://example.org/article\n',
      ),
      '$head- 17:38 student Petya /loan esp32\n- 17:45 https://example.org/article\n',
    );
    expect(
      merge(
        '$head- 17:45 https://example.org/article\n',
        '$head- 17:38 student Petya /loan esp32\n',
      ),
      '$head- 17:38 student Petya /loan esp32\n- 17:45 https://example.org/article\n',
      reason: 'the order does not depend on which side is local',
    );
  });

  test('additions in different places are all kept', () {
    expect(
      merge(
        '$head- 09:00 a\n- 10:00 b\n- 12:00 local\n',
        '$head- 09:00 a\n- 09:30 remote\n- 10:00 b\n',
      ),
      '$head- 09:00 a\n- 09:30 remote\n- 10:00 b\n- 12:00 local\n',
    );
  });

  test('an entry with continuation lines moves as one', () {
    expect(
      merge(
        '$head- 08:00 x\n- 11:00 local\n  more local\n',
        '$head- 08:00 x\n- 10:00 remote\n  more remote\n',
      ),
      '$head- 08:00 x\n- 10:00 remote\n  more remote\n- 11:00 local\n  more local\n',
    );
  });

  test('the same entry on both sides is kept once', () {
    expect(
      merge(
        '$head- 10:00 same\n- 11:00 local\n',
        '$head- 10:00 same\n- 12:00 remote\n',
      ),
      '$head- 10:00 same\n- 11:00 local\n- 12:00 remote\n',
    );
  });

  test('a line changed differently on both sides stays a conflict', () {
    expect(
      merge(
        '#show: tylog.note.with(title: "Local")\n- 10:00 a\n',
        '#show: tylog.note.with(title: "Remote")\n- 10:00 a\n',
      ),
      isNull,
    );
    expect(
      merge(
        '$head- one\n- local paragraph\n',
        '$head- one\n- remote paragraph\n',
      ),
      isNull,
      reason: 'untimed lines at the same place are a real disagreement',
    );
  });

  test('machine files, binary and mixed line endings are never merged', () {
    expect(
      merge('{"a":1}\n', '{"b":2}\n', path: '_system/reading/x.json'),
      isNull,
    );
    expect(merge('a\n', 'b\n', path: 'assets/photo.png'), isNull);
    expect(merge('$head- 10:00 a\r\n', '$head- 11:00 b\n'), isNull);
    expect(
      mergeAddedLines(local: [0xff, 0xfe], remote: [0x41], path: 'notes/x.typ'),
      isNull,
    );
  });

  test('CRLF files merge and keep CRLF', () {
    expect(
      merge(
        '${head.replaceAll('\n', '\r\n')}- 10:00 a\r\n',
        '${head.replaceAll('\n', '\r\n')}- 11:00 b\r\n',
      ),
      '${head.replaceAll('\n', '\r\n')}- 10:00 a\r\n- 11:00 b\r\n',
    );
  });
}
