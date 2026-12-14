import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../features/notebooks/domain/notebook_models.dart';
import '../auth/google_auth_service.dart';
import '../di/providers.dart';
import '../storage/app_database.dart';

/// Computes a deterministic SHA-256 content hash for a single [NotebookPage].
/// Used for incremental per-page diff sync so unchanged pages are NEVER re-uploaded.
String computePageContentHash(NotebookPage page) {
  final canonical = jsonEncode({
    'id': page.id,
    'page_index': page.pageIndex,
    'orientation': page.orientation.wire,
    'template': page.template.wire,
    'is_bookmarked': page.isBookmarked,
    'pdf_asset_path': page.pdfAssetPath,
    'pdf_page_index': page.pdfPageIndex,
    'audio_duration_ms': page.audioDurationMs,
    'ocr_markdown': page.ocrMarkdown,
    'structured_doc_markdown': page.structuredDocMarkdown,
    'strokes': page.strokes.map((s) => s.toJson()).toList(),
    'objects': page.objects.map((o) => o.toJson()).toList(),
  });
  return sha256.convert(utf8.encode(canonical)).toString();
}

/// Compacts a sequence of pending [NotebookOp] items before syncing:
/// - Cancels `add_stroke(id)` followed by `delete_stroke(id)` on the same page
/// - Collapses repeated `page_meta` updates for the same page into one merged op
/// - Collapses repeated `upsert_object(id)` updates for the same object into the latest
List<NotebookOp> compactPendingNotebookOps(List<NotebookOp> ops) {
  if (ops.length <= 1) return List<NotebookOp>.from(ops);

  final out = <NotebookOp>[];
  for (final op in ops) {
    if (op.opType == 'delete_stroke') {
      final delIds = <String>{
        for (final x in (op.payload['stroke_ids'] as List<dynamic>? ?? const []))
          x.toString(),
        if (op.payload['stroke_id'] != null) op.payload['stroke_id'].toString(),
      };
      final cancelled = <String>{};
      out.removeWhere((prev) {
        if (prev.pageId == op.pageId && prev.opType == 'add_stroke') {
          final st = prev.payload['stroke'];
          final sid = st is Map ? st['id']?.toString() : null;
          if (sid != null && delIds.contains(sid)) {
            cancelled.add(sid);
            return true;
          }
        }
        return false;
      });
      final remaining = delIds.difference(cancelled);
      if (remaining.isEmpty) continue;
      out.add(
        NotebookOp(
          clientOpId: op.clientOpId,
          notebookId: op.notebookId,
          pageId: op.pageId,
          opType: op.opType,
          payload: {'stroke_ids': remaining.toList()},
          createdAt: op.createdAt,
        ),
      );
      continue;
    }

    if (op.opType == 'page_meta') {
      final prevIdx = out.lastIndexWhere(
        (prev) => prev.pageId == op.pageId && prev.opType == 'page_meta',
      );
      if (prevIdx >= 0) {
        final mergedPayload = {
          ...out[prevIdx].payload,
          ...op.payload,
        };
        out[prevIdx] = NotebookOp(
          clientOpId: op.clientOpId,
          notebookId: op.notebookId,
          pageId: op.pageId,
          opType: 'page_meta',
          payload: mergedPayload,
          createdAt: op.createdAt,
        );
        continue;
      }
    }

    if (op.opType == 'upsert_object') {
      final obj = op.payload['object'];
      final oid = obj is Map ? obj['id']?.toString() : null;
      if (oid != null && oid.isNotEmpty) {
        out.removeWhere((prev) {
          if (prev.pageId == op.pageId && prev.opType == 'upsert_object') {
            final po = prev.payload['object'];
            return po is Map && po['id']?.toString() == oid;
          }
          return false;
        });
      }
    }

    out.add(op);
  }
  return out;
}

/// Safe conflict resolution for concurrent edits to the same page across devices:
/// Unions ink strokes by ID (never silently drops strokes), merges objects by ID
/// favoring the newer timestamp, and keeps non-empty OCR/editorial markdown.
NotebookPage mergeConflictingPages({
  required NotebookPage local,
  required NotebookPage remote,
}) {
  final localTs = DateTime.tryParse(local.updatedAt)?.millisecondsSinceEpoch ?? 0;
  final remoteTs =
      DateTime.tryParse(remote.updatedAt)?.millisecondsSinceEpoch ?? 0;
  final preferRemote = remoteTs > localTs;

  final strokeMap = <String, InkStroke>{};
  if (preferRemote) {
    for (final s in local.strokes) {
      strokeMap[s.id] = s;
    }
    for (final s in remote.strokes) {
      strokeMap[s.id] = s;
    }
  } else {
    for (final s in remote.strokes) {
      strokeMap[s.id] = s;
    }
    for (final s in local.strokes) {
      strokeMap[s.id] = s;
    }
  }

  final objectMap = <String, CanvasObject>{};
  if (preferRemote) {
    for (final o in local.objects) {
      objectMap[o.id] = o;
    }
    for (final o in remote.objects) {
      objectMap[o.id] = o;
    }
  } else {
    for (final o in remote.objects) {
      objectMap[o.id] = o;
    }
    for (final o in local.objects) {
      objectMap[o.id] = o;
    }
  }

  final winner = preferRemote ? remote : local;
  final fallback = preferRemote ? local : remote;

  return winner.copyWith(
    strokes: strokeMap.values.toList(),
    objects: objectMap.values.toList(),
    ocrMarkdown: winner.ocrMarkdown.trim().isNotEmpty
        ? winner.ocrMarkdown
        : fallback.ocrMarkdown,
    structuredDocMarkdown: winner.structuredDocMarkdown.trim().isNotEmpty
        ? winner.structuredDocMarkdown
        : fallback.structuredDocMarkdown,
    updatedAt: DateTime.now().toUtc().toIso8601String(),
  );
}

class DriveSyncSummary {
  const DriveSyncSummary({
    required this.uploadedPages,
    required this.downloadedPages,
    required this.mergedConflicts,
    required this.skippedUnchangedPages,
    required this.syncedAtIso,
  });

  final int uploadedPages;
  final int downloadedPages;
  final int mergedConflicts;
  final int skippedUnchangedPages;
  final String syncedAtIso;
}

/// Google Drive REST v3 incremental sync client targeting `appDataFolder`.
/// Maintains a compact `kandly_manifest.json` with per-page SHA-256 hashes so ONLY
/// modified pages are ever transferred over the network.
class GoogleDriveSyncClient {
  GoogleDriveSyncClient({required http.Client client}) : _client = client;

  final http.Client _client;
  static const String _manifestFileName = 'kandly_manifest.json';

  Map<String, String> _authHeaders(String accessToken) => {
    'Authorization': 'Bearer $accessToken',
  };

  /// Lists all Kandly files inside the user's private Google Drive `appDataFolder`.
  Future<Map<String, String>> listAppDataFiles(String accessToken) async {
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'spaces': 'appDataFolder',
      'fields': 'files(id, name)',
      'pageSize': '1000',
    });
    final resp = await _client
        .get(uri, headers: _authHeaders(accessToken))
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode != 200) {
      throw StateError('Google Drive list failed (${resp.statusCode})');
    }
    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    final files = decoded['files'] as List<dynamic>? ?? const [];
    return {
      for (final f in files.whereType<Map<String, dynamic>>())
        if (f['name'] != null && f['id'] != null)
          f['name'].toString(): f['id'].toString(),
    };
  }

  Future<Map<String, dynamic>?> downloadJsonFile(
    String accessToken,
    String fileId,
  ) async {
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
      'alt': 'media',
    });
    final resp = await _client
        .get(uri, headers: _authHeaders(accessToken))
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode != 200) return null;
    final decoded = jsonDecode(utf8.decode(resp.bodyBytes, allowMalformed: true));
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  Future<String> upsertJsonFile({
    required String accessToken,
    required String fileName,
    required Map<String, dynamic> data,
    String? existingFileId,
  }) async {
    final jsonBytes = utf8.encode(jsonEncode(data));
    if (existingFileId != null && existingFileId.isNotEmpty) {
      final uri = Uri.https(
        'www.googleapis.com',
        '/upload/drive/v3/files/$existingFileId',
        {'uploadType': 'media'},
      );
      final resp = await _client
          .patch(
            uri,
            headers: {
              ..._authHeaders(accessToken),
              'Content-Type': 'application/json; charset=UTF-8',
            },
            body: jsonBytes,
          )
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw StateError('Drive update failed (${resp.statusCode})');
      }
      return existingFileId;
    }

    // Multipart upload creating metadata + media in one atomic request
    const boundary = 'kandly_drive_sync_boundary_v1';
    final metaJson = jsonEncode({
      'name': fileName,
      'parents': ['appDataFolder'],
    });
    final bodyBuf = StringBuffer()
      ..writeln('--$boundary')
      ..writeln('Content-Type: application/json; charset=UTF-8')
      ..writeln()
      ..writeln(metaJson)
      ..writeln('--$boundary')
      ..writeln('Content-Type: application/json; charset=UTF-8')
      ..writeln()
      ..writeln(utf8.decode(jsonBytes))
      ..writeln('--$boundary--');

    final uri = Uri.https('www.googleapis.com', '/upload/drive/v3/files', {
      'uploadType': 'multipart',
      'fields': 'id',
    });
    final resp = await _client
        .post(
          uri,
          headers: {
            ..._authHeaders(accessToken),
            'Content-Type': 'multipart/related; boundary=$boundary',
          },
          body: utf8.encode(bodyBuf.toString()),
        )
        .timeout(const Duration(seconds: 25));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError('Drive create failed (${resp.statusCode})');
    }
    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return decoded['id']?.toString() ?? '';
  }

  /// Performs a full incremental SHA-256 diff sync between local Drift DB and Google Drive `appDataFolder`.
  Future<DriveSyncSummary> syncIncremental({
    required AppDatabase db,
    required String accessToken,
    required Map<String, String> lastSyncedPageHashes,
  }) async {
    final fileMap = await listAppDataFiles(accessToken);
    final manifestId = fileMap[_manifestFileName];
    final remoteManifest = manifestId != null
        ? (await downloadJsonFile(accessToken, manifestId) ?? const {})
        : const <String, dynamic>{};

    final remotePageHashes = <String, String>{
      for (final e
          in ((remoteManifest['page_hashes'] as Map<String, dynamic>?) ??
                  const {})
              .entries)
        e.key: e.value.toString(),
    };
    final remoteNotebookMetas =
        (remoteManifest['notebooks'] as Map<String, dynamic>?) ??
            const <String, dynamic>{};

    var uploadedPages = 0;
    var downloadedPages = 0;
    var mergedConflicts = 0;
    var skippedUnchanged = 0;

    final localSummaries = await db.loadLocalNotebooks();
    final localDocsById = <String, StudioNotebook>{};
    for (final s in localSummaries) {
      final full = await db.loadLocalNotebookDocument(s.id);
      if (full != null) localDocsById[full.id] = full;
    }

    final nextPageHashes = Map<String, String>.from(remotePageHashes);
    final nextNotebookMetas = Map<String, dynamic>.from(remoteNotebookMetas);

    // 1. Push changed local pages & safely merge conflicts
    for (final doc in localDocsById.values) {
      final updatedPages = <NotebookPage>[];
      var docMutatedByMerge = false;
      for (final page in doc.pages) {
        final localHash = computePageContentHash(page);
        final remoteHash = remotePageHashes[page.id];
        final baseHash = lastSyncedPageHashes[page.id];

        if (localHash == remoteHash) {
          skippedUnchanged++;
          lastSyncedPageHashes[page.id] = localHash;
          updatedPages.add(page);
          continue;
        }

        final remoteChanged = remoteHash != null && remoteHash != baseHash;
        final localChanged = baseHash == null || localHash != baseHash;

        if (remoteChanged && localChanged) {
          // Both sides edited this page -> safe non-destructive union merge!
          final remoteFileId = fileMap['page_${page.id}.json'];
          if (remoteFileId != null) {
            final remotePageJson = await downloadJsonFile(
              accessToken,
              remoteFileId,
            );
            if (remotePageJson != null) {
              final remotePage = NotebookPage.fromJson(remotePageJson);
              final merged = mergeConflictingPages(
                local: page,
                remote: remotePage,
              );
              final mergedHash = computePageContentHash(merged);
              await upsertJsonFile(
                accessToken: accessToken,
                fileName: 'page_${page.id}.json',
                data: merged.toJson(),
                existingFileId: remoteFileId,
              );
              nextPageHashes[page.id] = mergedHash;
              lastSyncedPageHashes[page.id] = mergedHash;
              updatedPages.add(merged);
              docMutatedByMerge = true;
              mergedConflicts++;
              uploadedPages++;
              continue;
            }
          }
        }

        if (remoteChanged && !localChanged) {
          // Only remote changed -> pull remote page
          final remoteFileId = fileMap['page_${page.id}.json'];
          if (remoteFileId != null) {
            final remotePageJson = await downloadJsonFile(
              accessToken,
              remoteFileId,
            );
            if (remotePageJson != null) {
              final pulled = NotebookPage.fromJson(remotePageJson);
              updatedPages.add(pulled);
              lastSyncedPageHashes[page.id] = remoteHash;
              docMutatedByMerge = true;
              downloadedPages++;
              continue;
            }
          }
        }

        // Upload local changed page
        final fileName = 'page_${page.id}.json';
        final newId = await upsertJsonFile(
          accessToken: accessToken,
          fileName: fileName,
          data: page.toJson(),
          existingFileId: fileMap[fileName],
        );
        if (newId.isNotEmpty) fileMap[fileName] = newId;
        nextPageHashes[page.id] = localHash;
        lastSyncedPageHashes[page.id] = localHash;
        uploadedPages++;
        updatedPages.add(page);
      }

      if (docMutatedByMerge) {
        await db.upsertLocalNotebook(doc.copyWith(pages: updatedPages));
      }

      nextNotebookMetas[doc.id] = {
        'id': doc.id,
        'title': doc.title,
        'subject_area': doc.subjectArea,
        'language': doc.language,
        'source_type': doc.sourceType,
        'folder_id': doc.folderId,
        'folder_name': doc.folderName,
        'cover_color': doc.coverColor,
        'cover_style': doc.coverStyle.wire,
        'include_in_flashcards': doc.includeInFlashcards,
        'structured_doc_markdown': doc.structuredDocMarkdown,
        'default_template': doc.defaultTemplate.wire,
        'page_ids': updatedPages.map((p) => p.id).toList(),
        'updated_at': doc.updatedAt,
      };
    }

    // 2. Pull notebooks that exist ONLY on Google Drive (created on another device)
    for (final entry in remoteNotebookMetas.entries) {
      if (localDocsById.containsKey(entry.key)) continue;
      final meta = entry.value;
      if (meta is! Map<String, dynamic>) continue;
      final pageIds = (meta['page_ids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList();
      final pulledPages = <NotebookPage>[];
      for (final pid in pageIds) {
        final fid = fileMap['page_$pid.json'];
        if (fid == null) continue;
        final pj = await downloadJsonFile(accessToken, fid);
        if (pj != null) {
          final parsedPage = NotebookPage.fromJson(pj);
          pulledPages.add(parsedPage);
          lastSyncedPageHashes[pid] = computePageContentHash(parsedPage);
          downloadedPages++;
        }
      }
      if (pulledPages.isNotEmpty) {
        final pulledNb = StudioNotebook.fromJson(meta).copyWith(
          pages: pulledPages,
          pageCount: pulledPages.length,
        );
        await db.upsertLocalNotebook(pulledNb);
      }
    }

    // 3. Persist updated manifest only if anything changed or manifest doesn't exist
    final nowIso = DateTime.now().toUtc().toIso8601String();
    if (uploadedPages > 0 || manifestId == null) {
      await upsertJsonFile(
        accessToken: accessToken,
        fileName: _manifestFileName,
        data: {
          'schema_version': 1,
          'updated_at': nowIso,
          'notebooks': nextNotebookMetas,
          'page_hashes': nextPageHashes,
        },
        existingFileId: manifestId,
      );
    }

    return DriveSyncSummary(
      uploadedPages: uploadedPages,
      downloadedPages: downloadedPages,
      mergedConflicts: mergedConflicts,
      skippedUnchangedPages: skippedUnchanged,
      syncedAtIso: nowIso,
    );
  }
}

enum SmartSyncPhase { idle, scheduled, syncing, synced, error }

class SmartSyncState {
  const SmartSyncState({
    this.phase = SmartSyncPhase.idle,
    this.lastSyncedIso,
    this.lastSummary,
    this.errorMessage,
  });

  final SmartSyncPhase phase;
  final String? lastSyncedIso;
  final DriveSyncSummary? lastSummary;
  final String? errorMessage;

  SmartSyncState copyWith({
    SmartSyncPhase? phase,
    String? lastSyncedIso,
    DriveSyncSummary? lastSummary,
    String? errorMessage,
  }) => SmartSyncState(
    phase: phase ?? this.phase,
    lastSyncedIso: lastSyncedIso ?? this.lastSyncedIso,
    lastSummary: lastSummary ?? this.lastSummary,
    errorMessage: errorMessage,
  );
}

/// 3-second debounced incremental sync coordinator connecting Drift + Google Drive + legacy transports.
class SmartSyncNotifier extends Notifier<SmartSyncState> {
  static const _kHashesKey = 'kandly_drive_page_hashes_v1';
  Timer? _debounceTimer;
  Map<String, String> _lastSyncedHashes = {};
  bool _hydratedHashes = false;

  @override
  SmartSyncState build() {
    ref.onDispose(() {
      _debounceTimer?.cancel();
      _debounceTimer = null;
    });
    return const SmartSyncState();
  }

  void _ensureHashesLoaded() {
    if (_hydratedHashes) return;
    _hydratedHashes = true;
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs.getString(_kHashesKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _lastSyncedHashes = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {}
    }
  }

  Future<void> _saveHashes() async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_kHashesKey, jsonEncode(_lastSyncedHashes));
  }

  /// Schedules a debounced incremental sync (3 s default) so rapid stroke drawing
  /// batches cleanly into one minimal diff upload.
  void scheduleDebouncedSync({Duration delay = const Duration(seconds: 3)}) {
    final googleSession = ref.read(googleAuthProvider);
    final driveEnabled = ref.read(googleAuthProvider.notifier).driveSyncEnabled;
    if (!googleSession.isSignedIn || !driveEnabled) return;

    _debounceTimer?.cancel();
    state = state.copyWith(phase: SmartSyncPhase.scheduled);
    _debounceTimer = Timer(delay, () {
      syncNow();
    });
  }

  Future<DriveSyncSummary?> syncNow() async {
    _debounceTimer?.cancel();
    _ensureHashesLoaded();

    final authSvc = ref.read(googleAuthServiceProvider);
    var session = ref.read(googleAuthProvider);
    if (!session.isSignedIn) return null;

    state = state.copyWith(phase: SmartSyncPhase.syncing, errorMessage: null);
    try {
      session = await authSvc.ensureValidAccessToken(session);
      final client = http.Client();
      try {
        final driveClient = GoogleDriveSyncClient(client: client);
        final summary = await driveClient.syncIncremental(
          db: ref.read(appDatabaseProvider),
          accessToken: session.accessToken,
          lastSyncedPageHashes: _lastSyncedHashes,
        );
        await _saveHashes();
        state = state.copyWith(
          phase: SmartSyncPhase.synced,
          lastSyncedIso: summary.syncedAtIso,
          lastSummary: summary,
          errorMessage: null,
        );
        return summary;
      } finally {
        client.close();
      }
    } catch (err) {
      state = state.copyWith(
        phase: SmartSyncPhase.error,
        errorMessage: err.toString(),
      );
      return null;
    }
  }
}

final smartSyncProvider = NotifierProvider<SmartSyncNotifier, SmartSyncState>(
  SmartSyncNotifier.new,
);
