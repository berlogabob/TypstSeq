import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/thesis/project_build.dart';
import 'package:tylog_core/tylog_core.dart' show TypstProject;

import 'fixtures/typst_project.dart';

void main() {
  const project = TypstProject(
    root: 'projects/thesis',
    main: 'thesis/main.typ',
  );

  test('the project directory is where the main file is', () {
    expect(projectDir(project), 'projects/thesis/thesis');
    expect(projectDir(const TypstProject(root: 'p', main: 'main.typ')), 'p');
  });

  test('requested files map under the project directory, never outside', () {
    const dir = 'projects/thesis/thesis';
    expect(projectFilePath(dir, 'template.typ'), '$dir/template.typ');
    expect(projectFilePath(dir, '/chapters/a.typ'), '$dir/chapters/a.typ');
    expect(projectFilePath(dir, '../x.typ'), isNull);
    expect(projectFilePath(dir, '/../../_system/tylog.typ'), isNull);
    expect(projectFilePath(dir, ''), isNull);
  });

  test('the fixture compiles; the final build drops draft notes', () async {
    if ((await Process.run('typst', ['--version'])).exitCode != 0) return;
    final dir = await Directory.systemTemp.createTemp('typst-project');
    addTearDown(() => dir.delete(recursive: true));
    for (final entry in typstProjectFixture.entries) {
      final file = File('${dir.path}/${entry.key}');
      await file.parent.create(recursive: true);
      await file.writeAsString(entry.value);
    }
    Future<String> build(bool finalBuild) async {
      final out = '${dir.path}/${finalBuild ? 'final' : 'draft'}.pdf';
      final result = await Process.run('typst', [
        'compile',
        if (finalBuild) ...['--input', 'final=true'],
        '${dir.path}/main.typ',
        out,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      return out;
    }

    final draft = await File(await build(false)).length();
    final finalPdf = await File(await build(true)).length();
    expect(finalPdf, lessThan(draft), reason: 'the draft note is 900 words');
  });
}
