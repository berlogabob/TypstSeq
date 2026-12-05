import 'dart:convert';

const Map<String, Object?> kFamilyOntology = {
  'schema': 1,
  'id': 'family',
  'classes': {
    'person': {
      'is_a': 'thing',
      'fields': ['email', 'link', 'parents', 'spouse', 'born', 'died'],
    },
  },
  'slots': {
    'parents': {
      'type': 'entity',
      'range': 'person',
      'domain': ['person'],
    },
    'spouse': {
      'type': 'entity',
      'range': 'person',
      'max': 1,
      'domain': ['person'],
    },
    'born': {
      'type': 'date',
      'domain': ['person'],
    },
    'died': {
      'type': 'date',
      'domain': ['person'],
    },
  },
};

String familyPackJson() =>
    const JsonEncoder.withIndent('  ').convert(kFamilyOntology);
