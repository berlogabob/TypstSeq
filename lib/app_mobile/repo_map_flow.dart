part of '../app_mobile.dart';

extension _RepoMapFlow on _HomeScreenState {
  /// A one-line strip above a note about a GitHub repository (a clipped page
  /// inside it, or a project's `github`), opening the repository's map.
  Widget _repoMapStrip(GitHubRepoRef repo) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: kSpace12),
      child: TextButton.icon(
        key: const Key('note-repo-map'),
        onPressed: () => unawaited(_openRepoMap(repo)),
        icon: const Icon(Icons.account_tree_outlined, size: kIconSmall),
        label: Text('Repo map · ${repo.slug}'),
      ),
    ),
  );

  Future<void> _openRepoMap(GitHubRepoRef repo) async {
    final v = vault;
    if (v == null) return;
    final saved = await readSavedRepoMap(v.storage, repo);
    if (!mounted || !identical(vault, v)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(repo.slug)),
          body: RepoMapView(
            repo: repo,
            map: saved,
            notes: notesAboutRepo(index?.notes ?? const [], repo),
            onOpenUrl: _openUrl,
            onOpenNote: (note) {
              Navigator.pop(context);
              unawaited(_openPath(note.path));
            },
            onUpdate: (onStep) async {
              final (map, written) = await updateRepoMap(
                v.storage,
                await workspace.githubClient(),
                repo,
                onStep: onStep,
              );
              if (written != null && identical(vault, v)) {
                v.restoreWriteMarkers(written, stale: false, pendingSync: true);
                workspace.queueCloudSync();
              }
              return map;
            },
          ),
        ),
      ),
    );
  }
}
