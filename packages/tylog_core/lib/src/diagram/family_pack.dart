import 'dart:convert';

final Map<String, Object?> kFamilyOntology = throw UnimplementedError();

String familyPackJson() =>
    const JsonEncoder.withIndent('  ').convert(kFamilyOntology);
