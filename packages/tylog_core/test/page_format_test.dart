import 'dart:io';

import 'package:test/test.dart';
import 'package:tylog_core/page_format.dart';

const _header = '''#import "/_system/tylog.typ" as tylog

#show: tylog.note.with(
  id: "2023-10-30",
  title: "2023-10-30",
  kind: "daily",
  tags: (),
)
''';

String _page(String body) => '$_header\n$body\n';

PageFormatFinding _only(List<PageFormatFinding> findings, String code) =>
    findings.singleWhere((f) => f.code == code);

String _fixAll(String source, List<PageFormatFinding> findings) =>
    applyPageFixes(source, findings).$1;

Future<ProcessResult> _compile(String source) async {
  final vault = await Directory.systemTemp.createTemp('tylog_page_format_');
  addTearDown(() => vault.delete(recursive: true));
  await Directory('${vault.path}/_system').create();
  await File(
    '../../typst/tylog/lib.typ',
  ).copy('${vault.path}/_system/tylog.typ');
  final page = File('${vault.path}/daily/day.typ');
  await page.create(recursive: true);
  await page.writeAsString(source);
  return Process.run('typst', [
    'compile',
    '--root',
    vault.path,
    page.path,
    '${vault.path}/out.pdf',
  ]);
}

void main() {
  group('firstTypstError', () {
    test('reads the first error line and message', () {
      expect(
        firstTypstError('notes/a.typ:12:5: error: unclosed delimiter\n'),
        (line: 12, message: 'unclosed delimiter'),
      );
    });

    test('handles a Windows path', () {
      expect(
        firstTypstError(r'C:\vault\notes\a.typ:3:1: error: expected comma'),
        (line: 3, message: 'expected comma'),
      );
    });

    test('skips warnings and returns null for warnings only', () {
      expect(
        firstTypstError('notes/a.typ:2:1: warning: caution\nnotes/a.typ:4:2: error: broken'),
        (line: 4, message: 'broken'),
      );
      expect(firstTypstError('notes/a.typ:2:1: warning: caution'), isNull);
    });

    test('returns the first of multiple errors', () {
      expect(
        firstTypstError('a.typ:1:1: error: first\na.typ:2:1: error: second'),
        (line: 1, message: 'first'),
      );
    });

    test('skips hints and blank lines', () {
      expect(
        firstTypstError('\n  hint: try this\n\nnotes/a.typ:6:2: error: failed\n'),
        (line: 6, message: 'failed'),
      );
      expect(firstTypstError(''), isNull);
    });

    test('uses the last two numeric path segments before error', () {
      expect(
        firstTypstError('notes/a:2:3.typ:7:9: error: x'),
        (line: 7, message: 'x'),
      );
    });

    test('trims trailing message spaces and keeps embedded colon text', () {
      expect(
        firstTypstError('a.typ:1:1: error: expected: value   '),
        (line: 1, message: 'expected: value'),
      );
    });
  });

  test('a pipe table without a rule row becomes one Typst table', () {
    final source = _page(
      '''- waterproof jacket
  - |brand|model|shop|price|
|Under Armour|UA Storm|#tylog.ref-note("20261113-105723-el-corte-ingl-s")[El Corte Inglés]|000|
|Lafuma|Aeon Hiking Jacket| #tylog.ref-note("20261113-105723-decathlon")[Decathlon] ||''',
    );
    final finding = _only(pageFormatFindings(source), 'markdown-table');
    expect(finding.original.split('\n'), hasLength(3));
    expect(finding.fix, startsWith('  - #table(\n'));
    expect(finding.fix, contains('columns: 4'));
    expect(
      finding.fix,
      contains('[#tylog.ref-note("20261113-105723-decathlon")[Decathlon]]'),
    );
    expect(finding.fix, contains('[Lafuma], [Aeon Hiking Jacket]'));
  });

  test('a pipe table with a rule row gets a bold header', () {
    final source = _page('''| a | b |
|---|---|

| 1 | 2 |''');
    final fix = _only(pageFormatFindings(source), 'markdown-table').fix!;
    expect(fix, contains('[*a*], [*b*]'));
    expect(fix, contains('[1], [2]'));
    expect(fix, isNot(contains('---')));
  });

  test('Logseq and Markdown tasks become TyLog tasks', () {
    final source = _page('''- DONE Салат "разлапистый"
- LATER buy milk
- [ ] встретиться с Дашей
- [x] поехать в аэропорт''');
    final findings = pageFormatFindings(source, stem: '2023-02-09');
    final tasks = findings.where((f) => f.code == 'markdown-task').toList();
    expect(tasks, hasLength(4));
    expect(
      tasks[0].fix,
      r'- #tylog.task(id: "2023-02-09-l10", text: "Салат \"разлапистый\"", status: "done")',
    );
    expect(tasks[1].fix, contains('status: "todo"'));
    expect(tasks[2].fix, contains('text: "встретиться с Дашей"'));
    expect(tasks[3].fix, contains('status: "done"'));
  });

  test('Markdown headings, links, bold, breaks and star bullets', () {
    final source = _page('''## Plan
see [docs](https://example.org/a) and **this**<br>next
* loose bullet
*bold* stays''');
    final findings = pageFormatFindings(source);
    expect(_only(findings, 'markdown-heading').fix, '== Plan');
    expect(
      _only(findings, 'markdown-inline').fix,
      r'see #link("https://example.org/a")[docs] and *this*\ next',
    );
    expect(_only(findings, 'star-bullet').fix, '- loose bullet');
    expect(findings.where((f) => f.line == 13), isEmpty);
  });

  test('text inside code and strings is never touched', () {
    final source = _page(
      r'''- #tylog.task(id: "t1", text: "**14:06** [Intro](https://x.org)", status: "todo")
#link("https://www.youtube.com/@JayAnAm")[https:\/\/www.youtube.com\/\@JayAnAm]
```
## not a heading | a | b |
```''',
    );
    expect(pageFormatFindings(source), isEmpty);
  });

  test('plus bullets are flagged only on imported pages', () {
    const body = '''+ ☐ Создание заявки
+ ☐ Редактирование заявки''';
    expect(pageFormatFindings(_page(body)), isEmpty);
    final imported = _page(body).replaceFirst(
      'tags: (),',
      'tags: (),\n  properties: ("import_format": "logseq"),',
    );
    final finding = _only(pageFormatFindings(imported), 'plus-bullet');
    expect(finding.fix, '- ☐ Создание заявки\n- ☐ Редактирование заявки');
  });

  test('escaped bullets are unescaped only at line start', () {
    final source = _page(r'''\- x
  \- y
a \- b''');
    final findings = pageFormatFindings(source);
    expect(findings.where((f) => f.code == 'escaped-bullet'), hasLength(2));
    expect(findings.firstWhere((f) => f.code == 'escaped-bullet').fix, '- x');
    expect(
      findings
          .singleWhere((f) => f.code == 'escaped-bullet' && f.fix == '  - y')
          .fix,
      '  - y',
    );
  });

  test('wiki links and dangling links resolve only to one page', () {
    final source = _page('''see [[Malinki]] and [[Nowhere]]
- #tylog.ref-note("md-dune")[Dune]''');
    String? suggest(String target) => switch (target) {
      'Malinki' => 'id-malinki',
      'md-dune' => 'md-dune-2',
      _ => null,
    };
    final findings = pageFormatFindings(
      source,
      linkResolves: (target) => target != 'md-dune',
      suggestTarget: suggest,
    );
    expect(
      _only(findings, 'markdown-inline').fix,
      'see #tylog.ref-note("id-malinki")[Malinki] and [[Nowhere]]',
    );
    expect(
      _only(findings, 'dangling-link').fix,
      '- #tylog.ref-note("md-dune-2")[Dune]',
    );
  });

  test('a URL glued to a call is split so the page compiles', () async {
    final source = _page(
      r' https://share.google/KpTDZ#tylog.attachment("/a.m4a", kind: "audio")[a.m4a]',
    );
    expect((await _compile(source)).exitCode, isNot(0));
    final finding = _only(pageFormatFindings(source), 'glued-link');
    final fixed = applyPageFix(source, finding)!;
    expect(fixed, contains('KpTDZ #tylog.attachment('));
    final result = await _compile(fixed);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('a fix whose lines changed since the check is not applied', () {
    final source = _page('## Plan');
    final finding = _only(pageFormatFindings(source), 'markdown-heading');
    expect(applyPageFix(source.replaceFirst('Plan', 'Plans'), finding), isNull);
  });

  test('a page with every known mistake compiles after all fixes', () async {
    final source = _page('''## Plan
- DONE Салат
- [ ] встретиться
see [docs](https://example.org/a) and **this**<br>next
* loose bullet
|brand|shop|
|a|#tylog.ref-note("x")[X]|
 https://share.google/K#tylog.attachment("/a.m4a", kind: "audio")[a]''');
    final findings = pageFormatFindings(source, stem: 'day');
    expect(findings.map((f) => f.code).toSet(), {
      'markdown-heading',
      'markdown-task',
      'markdown-inline',
      'star-bullet',
      'markdown-table',
      'glued-link',
    });
    final fixed = _fixAll(source, findings);
    expect(pageFormatFindings(fixed, stem: 'day'), isEmpty);
    final result = await _compile(fixed);
    expect(result.exitCode, 0, reason: '${result.stderr}\n$fixed');
  });
}
