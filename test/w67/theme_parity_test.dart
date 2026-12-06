import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

Future<Directory> _project() async {
  final dir = await Directory.systemTemp.createTemp('w67_theme_');
  addTearDown(() => deleteTempDir(dir));
  await Directory('${dir.path}/_system').create();
  await File('typst/vault/theme.typ').copy('${dir.path}/_system/theme.typ');
  await File('${dir.path}/a.typ').writeAsString(
    '#import "/_system/theme.typ": document\n'
    '#show: document\n'
    '= Title\n#link("https://example.com")[Site]\n',
  );
  return dir;
}

Future<String> _numbering(Directory dir, List<String> inputs) async {
  final result = await Process.run('typst', [
    'query',
    '--root', dir.path,
    for (final i in inputs) ...['--input', i],
    '${dir.path}/a.typ',
    'heading',
    '--field', 'numbering',
    '--one',
  ]);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  return result.stdout.toString().trim();
}

Future<String> _svg(Directory dir, List<String> inputs) async {
  final result = await Process.run('typst', [
    'compile',
    '--root', dir.path,
    for (final i in inputs) ...['--input', i],
    '${dir.path}/a.typ',
    '${dir.path}/out-{p}.svg',
  ]);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  final first = dir.listSync().whereType<File>().firstWhere(
    (f) => f.path.contains('/out-'),
  );
  return first.readAsString();
}

void main() {
  test('preview branch has no heading numbers, PDF branch keeps them', () async {
    final dir = await _project();
    expect(await _numbering(dir, ['tylog-page-width=360']), 'null');
    expect(await _numbering(dir, []), '"1.1"');
  });

  test('links are drawn in the link colour in both branches', () async {
    final dir = await _project();
    expect(await _svg(dir, ['tylog-page-width=360']), contains('#1a56c4'));
    expect(await _svg(dir, []), contains('#1a56c4'));
  });
}
