import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/widgets/constants.dart';

void main() {
  test('built-in kinds have plural labels', () {
    const plurals = {
      'person': 'People',
      'organization': 'Organizations',
      'place': 'Places',
      'paper': 'Papers',
      'article': 'Articles',
      'note': 'Notes',
      'screenshot': 'Screenshots',
      'project': 'Projects',
      'task': 'Tasks',
      'idea': 'Ideas',
      'file': 'Files',
    };

    for (final entry in plurals.entries) {
      expect(
        pluralLabelForKind(entry.key, registry: const {}),
        entry.value,
        reason: entry.key,
      );
    }
  });

  test('kinds without natural plurals keep their labels', () {
    const labels = {
      'daily': 'Journal',
      'research': 'Research',
      'audio': 'Audio',
    };

    for (final entry in labels.entries) {
      expect(
        pluralLabelForKind(entry.key, registry: const {}),
        entry.value,
        reason: entry.key,
      );
    }
  });

  test('every labeled built-in kind has a nonempty plural', () {
    const kinds = [
      'note',
      'daily',
      'article',
      'audio',
      'task',
      'file',
      'project',
      'research',
      'idea',
      'screenshot',
      'person',
      'org',
      'organization',
      'company',
      'place',
      'website',
      'event',
      'paper',
      'chapter',
      'typst-file',
    ];

    for (final kind in kinds) {
      if (labelForKind(kind, registry: const {}) == 'Entity') continue;
      expect(
        pluralLabelForKind(kind, registry: const {}).trim(),
        isNotEmpty,
        reason: kind,
      );
    }
  });

  test('registry plural overrides the kind label', () {
    const registry = {
      'storage': {'label': 'Storage', 'plural': 'Storage units'},
    };

    expect(
      pluralLabelForKind('storage', registry: registry),
      'Storage units',
    );
  });

  test('registry label without plural is used as is', () {
    const registry = {
      'person': {'label': 'Contact'},
      'lab': {'label': 'Lab'},
    };

    expect(pluralLabelForKind('person', registry: registry), 'Contact');
    expect(pluralLabelForKind('lab', registry: registry), 'Lab');
  });

  test('unknown kind keeps labelForKind fallback', () {
    expect(
      pluralLabelForKind('mystery-kind', registry: const {}),
      labelForKind('mystery-kind', registry: const {}),
    );
  });
}
