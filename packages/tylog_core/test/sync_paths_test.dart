import 'package:test/test.dart';
import 'package:tylog_core/sync_paths.dart';

void main() {
  test('local JSON files are excluded from every sync root', () {
    for (final root in ['_system/settings', 'notes', 'assets', 'outputs']) {
      expect(isSyncableVaultPath('$root/x.local.json'), isFalse);
      expect(isSyncableVaultPath('$root/x.json'), isTrue);
    }
  });

  test('extension notes are never syncable', () {
    expect(isSyncableVaultPath('ext/course/notes/a.typ'), isFalse);
    expect(isSyncableVaultPath('notes/a.typ'), isTrue);
  });

  test('sync skips git, rag and build folders', () {
    expect(isSyncableVaultPath('projects/thesis/.git/HEAD'), isFalse);
    expect(
      isSyncableVaultPath(
        'projects/thesis/materials/sources/IADE-dissertation-guide/.git/config',
      ),
      isFalse,
    );
    expect(isSyncableVaultPath('projects/thesis/.rag/index.json'), isFalse);
    expect(isSyncableVaultPath('projects/thesis/build/thesis.pdf'), isFalse);
    expect(isSyncableVaultPath('projects/thesis/thesis/main.typ'), isTrue);
    expect(isSyncableVaultPath('projects/thesis/.gitignore'), isTrue);
    expect(isSyncableVaultPath('notes/builder.typ'), isTrue);
  });

  test('the bundled diagram package is not synced; other _system files are', () {
    expect(isSyncableVaultPath('_system/packages/tylog-diagram/0.1.0/lib.typ'), isFalse);
    expect(isSyncableVaultPath('_system/packages/tylog/0.1.0/lib.typ'), isTrue);
    expect(isSyncableVaultPath('_system/tylog.typ'), isTrue);
  });
}
