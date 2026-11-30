import 'dart:convert';

import 'vault_storage.dart';

class FavoritesStore {
  FavoritesStore(this.storage);

  final VaultStorage storage;
  static const _path = '_system/favorites.json';
  static const _version = 1;

  Future<List<String>> load() async {
    try {
      if (!await storage.exists(_path)) {
        return const [];
      }
      final text = await storage.readText(_path);
      final json = jsonDecode(text) as Map<String, Object?>;

      if (json['schema'] != _version) {
        return const [];
      }

      final ids = json['ids'] as List?;
      if (ids == null) return const [];

      return [for (final id in ids) if (id is String) id];
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(List<String> ids) async {
    final seen = <String>{};
    final deduped = <String>[];
    for (final id in ids) {
      if (seen.add(id)) {
        deduped.add(id);
      }
    }

    final data = {
      'schema': _version,
      'ids': deduped,
    };
    await storage.writeText(_path, jsonEncode(data));
  }
}

List<String> toggleFavorite(List<String> ids, String id) {
  final index = ids.indexOf(id);
  if (index != -1) {
    return [...ids.sublist(0, index), ...ids.sublist(index + 1)];
  }
  return [id, ...ids];
}

Future<List<String>> toggleStoredFavorite(FavoritesStore store, String id) =>
    throw UnimplementedError();
