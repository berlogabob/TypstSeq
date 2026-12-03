import 'models.dart';

class ClassPackSpec {
  const ClassPackSpec({required this.id, required this.name, required this.sourceMarkers,
      this.unit = 'notes', this.lang, this.description});
  final String id, name, unit;
  final String? lang, description;
  /// A note belongs to the pack when its import_source_path (backslashes read as `/`) contains one of these.
  final List<String> sourceMarkers;
}

class ExternalRef { const ExternalRef(this.fromPath, this.target); final String fromPath, target; }

class ClassPackPlan {
  const ClassPackPlan({required this.notePaths, required this.assetPaths, required this.externalLinks, required this.claimedElsewhere});
  final List<String> notePaths;       // vault-relative, index order
  final List<String> assetPaths;      // attachments of those notes that start with `assets/`, sorted, unique
  final List<ExternalRef> externalLinks; // outgoing links to a note that is not in the pack, sorted by fromPath then target
  final List<String> claimedElsewhere;   // matched notes that `claimed` already holds
}

ClassPackPlan planClassPack(VaultIndex index, ClassPackSpec spec, {Set<String> claimed = const {}}) => throw UnimplementedError();
