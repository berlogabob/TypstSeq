import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

Map<String, List<int>> _files(Map<String, String> files) => {
  for (final e in files.entries) e.key: utf8.encode(e.value),
};

void main() {
  group('parseGitHubRepo', () {
    test('reads owner/name from repository pages', () {
      expect(
        parseGitHubRepo('https://github.com/ggml-org/llama.cpp')?.slug,
        'ggml-org/llama.cpp',
      );
      expect(
        parseGitHubRepo('https://github.com/godot-rust/gdext/pull/1415')?.slug,
        'godot-rust/gdext',
      );
      expect(parseGitHubRepo('https://www.github.com/a/b.git')?.slug, 'a/b');
      expect(
        parseGitHubRepo('berlogabob/TypstSeq')?.slug,
        'berlogabob/TypstSeq',
      );
    });

    test('ignores pages that are not repositories', () {
      expect(parseGitHubRepo('https://github.com/topics/rust'), isNull);
      expect(parseGitHubRepo('https://github.com/settings/tokens'), isNull);
      expect(parseGitHubRepo('https://github.com/someone'), isNull);
      expect(parseGitHubRepo('https://gitlab.com/a/b'), isNull);
      expect(parseGitHubRepo('not a url'), isNull);
      expect(parseGitHubRepo(null), isNull);
    });

    test('a note names its repo by github, then url', () {
      expect(
        repoOfProperties({
          'github': 'a/b',
          'url': 'https://github.com/c/d',
        })?.slug,
        'a/b',
      );
      expect(
        repoOfProperties({'url': 'https://github.com/c/d/issues/3'})?.slug,
        'c/d',
      );
      expect(repoOfProperties({'url': 'https://example.com'}), isNull);
      expect(
        repoMapPath(const GitHubRepoRef('c', 'd')),
        '_system/derived/repo-map@1/c__d.json',
      );
    });
  });

  group('buildRepoMap', () {
    final repo = _files({
      'README.md': '# Demo\n\n## Install\n',
      'pubspec.yaml': 'name: demo\n',
      'lib/main.dart':
          "import 'package:demo/models/note.dart';\nimport 'package:flutter/material.dart';\nimport 'src/util.dart';\n\nvoid main() {\n}\n",
      'lib/models/note.dart':
          "import 'dart:convert';\n\nclass Note {\n}\n\nenum Kind { a }\n",
      'lib/src/util.dart':
          "import '../models/note.dart';\n\nString slug(String s) {\n  return s;\n}\n",
      'tool/run.py':
          'import os\nfrom helpers import thing\nfrom . import other\n\nclass Runner:\n    def go(self):\n        pass\n\ndef main():\n    pass\n',
      'tool/helpers.py': 'def thing():\n    pass\n',
      'tool/other.py': '',
      'web/app.ts':
          "import { x } from './lib/x';\nimport React from 'react';\nimport { y } from '@scope/pkg/y';\nexport function start() {}\nexport const go = async () => 1;\nexport interface Props {}\n",
      'web/lib/x.ts': 'export class X {}\n',
      'native/Cargo.toml': '[package]\nname = "native"\n',
      'native/src/lib.rs':
          'mod api;\nuse crate::api::Thing;\nuse serde::Serialize;\npub fn run() {}\npub struct Engine;\n',
      'native/src/api.rs': 'pub trait Thing {}\n',
      'node_modules/react/index.js': 'module.exports = 1;\n',
      'assets/logo.png': '\u0000PNG',
    });
    final map = buildRepoMap(repo, repo: 'me/demo', commit: 'abcdef1234');

    test('skips generated folders and marks binaries', () {
      expect(
        map.files.map((f) => f.path),
        isNot(contains('node_modules/react/index.js')),
      );
      expect(map.skipped, 1);
      expect(
        map.files.firstWhere((f) => f.path == 'assets/logo.png').lang,
        'binary',
      );
      expect(map.readme, 'README.md');
    });

    test('finds declarations with line numbers', () {
      RepoFile file(String p) => map.files.firstWhere((f) => f.path == p);
      expect(
        file(
          'lib/models/note.dart',
        ).defs.map((d) => '${d.kind} ${d.name}:${d.line}'),
        ['class Note:3', 'enum Kind:6'],
      );
      expect(file('lib/main.dart').defs.map((d) => d.name), ['main']);
      expect(file('lib/src/util.dart').defs.map((d) => d.name), ['slug']);
      expect(file('tool/run.py').defs.map((d) => '${d.kind} ${d.name}'), [
        'class Runner',
        'method Runner.go',
        'function main',
      ]);
      expect(file('web/app.ts').defs.map((d) => '${d.kind} ${d.name}'), [
        'function start',
        'function go',
        'interface Props',
      ]);
      expect(file('native/src/lib.rs').defs.map((d) => '${d.kind} ${d.name}'), [
        'function run',
        'class Engine',
      ]);
      expect(file('native/src/api.rs').defs.map((d) => '${d.kind} ${d.name}'), [
        'interface Thing',
      ]);
      expect(file('README.md').defs.map((d) => d.name), ['Demo', 'Install']);
    });

    test('resolves imports inside the repository', () {
      RepoFile file(String p) => map.files.firstWhere((f) => f.path == p);
      expect(file('lib/main.dart').imports, [
        'lib/models/note.dart',
        'lib/src/util.dart',
      ]);
      expect(file('lib/main.dart').external, ['flutter']);
      expect(file('lib/models/note.dart').external, ['dart:convert']);
      expect(file('lib/src/util.dart').imports, ['lib/models/note.dart']);
      expect(file('tool/run.py').imports, ['tool/helpers.py', 'tool/other.py']);
      expect(file('tool/run.py').external, ['os']);
      expect(file('web/app.ts').imports, ['web/lib/x.ts']);
      expect(file('web/app.ts').external, ['@scope/pkg', 'react']);
      expect(file('native/src/lib.rs').imports, ['native/src/api.rs']);
      expect(file('native/src/lib.rs').external, ['serde']);
      expect(file('lib/models/note.dart').importedBy, 2);
    });

    test('groups files into areas with dependency edges', () {
      expect(map.areas.map((a) => a.id).toSet(), {
        '(root)',
        'lib',
        'tool',
        'web',
        'native',
        'assets',
      });
      expect(map.areas.firstWhere((a) => a.id == 'lib').mainLang, 'dart');
      expect(map.areaEdges, isEmpty, reason: 'no imports cross areas here');
    });

    test('a big top folder splits into subfolders', () {
      final big = _files({
        for (var i = 0; i < 12; i++)
          'lib/ui/w$i.dart': "import '../core/c0.dart';\n",
        for (var i = 0; i < 12; i++) 'lib/core/c$i.dart': 'class C$i {}\n',
        'lib/main.dart': '',
        'test/a_test.dart': "import '../lib/core/c1.dart';\n",
      });
      final m = buildRepoMap(big, repo: 'me/big');
      expect(m.areas.map((a) => a.id).toSet(), {
        'lib/ui',
        'lib/core',
        'lib',
        'test',
      });
      expect(m.areaEdges.map((e) => '${e.from}>${e.to}:${e.count}'), [
        'lib/ui>lib/core:12',
        'test>lib/core:1',
      ]);
    });

    test('is deterministic and round-trips through JSON', () {
      final again = buildRepoMap(
        Map.fromEntries(repo.entries.toList().reversed),
        repo: 'me/demo',
        commit: 'abcdef1234',
      );
      expect(again.encode(), map.encode());
      expect(RepoMap.decode(map.encode()).encode(), map.encode());
      final changed = buildRepoMap({
        ...repo,
        'tool/other.py': utf8.encode('x = 1\n'),
      }, repo: 'me/demo');
      expect(changed.inputSha, isNot(map.inputSha));
    });

    test('summary fits the budget and lists areas, ranks and packages', () {
      final text = repoMapSummary(map);
      expect(text, startsWith('me/demo @ abcdef1 · 14 files'));
      expect(text, contains('- lib: 3 files, dart'));
      expect(
        text,
        contains(
          'Most imported files:\n- lib/models/note.dart (2): Note, Kind',
        ),
      );
      expect(
        text,
        contains(
          'Outside packages: @scope/pkg (1), flutter (1), react (1), serde (1)',
        ),
      );
      expect(repoMapSummary(map, budget: 120).length, lessThanOrEqualTo(120));
      final area = repoMapSummary(map, area: 'lib');
      expect(
        area,
        contains(
          '- lib/models/note.dart (dart, 6 lines, imported by 2): class Note:3, enum Kind:6',
        ),
      );
      expect(
        repoMapSummary(map, area: 'nope'),
        contains('No area named "nope"'),
      );
    });
  });

  test('Go packages, C includes, Kotlin imports and Godot loads resolve', () {
    final m = buildRepoMap(
      _files({
        'go.mod': 'module example.com/app\n',
        'cmd/main.go':
            'package main\n\nimport (\n  "fmt"\n  "example.com/app/internal/db"\n  "github.com/x/y/z"\n)\n\nfunc main() {}\n',
        'internal/db/db.go':
            'package db\n\ntype Store struct {}\nfunc (s *Store) Get() {}\n',
        'fw/src/main.cpp':
            '#include "motor.h"\n#include <Arduino.h>\nvoid setup() {\n}\n',
        'fw/src/motor.h': 'struct Motor {\n};\n',
        'android/app/src/main/kotlin/org/x/Main.kt':
            'package org.x\nimport org.x.util.Helper\nimport androidx.core.View\nclass Main\nfun start() {}\n',
        'android/app/src/main/kotlin/org/x/util/Helper.kt':
            'package org.x.util\nobject Helper\n',
        'game/project.godot': '[application]\n',
        'game/player.gd':
            'extends "res://base.gd"\nclass_name Player\nvar s = preload("res://scenes/s.gd")\nfunc _ready():\n\tpass\n',
        'game/base.gd': 'func hit():\n\tpass\n',
        'game/scenes/s.gd': '',
      }),
      repo: 'me/mixed',
    );
    RepoFile file(String p) => m.files.firstWhere((f) => f.path == p);
    expect(file('cmd/main.go').imports, ['internal/db/']);
    expect(file('cmd/main.go').external, ['github.com/x/y']);
    expect(file('internal/db/db.go').defs.map((d) => d.name), ['Store', 'Get']);
    expect(
      m.areaEdges.map((e) => '${e.from}>${e.to}'),
      contains('cmd>internal'),
    );
    expect(file('fw/src/main.cpp').imports, ['fw/src/motor.h']);
    expect(file('fw/src/main.cpp').defs.map((d) => d.name), ['setup']);
    expect(file('android/app/src/main/kotlin/org/x/Main.kt').imports, [
      'android/app/src/main/kotlin/org/x/util/Helper.kt',
    ]);
    expect(file('android/app/src/main/kotlin/org/x/Main.kt').external, [
      'androidx.core',
    ]);
    expect(file('game/player.gd').imports, [
      'game/base.gd',
      'game/scenes/s.gd',
    ]);
    expect(file('game/player.gd').defs.map((d) => d.name), [
      'Player',
      '_ready',
    ]);
  });

  test('a GitHub zipball is read in memory without its top folder', () {
    final archive = Archive()
      ..add(ArchiveFile.bytes('me-repo-abc/README.md', utf8.encode('# R\n')))
      ..add(
        ArchiveFile.bytes(
          'me-repo-abc/src/a.py',
          utf8.encode('def f():\n    pass\n'),
        ),
      )
      ..add(ArchiveFile.bytes('me-repo-abc/node_modules/x.js', utf8.encode('')))
      ..add(ArchiveFile.bytes('me-repo-abc/../evil.txt', utf8.encode('')));
    final (files, tooBig) = readRepoZip(ZipEncoder().encodeBytes(archive));
    expect(files.keys.toList()..sort(), ['README.md', 'src/a.py']);
    expect(tooBig, 0);
  });
}
