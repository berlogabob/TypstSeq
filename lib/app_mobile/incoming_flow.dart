part of '../app_mobile.dart';

extension _IncomingFlow on _HomeScreenState {
  /// Accept adds the draft to its page (missing properties, new sections and
  /// sources); either way the decision goes to the ledger.
  Future<void> _decideFill(FillDraft draft, bool accept) async {
    final v = vault;
    final device = vaultRegistry?.deviceId;
    if (v == null || device == null) return;
    if (accept &&
        !await workspace.mutateNote(
          draft.note,
          (source) => applyFillDraft(source, draft),
        )) {
      if (mounted) showSnack(context, 'Could not update ${draft.title}');
      return;
    }
    await _appendIncomingDecision(
      v,
      device,
      Decision(
        at: DateTime.now().toIso8601String(),
        device: device,
        item: draft.item,
        source: 'fill',
        action: accept ? 'accepted' : 'rejected',
        target: draft.note,
      ),
    );
    if (accept) {
      unawaited(workspace.refreshIndex(updateStatus: false, always: true));
    }
  }

  Future<void> _decideAudioProposal(AudioProposal proposal, bool accept) async {
    final v = vault;
    final device = vaultRegistry?.deviceId;
    final fromScreenshot = proposal.source == 'screenshot';
    final sourceNote = index?.notesByPath[proposal.note];
    if (v == null ||
        device == null ||
        sourceNote?.kind != (fromScreenshot ? 'screenshot' : 'audio')) {
      return;
    }
    if (accept &&
        fromScreenshot &&
        proposal.kind == 'agenda' &&
        proposal.date != null &&
        proposal.time != null) {
      // A dated, timed item is an event entity of its own, shown in Calendar.
      await workspace.createPage(
        proposal.title,
        kind: 'event',
        event: FeedEvent(
          proposal.id.replaceAll(':', '-'),
          proposal.title,
          proposal.date!,
          {
            'event_type': 'screenshot',
            'start': '${proposal.date}T${proposal.time}',
            if (proposal.place != null) 'place': proposal.place,
            'from': sourceNote!.id,
          },
        ),
      );
    } else if (accept &&
        (proposal.kind == 'alias' || proposal.kind == 'tags')) {
      // An accepted card writes the header through the guarded writer; the
      // title and the file name are never touched.
      final written = await workspace.mutateNote(proposal.note, (source) {
        if (proposal.kind == 'tags') {
          return addEnrichHeaderTags(source, proposal.note, [
            for (final tag in proposal.text.split(','))
              if (tag.trim().isNotEmpty) tag.trim(),
          ]);
        }
        final m = scanNote(proposal.note, source);
        if (m.aliases.isNotEmpty) return source;
        return replaceNoteHeader(
          source,
          NoteMetadataDraft(
            id: m.id,
            title: m.title,
            kind: m.kind,
            project: m.project,
            date: m.date,
            tags: m.tags,
            aliases: [proposal.text.trim()],
            properties: m.properties,
          ),
        );
      });
      if (!written) {
        if (mounted) showSnack(context, 'Could not update that note.');
        return;
      }
    } else if (accept) {
      await workspace.mutateNote(proposal.note, (source) {
        final id = proposal.id
            .replaceFirst('audio:', 'audio-')
            .replaceAll(':', '-');
        if (source.contains('id: ${typstString(id)}')) return source;
        final marker = source.indexOf('// tylog:auto-entities');
        final offset = marker < 0 ? source.length : marker;
        final before = source.substring(0, offset);
        final separator = before.isEmpty || before.endsWith('\n') ? '' : '\n';
        String? sender;
        final fromLinks = RegExp(
          r'^From:[ \t]*#tylog\.ref-note\([ \t]*("(?:\\["\\/bfnrt]|\\u[0-9a-fA-F]{4}|[^"\\\r\n])*")[ \t]*\)',
          multiLine: true,
        ).allMatches(before);
        for (final match in fromLinks) {
          final id = jsonDecode(match[1]!) as String;
          final person = index?.notes.where(
            (note) =>
                note.id == id && (note.kind == 'person' || note.kind == 'note'),
          );
          if (person != null && person.isNotEmpty) sender = id;
        }
        return '$before$separator${taskSnippet(id: id, text: proposal.text, due: proposal.date, assignee: sender)}\n${source.substring(offset)}';
      });
    }
    await _appendIncomingDecision(
      v,
      device,
      Decision(
        at: DateTime.now().toIso8601String(),
        device: device,
        item: proposal.id,
        source: proposal.source,
        action: accept ? 'accepted' : 'rejected',
        target: proposal.note,
      ),
    );
    if (accept) {
      unawaited(workspace.refreshIndex(updateStatus: false, always: true));
    }
  }

  Future<void> _decideIncoming(NoteRef note, String action) async {
    final v = vault;
    final device = vaultRegistry?.deviceId;
    if (v == null || device == null) return;
    if (RegExp(
          r'^ext/([^/]+)/items/(item-[a-zA-Z0-9_-]+)\.typ$',
        ).firstMatch(note.path)
        case final botMatch?) {
      if (!{'accepted', 'rejected'}.contains(action)) return;
      final mount = workspace.mounts
          .where((mount) => mount.id == botMatch[1])
          .firstOrNull;
      if (mount?.source.extra['botVault'] != true ||
          mount?.source.path == null) {
        return;
      }
      await BotVaultDecisions(
        Directory(mount!.source.path!),
      ).record(botMatch[2]!, action);
      _rebuild(() => _botDecidedItems.add(note.id));
      unawaited(workspace.refreshIndex(updateStatus: false, always: true));
      return;
    }
    if (note.kind == 'github-conflict') {
      final entry = workspace.githubConflicts
          .where(
            (entry) =>
                note.path == 'github-conflict:${entry.mountId}/${entry.id}',
          )
          .firstOrNull;
      if (entry == null ||
          !await workspace.resolveGitHubConflict(entry, action)) {
        return;
      }
      await _appendIncomingDecision(
        v,
        device,
        Decision(
          at: DateTime.now().toIso8601String(),
          device: device,
          item: note.id,
          source: 'github',
          action: action,
        ),
      );
      return;
    }
    if (note.properties['source'] == 'lab') {
      final dir = await oltCacheDirectory();
      await addDecidedOltId(dir, note.id);
      if (mounted) _markOltDecided(note.id);
      await _appendIncomingDecision(
        v,
        device,
        Decision(
          at: DateTime.now().toIso8601String(),
          device: device,
          item: note.id,
          source: 'lab',
          action: action,
        ),
      );
      return;
    }
    var targetDay = isoDay(DateTime.now());
    if (action == 'scheduled') {
      final selected = await showDatePicker(
        context: context,
        firstDate: DateTime(1900),
        lastDate: DateTime(2200),
        initialDate: DateTime.now(),
      );
      if (selected == null || !mounted) return;
      targetDay = isoDay(selected);
    }
    final external = note.path.startsWith('olt:');
    if (action == 'added-to-today' || action == 'scheduled') {
      final day = action == 'added-to-today'
          ? DateTime.now()
          : DateTime.parse(targetDay);
      final path = await workspace.ensureTodayNote(day);
      await workspace.mutateNote(path, (source) {
        final line =
            '- #tylog.ref-note(${typstString(note.id)})[${escapeMarkup(note.title)}]';
        if (source.contains('ref-note(${typstString(note.id)})')) return source;
        return appendAboveAutoBlock(source, line);
      });
    }
    if (external && (action == 'added-to-today' || action == 'scheduled')) {
      final props = <String, Object?>{
        'source': 'openlabtwin',
        'derivation': 'institutional',
        'attention': 'acted',
        if (note.properties['starts_at'] != null)
          'starts_at': note.properties['starts_at'],
        if (note.properties['ends_at'] != null)
          'ends_at': note.properties['ends_at'],
      };
      final path = await workspace.createPage(
        note.title,
        kind: note.kind,
        id: note.id,
        exclusive: true,
      );
      await workspace.mutateNote(
        path,
        (source) => replaceNoteHeader(
          source,
          NoteMetadataDraft(
            id: note.id,
            title: note.title,
            kind: note.kind,
            properties: props,
          ),
        ),
      );
    }
    if (external) {
      final dir = await oltCacheDirectory();
      await addDecidedOltId(dir, note.id);
      if (mounted) _markOltDecided(note.id);
      final row = Decision(
        at: DateTime.now().toIso8601String(),
        device: device,
        item: note.id,
        source: 'openlabtwin',
        action: action,
        target: action == 'scheduled' ? targetDay : null,
      );
      await _appendIncomingDecision(v, device, row);
      unawaited(workspace.refreshIndex(updateStatus: false, always: true));
      return;
    }
    final newAttention = action == 'dismissed' ? 'archived' : 'acted';
    await workspace.mutateNote(note.path, (source) {
      final current = NoteMetadataDraft.fromNote(scanNote(note.path, source));
      return replaceNoteHeader(
        source,
        NoteMetadataDraft(
          id: current.id,
          title: current.title,
          kind: current.kind,
          project: current.project,
          date: current.date,
          tags: current.tags,
          aliases: current.aliases,
          properties: {
            ...current.properties,
            'attention': newAttention,
            // The screenshot shelf reads its own status vocabulary.
            if (note.kind == 'screenshot') 'status': newAttention,
          },
        ),
      );
    });
    final row = Decision(
      at: DateTime.now().toIso8601String(),
      device: device,
      item: note.id,
      source: note.kind,
      action: action,
      target: action == 'scheduled' ? targetDay : null,
    );
    await _appendIncomingDecision(v, device, row);
    unawaited(workspace.refreshIndex(updateStatus: false, always: true));
  }

  Future<void> _appendIncomingDecision(Vault v, String device, Decision row) =>
      _enrichLedgerWrite = _enrichLedgerWrite.then((_) async {
        final ledger = '$decisionsDir/$device.jsonl';
        await v.storage.createDirectory(decisionsDir);
        await v.storage.appendBytes(
          ledger,
          utf8.encode(encodeDecisions([row])),
        );
      });
}
