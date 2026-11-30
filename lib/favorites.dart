import 'vault_storage.dart';

class FavoritesStore {
  FavoritesStore(this.storage);

  final VaultStorage storage;

  Future<List<String>> load() => throw UnimplementedError();

  Future<void> save(List<String> ids) => throw UnimplementedError();
}

List<String> toggleFavorite(List<String> ids, String id) =>
    throw UnimplementedError();
