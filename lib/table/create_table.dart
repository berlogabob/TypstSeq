import 'package:tylog_core/storage.dart';

/// Creates `assets/<name>.csv` (header `Column 1..N`) plus its sidecar and
/// returns the vault path; a taken name gets ` 2`, ` 3`.
Future<String> createDataTable(VaultStorage storage, String name, int columns) =>
    throw UnimplementedError();

/// The attachment atom the editor inserts for a vault [path].
String dataTableAttachmentSource(String path) => throw UnimplementedError();
