import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/favorites.dart';
import 'package:tylog/vault_storage.dart';
import '../support/temp_dir.dart';

void main() {
  test('load on a vault without favorites file returns empty list', () async {
    final dir = await Directory.systemTemp.createTemp('tylog_favorites_');
    addTearDown(() => deleteTempDir(dir));

    final store = FavoritesStore(LocalVaultStorage(dir));

    expect(await store.load(), isEmpty);
  });

  test('save deduplicates ids and load returns saved ids', () async {
    final dir = await Directory.systemTemp.createTemp('tylog_favorites_');
    addTearDown(() => deleteTempDir(dir));

    final store = FavoritesStore(LocalVaultStorage(dir));
    await store.save(['b', 'a', 'b']);

    final file = File('${dir.path}/_system/favorites.json');
    expect(jsonDecode(await file.readAsString()), {
      'schema': 1,
      'ids': ['b', 'a'],
    });
    expect(await store.load(), ['b', 'a']);
  });

  test('corrupt favorites JSON returns empty list', () async {
    final dir = await Directory.systemTemp.createTemp('tylog_favorites_');
    addTearDown(() => deleteTempDir(dir));
    await Directory('${dir.path}/_system').create();
    await File('${dir.path}/_system/favorites.json').writeAsString('{ invalid');

    expect(await FavoritesStore(LocalVaultStorage(dir)).load(), isEmpty);
  });

  test('unsupported favorites schema returns empty list', () async {
    final dir = await Directory.systemTemp.createTemp('tylog_favorites_');
    addTearDown(() => deleteTempDir(dir));
    await Directory('${dir.path}/_system').create();
    await File('${dir.path}/_system/favorites.json').writeAsString(
      jsonEncode({'schema': 2, 'ids': ['a']}),
    );

    expect(await FavoritesStore(LocalVaultStorage(dir)).load(), isEmpty);
  });

  test('toggleFavorite adds newest id first', () {
    expect(toggleFavorite(['a'], 'b'), ['b', 'a']);
  });

  test('toggleFavorite removes an existing id', () {
    expect(toggleFavorite(['b', 'a'], 'b'), ['a']);
  });
}
