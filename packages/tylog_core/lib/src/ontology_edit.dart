import 'storage.dart';

/// Result of adding a field to the vault's user ontology.
enum AddFieldStatus { added, exists, conflict, invalidKey, failed }

/// Adds a field to a class in the vault's own ontology document.
///
/// [type] is a slot type: `string`, `number`, `date`, `boolean`, `url`,
/// `email` or `entity`.
Future<AddFieldStatus> addOntologyField(
  VaultStorage storage, {
  required String kind,
  required String key,
  String type = 'string',
  String? label,
  List<String> options = const [],
  bool multiple = false,
  String? range,
}) async =>
    throw UnimplementedError();
