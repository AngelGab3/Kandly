import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/ai/ai_provider_config.dart';
import '../../../core/ai/direct_gemini_client.dart';
import '../../../core/ai/multi_provider_ai_client.dart';
import '../../../core/platform/apple_vision_ocr.dart';
import '../../../core/platform/file_picker_helper.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/graphic_cache_store.dart';
import '../../../core/storage/token_store.dart';
import '../../../core/sync/smart_sync_engine.dart';
import '../../session/data/local_mirror_repository.dart';
import '../../session/domain/study_models.dart';
import '../domain/local_flashcard_engine.dart';
import '../domain/local_manuscript_engine.dart';
import '../domain/notebook_models.dart';
import 'local_cnote_parser.dart';
import 'notebook_exporter.dart';

/// Infers audio MIME type from file header magic bytes for cached offline playback.
String detectAudioMimeType(Uint8List bytes) {
  if (bytes.length >= 12) {
    // RIFF....WAVE
    if (bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46) {
      return 'audio/wav';
    }
    // ....ftyp (MP4 / M4A)
    if (bytes[4] == 0x66 &&
        bytes[5] == 0x74 &&
        bytes[6] == 0x79 &&
        bytes[7] == 0x70) {
      return 'audio/mp4';
    }
    // OggS
    if (bytes[0] == 0x4F &&
        bytes[1] == 0x67 &&
        bytes[2] == 0x67 &&
        bytes[3] == 0x53) {
      return 'audio/ogg';
    }
    // EBML header (WebM / Matroska)
    if (bytes[0] == 0x1A &&
        bytes[1] == 0x45 &&
        bytes[2] == 0xDF &&
        bytes[3] == 0xA3) {
      return 'audio/webm';
    }
  }
  return 'audio/webm';
}

final _uuidRng = math.Random();

/// Generates an RFC-4122 UUID v4 string compatible with Postgres `uuid` columns.
String generateStudioUuid() {
  final b = List<int>.generate(16, (_) => _uuidRng.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int v) => v.toRadixString(16).padLeft(2, '0');
  return '${h(b[0])}${h(b[1])}${h(b[2])}${h(b[3])}-'
      '${h(b[4])}${h(b[5])}-'
      '${h(b[6])}${h(b[7])}-'
      '${h(b[8])}${h(b[9])}-'
      '${h(b[10])}${h(b[11])}${h(b[12])}${h(b[13])}${h(b[14])}${h(b[15])}';
}

enum StudioTransport { localMacLan, supabaseCloud, directGemini, offline }

class NotebookSyncState {
  const NotebookSyncState({
    required this.transport,
    this.pendingOpsCount = 0,
    this.lastSyncedIso,
  });

  final StudioTransport transport;
  final int pendingOpsCount;
  final String? lastSyncedIso;
}

/// Offline-first repository for Kandly Studio Notebooks with Hybrid LAN Fast-Path -> Supabase fallback.
String _normalizeCardFingerprint(String raw) {
  var s = raw.toLowerCase();
  const accents = <String, String>{
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  accents.forEach((k, v) => s = s.replaceAll(k, v));
  s = s.replaceAll(RegExp(r'\\[a-zA-Z]+'), ' ');
  s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

Set<String> _fingerprintTokens(String normalized) {
  return normalized
      .split(' ')
      .where((w) => w.length >= 2)
      .toSet();
}

double _jaccardSimilarity(Set<String> a, Set<String> b) {
  if (a.isEmpty || b.isEmpty) return 0.0;
  final inter = a.intersection(b).length;
  final union = a.union(b).length;
  return union == 0 ? 0.0 : inter / union;
}

/// Returns true if [candidate] duplicates an existing flashcard by normalized title,
/// prompt, or high token Jaccard similarity (>= 0.72).
bool isDuplicateStudyCard(StudyCard candidate, List<StudyCard> existing) {
  final candTitle = _normalizeCardFingerprint(candidate.title);
  final candPrompt = _normalizeCardFingerprint(candidate.promptLatex);
  final candTitleToks = _fingerprintTokens(candTitle);
  final candPromptToks = _fingerprintTokens(candPrompt);

  for (final ex in existing) {
    final exTitle = _normalizeCardFingerprint(ex.title);
    final exPrompt = _normalizeCardFingerprint(ex.promptLatex);
    if (candTitle.isNotEmpty && candTitle == exTitle) return true;
    if (candPrompt.isNotEmpty && candPrompt == exPrompt) return true;
    if (candTitleToks.length >= 2 &&
        _jaccardSimilarity(candTitleToks, _fingerprintTokens(exTitle)) >= 0.72) {
      return true;
    }
    if (candPromptToks.length >= 4 &&
        _jaccardSimilarity(candPromptToks, _fingerprintTokens(exPrompt)) >=
            0.78) {
      return true;
    }
  }
  return false;
}

class NotebookRepository {
  NotebookRepository({
    required AppDatabase db,
    required http.Client client,
    required BackendConfig Function() readConfig,
    GraphicCacheStore? cacheStore,
    DirectGeminiClient? directGeminiClient,
    MultiProviderAiClient? multiAiClient,
    AppleVisionOcrService? visionOcrService,
    TokenStore? tokenStore,
  }) : _db = db,
       _client = client,
       _readConfig = readConfig,
       _cacheStore = cacheStore ?? GraphicCacheStore.create(),
       _directGemini = directGeminiClient ?? DirectGeminiClient(client: client),
       _visionOcr = visionOcrService ?? AppleVisionOcrService(),
       _tokenStore = tokenStore ?? TokenStore() {
    _multiAi = multiAiClient ??
        MultiProviderAiClient(client: client, geminiClient: _directGemini);
  }

  final AppDatabase _db;
  final http.Client _client;
  final BackendConfig Function() _readConfig;
  final GraphicCacheStore _cacheStore;
  final DirectGeminiClient _directGemini;
  late final MultiProviderAiClient _multiAi;
  final AppleVisionOcrService _visionOcr;
  final TokenStore _tokenStore;

  Future<AiProviderBundle> _resolveAiBundle() async {
    final cfg = _readConfig();
    final stored = await _tokenStore.readAiProviderConfig();
    if (cfg.geminiApiKey.trim().isNotEmpty && stored.geminiApiKey.trim().isEmpty) {
      return stored.copyWith(
        geminiApiKey: cfg.geminiApiKey.trim(),
        geminiModel: cfg.geminiModel.trim().isNotEmpty
            ? cfg.geminiModel.trim()
            : stored.geminiModel,
      );
    }
    return stored;
  }

  static String pdfBackgroundCacheKey(
    String notebookId, {
    required String pageId,
    String? pdfAssetPath,
    int? pdfPageIndex,
  }) {
    if (pdfAssetPath != null &&
        pdfAssetPath.isNotEmpty &&
        pdfPageIndex != null) {
      return 'pdfbg_${notebookId}_${pdfAssetPath}_$pdfPageIndex';
    }
    return 'pdfbg_${notebookId}_$pageId';
  }

  static String pageAudioCacheKey(String notebookId, String pageId) =>
      'audio_${notebookId}_$pageId';

  bool? _lastLanReachable;
  DateTime? _lastLanCheck;

  String _localBaseUrl(BackendConfig cfg) {
    final trimmed = cfg.localBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return trimmed.isNotEmpty
        ? trimmed
        : LocalMirrorClient.detectDefaultLocalUrl();
  }

  String _supabaseBaseUrl(BackendConfig cfg) =>
      cfg.supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Map<String, String> _supabaseHeaders(BackendConfig cfg) {
    final token = cfg.supabaseAccessToken.isNotEmpty
        ? cfg.supabaseAccessToken
        : cfg.supabaseAnonKey;
    return {
      'apikey': cfg.supabaseAnonKey,
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  /// Hybrid Smart Routing probe: prefers Mac FastAPI LAN fast-path when reachable.
  Future<StudioTransport> detectTransport({bool forceProbe = false}) async {
    final cfg = _readConfig();
    final now = DateTime.now();
    final cacheValid =
        !forceProbe &&
        _lastLanCheck != null &&
        now.difference(_lastLanCheck!).inSeconds < 12 &&
        _lastLanReachable != null;

    if (cacheValid && _lastLanReachable == true) {
      return StudioTransport.localMacLan;
    }

    final localUrl = _localBaseUrl(cfg);
    if (localUrl.isNotEmpty) {
      try {
        final resp = await _client
            .get(Uri.parse('$localUrl/health'))
            .timeout(const Duration(milliseconds: 1400));
        if (resp.statusCode == 200) {
          _lastLanReachable = true;
          _lastLanCheck = now;
          return StudioTransport.localMacLan;
        }
      } catch (_) {}
    }

    _lastLanReachable = false;
    _lastLanCheck = now;

    if (cfg.supabaseUrl.isNotEmpty && cfg.supabaseAnonKey.isNotEmpty) {
      return StudioTransport.supabaseCloud;
    }
    if (cfg.hasGeminiByok) {
      return StudioTransport.directGemini;
    }
    return StudioTransport.offline;
  }

  Future<({List<StudioNotebook> notebooks, StudioTransport transport})>
  listNotebooks() async {
    final transport = await detectTransport();
    final cfg = _readConfig();

    if (transport == StudioTransport.localMacLan) {
      try {
        final resp = await _client
            .get(Uri.parse('${_localBaseUrl(cfg)}/notebooks'))
            .timeout(const Duration(seconds: 6));
        if (resp.statusCode == 200) {
          final decoded =
              jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
          final remote = (decoded['notebooks'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(StudioNotebook.fromJson)
              .toList();
          for (final nb in remote) {
            try {
              final existing = await _db.loadLocalNotebookDocument(nb.id);
              await _db.upsertLocalNotebook(
                existing != null
                    ? nb.copyWith(pages: existing.pages)
                    : nb,
              );
            } catch (_) {}
          }
          try {
            final merged = await _db.loadLocalNotebooks();
            if (merged.isNotEmpty || remote.isEmpty) {
              return (notebooks: merged, transport: transport);
            }
          } catch (_) {}
          return (notebooks: remote, transport: transport);
        }
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        final resp = await _client
            .get(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/notebooks?select=*&order=updated_at.desc',
              ),
              headers: _supabaseHeaders(cfg),
            )
            .timeout(const Duration(seconds: 8));
        if (resp.statusCode == 200) {
          final list = (jsonDecode(utf8.decode(resp.bodyBytes)) as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .map(StudioNotebook.fromJson)
              .toList();
          for (final nb in list) {
            final existing = await _db.loadLocalNotebookDocument(nb.id);
            await _db.upsertLocalNotebook(
              existing != null ? nb.copyWith(pages: existing.pages) : nb,
            );
          }
        }
      } catch (_) {}
    }

    final local = await _db.loadLocalNotebooks();
    return (
      notebooks: local,
      transport: local.isEmpty ? StudioTransport.offline : transport,
    );
  }

  Future<StudioNotebook> createNotebook({
    required String title,
    required String subjectArea,
    String language = 'es',
    String? folderId,
    String folderName = '',
    String coverColor = '#E65C00',
    NotebookCoverStyle coverStyle = NotebookCoverStyle.classic,
    bool includeInFlashcards = true,
    PaperTemplate defaultTemplate = PaperTemplate.dotGrid,
    PageOrientation orientation = PageOrientation.portrait,
    int initialPages = 1,
  }) async {
    final transport = await detectTransport();
    final cfg = _readConfig();

    if (transport == StudioTransport.localMacLan) {
      try {
        final resp = await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/notebooks'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'title': title,
                'subject_area': subjectArea,
                'language': language,
                if (folderId != null && folderId.isNotEmpty) 'folder_id': folderId,
                'folder_name': folderName,
                'cover_color': coverColor,
                'cover_style': coverStyle.wire,
                'include_in_flashcards': includeInFlashcards,
                'default_template': defaultTemplate.wire,
                'initial_pages': initialPages,
                'orientation': orientation.wire,
              }),
            )
            .timeout(const Duration(seconds: 8));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final doc = StudioNotebook.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
          if (doc.id.isNotEmpty) {
            await _db.upsertLocalNotebook(doc);
            return doc;
          }
        }
      } catch (_) {}
    }

    // Pure offline / Supabase-cloud creation using real RFC-4122 UUIDs
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final nbId = generateStudioUuid();
    final pages = [
      for (var i = 0; i < initialPages; i++)
        NotebookPage(
          id: generateStudioUuid(),
          notebookId: nbId,
          pageIndex: i,
          orientation: orientation,
          template: defaultTemplate,
          updatedAt: nowIso,
        ),
    ];
    final localDoc = StudioNotebook(
      id: nbId,
      title: title,
      subjectArea: subjectArea,
      language: language,
      folderId: folderId,
      folderName: folderName,
      coverColor: coverColor,
      coverStyle: coverStyle,
      includeInFlashcards: includeInFlashcards,
      defaultTemplate: defaultTemplate,
      pageCount: pages.length,
      updatedAt: nowIso,
      pages: pages,
    );
    await _db.upsertLocalNotebook(localDoc);
    if (transport == StudioTransport.supabaseCloud) {
      await _ensureNotebookExistsInSupabase(cfg, localDoc);
    }
    return localDoc;
  }

  // ---------------- Folders CRUD & Notebook Organization ----------------

  Future<List<NotebookFolder>> listFolders() async {
    final transport = await detectTransport();
    final cfg = _readConfig();
    if (transport == StudioTransport.localMacLan) {
      try {
        final resp = await _client
            .get(Uri.parse('${_localBaseUrl(cfg)}/folders'))
            .timeout(const Duration(seconds: 6));
        if (resp.statusCode == 200) {
          final decoded =
              jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
          final list = (decoded['folders'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(NotebookFolder.fromJson)
              .toList();
          for (final f in list) {
            try {
              await _db.upsertLocalFolder(f);
            } catch (_) {}
          }
          try {
            return await _db.loadLocalFolders();
          } catch (_) {
            return list;
          }
        }
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        final resp = await _client
            .get(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/notebook_folders?select=*&order=sort_order.asc',
              ),
              headers: _supabaseHeaders(cfg),
            )
            .timeout(const Duration(seconds: 8));
        if (resp.statusCode == 200) {
          final list = (jsonDecode(utf8.decode(resp.bodyBytes)) as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .map(NotebookFolder.fromJson)
              .toList();
          for (final f in list) {
            try {
              await _db.upsertLocalFolder(f);
            } catch (_) {}
          }
          try {
            return await _db.loadLocalFolders();
          } catch (_) {
            return list;
          }
        }
      } catch (_) {}
    }
    try {
      return await _db.loadLocalFolders();
    } catch (_) {
      return const [];
    }
  }

  Future<NotebookFolder> createFolder({
    required String name,
    String subjectArea = 'interdisciplinary',
    String coverColor = '#3B82C4',
    bool includeInFlashcards = true,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final folder = NotebookFolder(
      id: generateStudioUuid(),
      name: name.trim(),
      subjectArea: subjectArea,
      coverColor: coverColor,
      includeInFlashcards: includeInFlashcards,
      createdAt: nowIso,
      updatedAt: nowIso,
    );
    await _db.upsertLocalFolder(folder);

    final transport = await detectTransport();
    final cfg = _readConfig();
    if (transport == StudioTransport.localMacLan) {
      try {
        await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/folders'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'folder_id': folder.id,
                'name': folder.name,
                'subject_area': folder.subjectArea,
                'cover_color': folder.coverColor,
                'include_in_flashcards': folder.includeInFlashcards,
              }),
            )
            .timeout(const Duration(seconds: 6));
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        await _client
            .post(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/notebook_folders?on_conflict=id',
              ),
              headers: {
                ..._supabaseHeaders(cfg),
                'Prefer': 'resolution=merge-duplicates,return=minimal',
              },
              body: jsonEncode([
                {
                  'id': folder.id,
                  'name': folder.name,
                  'subject_area': folder.subjectArea,
                  'cover_color': folder.coverColor,
                  'include_in_flashcards': folder.includeInFlashcards,
                  'sort_order': folder.sortOrder,
                },
              ]),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    return folder;
  }

  Future<NotebookFolder> updateFolder(NotebookFolder folder) async {
    final updated = folder.copyWith(
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    await _db.upsertLocalFolder(updated);

    final transport = await detectTransport();
    final cfg = _readConfig();
    if (transport == StudioTransport.localMacLan) {
      try {
        await _client
            .patch(
              Uri.parse('${_localBaseUrl(cfg)}/folders/${updated.id}'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'name': updated.name,
                'subject_area': updated.subjectArea,
                'cover_color': updated.coverColor,
                'include_in_flashcards': updated.includeInFlashcards,
                'sort_order': updated.sortOrder,
              }),
            )
            .timeout(const Duration(seconds: 6));
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        await _client
            .patch(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/notebook_folders?id=eq.${updated.id}',
              ),
              headers: _supabaseHeaders(cfg),
              body: jsonEncode({
                'name': updated.name,
                'subject_area': updated.subjectArea,
                'cover_color': updated.coverColor,
                'include_in_flashcards': updated.includeInFlashcards,
                'updated_at': updated.updatedAt,
              }),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    return updated;
  }

  Future<void> deleteFolder(String folderId) async {
    await _db.deleteLocalFolder(folderId);
    final transport = await detectTransport();
    final cfg = _readConfig();
    if (transport == StudioTransport.localMacLan) {
      try {
        await _client
            .delete(Uri.parse('${_localBaseUrl(cfg)}/folders/$folderId'))
            .timeout(const Duration(seconds: 6));
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        await _client
            .delete(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/notebook_folders?id=eq.$folderId',
              ),
              headers: _supabaseHeaders(cfg),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
  }

  Future<StudioNotebook> updateNotebookMetadata(StudioNotebook updated) async {
    final stamped = updated.copyWith(
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    await _db.upsertLocalNotebook(stamped);

    final transport = await detectTransport();
    final cfg = _readConfig();
    if (transport == StudioTransport.localMacLan) {
      try {
        await _client
            .patch(
              Uri.parse('${_localBaseUrl(cfg)}/notebooks/${stamped.id}'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'title': stamped.title,
                'subject_area': stamped.subjectArea,
                'folder_id': stamped.folderId,
                'clear_folder': stamped.folderId == null,
                'folder_name': stamped.folderName,
                'cover_color': stamped.coverColor,
                'cover_style': stamped.coverStyle.wire,
                'include_in_flashcards': stamped.includeInFlashcards,
                'structured_doc_markdown': stamped.structuredDocMarkdown,
              }),
            )
            .timeout(const Duration(seconds: 6));
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        await _client
            .patch(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/notebooks?id=eq.${stamped.id}',
              ),
              headers: _supabaseHeaders(cfg),
              body: jsonEncode({
                'title': stamped.title,
                'subject_area': stamped.subjectArea,
                'folder_id': stamped.folderId,
                'folder_name': stamped.folderName,
                'cover_color': stamped.coverColor,
                'cover_style': stamped.coverStyle.wire,
                'include_in_flashcards': stamped.includeInFlashcards,
                'structured_doc_markdown': stamped.structuredDocMarkdown,
                'updated_at': stamped.updatedAt,
              }),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    return stamped;
  }

  Future<void> batchDeleteNotebooks(List<String> notebookIds) async {
    if (notebookIds.isEmpty) return;
    final transport = await detectTransport();
    final cfg = _readConfig();
    if (transport == StudioTransport.localMacLan) {
      try {
        await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/notebooks/batch-delete'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'ids': notebookIds}),
            )
            .timeout(const Duration(seconds: 10));
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        final idList = notebookIds.map(Uri.encodeComponent).join(',');
        await _client
            .delete(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/notebooks?id=in.($idList)',
              ),
              headers: _supabaseHeaders(cfg),
            )
            .timeout(const Duration(seconds: 10));
      } catch (_) {}
    }
    for (final id in notebookIds) {
      await _db.deleteLocalNotebook(id);
    }
  }

  Future<bool> _ensureNotebookExistsOnMac(
    BackendConfig cfg,
    StudioNotebook localDoc,
  ) async {
    try {
      final resp = await _client
          .post(
            Uri.parse('${_localBaseUrl(cfg)}/notebooks'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'notebook_id': localDoc.id,
              'initial_page_ids': localDoc.pages.map((p) => p.id).toList(),
              'title': localDoc.title,
              'subject_area': localDoc.subjectArea,
              'language': localDoc.language,
              if (localDoc.folderId != null && localDoc.folderId!.isNotEmpty)
                'folder_id': localDoc.folderId,
              'folder_name': localDoc.folderName,
              'cover_color': localDoc.coverColor,
              'cover_style': localDoc.coverStyle.wire,
              'include_in_flashcards': localDoc.includeInFlashcards,
              'default_template': localDoc.defaultTemplate.wire,
              'initial_pages': localDoc.pages.isNotEmpty
                  ? localDoc.pages.length
                  : 1,
              'orientation': localDoc.pages.isNotEmpty
                  ? localDoc.pages.first.orientation.wire
                  : 'portrait',
            }),
          )
          .timeout(const Duration(seconds: 8));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _ensureNotebookExistsInSupabase(
    BackendConfig cfg,
    StudioNotebook localDoc,
  ) async {
    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final nbResp = await _client
          .post(
            Uri.parse('${_supabaseBaseUrl(cfg)}/rest/v1/notebooks?on_conflict=id'),
            headers: {
              ..._supabaseHeaders(cfg),
              'Prefer': 'resolution=merge-duplicates,return=minimal',
            },
            body: jsonEncode([
              {
                'id': localDoc.id,
                'source_type': localDoc.sourceType,
                'source_path': 'kandly://${localDoc.id}',
                'title': localDoc.title,
                'subject_area': localDoc.subjectArea,
                'language': localDoc.language,
                if (localDoc.folderId != null && localDoc.folderId!.isNotEmpty)
                  'folder_id': localDoc.folderId,
                'folder_name': localDoc.folderName,
                'cover_color': localDoc.coverColor,
                'cover_style': localDoc.coverStyle.wire,
                'include_in_flashcards': localDoc.includeInFlashcards,
                'structured_doc_markdown': localDoc.structuredDocMarkdown,
                'default_template': localDoc.defaultTemplate.wire,
                'page_count': localDoc.pages.length,
                'last_synced_at': nowIso,
                'updated_at': localDoc.updatedAt.isNotEmpty
                    ? localDoc.updatedAt
                    : nowIso,
              },
            ]),
          )
          .timeout(const Duration(seconds: 8));
      if (nbResp.statusCode < 200 || nbResp.statusCode >= 300) return false;

      if (localDoc.pages.isNotEmpty) {
        final pageRows = [
          for (final p in localDoc.pages)
            {
              'id': p.id,
              'notebook_id': localDoc.id,
              'page_index': p.pageIndex,
              'external_page_id': p.id,
              'content_hash': 'studio_${p.strokes.length}',
              'stroke_count': p.strokes.length,
              'ocr_markdown': p.ocrMarkdown,
              'structured_doc_markdown': p.structuredDocMarkdown,
              'processed_at': nowIso,
              'orientation': p.orientation.wire,
              'template': p.template.wire,
              'is_bookmarked': p.isBookmarked,
              'page_width': p.width,
              'page_height': p.height,
              'audio_duration_ms': p.audioDurationMs,
              'updated_at': p.updatedAt.isNotEmpty ? p.updatedAt : nowIso,
            },
        ];
        final pgResp = await _client
            .post(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/note_pages?on_conflict=id',
              ),
              headers: {
                ..._supabaseHeaders(cfg),
                'Prefer': 'resolution=merge-duplicates,return=minimal',
              },
              body: jsonEncode(pageRows),
            )
            .timeout(const Duration(seconds: 8));
        if (pgResp.statusCode < 200 || pgResp.statusCode >= 300) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<StudioNotebook?> loadNotebook(String notebookId) async {
    final transport = await detectTransport();
    final cfg = _readConfig();
    var pendingOps = const <PendingNotebookOp>[];
    try {
      pendingOps = await _db.loadPendingNotebookOps(notebookId);
    } catch (_) {}

    // Flush pending local delta ops before pulling remote so local ink is never overwritten
    if (pendingOps.isNotEmpty) {
      try {
        await flushPendingOps(notebookId: notebookId);
      } catch (_) {}
    }

    if (transport == StudioTransport.localMacLan) {
      try {
        final resp = await _client
            .get(Uri.parse('${_localBaseUrl(cfg)}/notebooks/$notebookId'))
            .timeout(const Duration(seconds: 8));
        if (resp.statusCode == 200) {
          final doc = StudioNotebook.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
          try {
            await _db.upsertLocalNotebook(doc);
          } catch (_) {}
          return doc;
        }
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      final cloudDoc = await _pullNotebookFromSupabase(cfg, notebookId);
      if (cloudDoc != null) {
        return cloudDoc;
      }
    }
    try {
      return await _db.loadLocalNotebookDocument(notebookId);
    } catch (_) {
      return null;
    }
  }

  Future<StudioNotebook?> _pullNotebookFromSupabase(
    BackendConfig cfg,
    String notebookId,
  ) async {
    try {
      final base = _supabaseBaseUrl(cfg);
      final headers = _supabaseHeaders(cfg);
      final nbFut = _client
          .get(
            Uri.parse('$base/rest/v1/notebooks?id=eq.$notebookId&select=*'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 8));
      final pagesFut = _client
          .get(
            Uri.parse(
              '$base/rest/v1/note_pages?notebook_id=eq.$notebookId&select=*&order=page_index.asc',
            ),
            headers: headers,
          )
          .timeout(const Duration(seconds: 8));
      final objsFut = _client
          .get(
            Uri.parse(
              '$base/rest/v1/notebook_objects?notebook_id=eq.$notebookId&select=*&order=z_index.asc',
            ),
            headers: headers,
          )
          .timeout(const Duration(seconds: 8));
      final opsFut = _client
          .get(
            Uri.parse(
              '$base/rest/v1/notebook_ops?notebook_id=eq.$notebookId&select=*&order=op_seq.asc',
            ),
            headers: headers,
          )
          .timeout(const Duration(seconds: 10));

      final responses = await Future.wait([nbFut, pagesFut, objsFut, opsFut]);
      final nbResp = responses[0];
      final pagesResp = responses[1];
      final objsResp = responses[2];
      final opsResp = responses[3];

      if (nbResp.statusCode != 200) return null;
      final nbRows =
          (jsonDecode(utf8.decode(nbResp.bodyBytes, allowMalformed: true))
                  as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .toList();
      final localDoc = await _db.loadLocalNotebookDocument(notebookId);
      if (nbRows.isEmpty && localDoc == null) return null;

      final remotePages = pagesResp.statusCode == 200
          ? (jsonDecode(utf8.decode(pagesResp.bodyBytes, allowMalformed: true))
                    as List<dynamic>)
                .whereType<Map<String, dynamic>>()
                .toList()
          : const <Map<String, dynamic>>[];
      final remoteObjects = objsResp.statusCode == 200
          ? (jsonDecode(utf8.decode(objsResp.bodyBytes, allowMalformed: true))
                    as List<dynamic>)
                .whereType<Map<String, dynamic>>()
                .toList()
          : const <Map<String, dynamic>>[];
      final remoteOps = opsResp.statusCode == 200
          ? (jsonDecode(utf8.decode(opsResp.bodyBytes, allowMalformed: true))
                    as List<dynamic>)
                .whereType<Map<String, dynamic>>()
                .toList()
          : const <Map<String, dynamic>>[];

      final localPagesById = {
        if (localDoc != null)
          for (final p in localDoc.pages) p.id: p,
      };
      final objectsByPage = <String, List<CanvasObject>>{};
      for (final rawObj in remoteObjects) {
        final pid = rawObj['page_id']?.toString() ?? '';
        if (pid.isEmpty) continue;
        objectsByPage.putIfAbsent(pid, () => []).add(_parseCloudObject(rawObj));
      }

      // Replay ALL remote ops in op_seq order on top of the seeded pages.
      // Because replayNotebookOps is idempotent by stroke/object/page ID, full replay
      // eliminates Mac-SQLite vs Supabase-Postgres op_seq namespace collisions, avoids
      // dropping page_insert pages or resurrecting page_delete/delete_object rows on
      // subsequent pulls, and preserves LAN-only strokes when lastAppliedSeq == 0.
      List<NotebookPage> basePages;
      if (remotePages.isNotEmpty) {
        final remotePageIds = <String>{};
        basePages = [
          for (final rp in remotePages)
            () {
              final pid = rp['id']?.toString() ?? '';
              remotePageIds.add(pid);
              final lp = localPagesById[pid];
              final cloudObjs = objectsByPage[pid] ?? const <CanvasObject>[];
              final mergedObjs = <String, CanvasObject>{
                if (lp != null)
                  for (final o in lp.objects) o.id: o,
                for (final o in cloudObjs) o.id: o,
              };
              final remoteAudioDur =
                  (rp['audio_duration_ms'] as num?)?.toInt() ?? 0;
              final mergedAudioDur = math.max(
                remoteAudioDur,
                lp?.audioDurationMs ?? 0,
              );
              return NotebookPage(
                id: pid,
                notebookId: notebookId,
                pageIndex: (rp['page_index'] as num?)?.toInt() ?? 0,
                orientation: PageOrientation.fromWire(
                  rp['orientation']?.toString(),
                ),
                template: PaperTemplate.fromWire(rp['template']?.toString()),
                isBookmarked: rp['is_bookmarked'] == true,
                pdfAssetPath:
                    rp['pdf_storage_path']?.toString() ??
                    rp['pdf_asset_path']?.toString() ??
                    lp?.pdfAssetPath,
                pdfPageIndex:
                    (rp['pdf_page_index'] as num?)?.toInt() ?? lp?.pdfPageIndex,
                audioAssetPath:
                    rp['audio_storage_path']?.toString() ??
                    rp['audio_asset_path']?.toString() ??
                    lp?.audioAssetPath,
                audioDurationMs: mergedAudioDur,
                ocrMarkdown: rp['ocr_markdown']?.toString() ?? '',
                structuredDocMarkdown:
                    rp['structured_doc_markdown']?.toString() ??
                    lp?.structuredDocMarkdown ??
                    '',
                strokes: lp?.strokes ?? const <InkStroke>[],
                objects: mergedObjs.values.toList(),
                updatedAt: rp['updated_at']?.toString() ?? '',
              );
            }(),
        ];
        if (localDoc != null) {
          for (final lp in localDoc.pages) {
            if (!remotePageIds.contains(lp.id)) {
              basePages.add(lp);
            }
          }
        }
      } else {
        basePages = localDoc?.pages ?? const <NotebookPage>[];
      }

      final baseNb = nbRows.isNotEmpty
          ? StudioNotebook.fromJson(nbRows.first).copyWith(
              pages: basePages,
              pageCount: basePages.length,
              latestOpSeq: 0,
            )
          : localDoc!.copyWith(
              pages: basePages,
              pageCount: basePages.length,
              latestOpSeq: 0,
            );

      final converged = replayNotebookOps(baseNb, remoteOps);
      await _db.upsertLocalNotebook(converged);
      return converged;
    } catch (_) {
      return null;
    }
  }

  static CanvasObject _parseCloudObject(Map<String, dynamic> raw) {
    final dataField = raw['data'] ?? raw['data_json'];
    Map<String, dynamic> parsedData = const {};
    if (dataField is Map<String, dynamic>) {
      parsedData = Map<String, dynamic>.from(dataField);
    } else if (dataField is String && dataField.isNotEmpty) {
      try {
        final decoded = jsonDecode(dataField);
        if (decoded is Map<String, dynamic>) {
          parsedData = decoded;
        }
      } catch (_) {}
    }
    return CanvasObject(
      id: raw['id']?.toString() ?? '',
      pageId: raw['page_id']?.toString() ?? '',
      objectType: CanvasObjectType.fromWire(raw['object_type']?.toString()),
      x: (raw['x'] as num?)?.toDouble() ?? 0.0,
      y: (raw['y'] as num?)?.toDouble() ?? 0.0,
      width: (raw['width'] as num?)?.toDouble() ?? 180.0,
      height: (raw['height'] as num?)?.toDouble() ?? 64.0,
      rotation: (raw['rotation'] as num?)?.toDouble() ?? 0.0,
      zIndex: (raw['z_index'] as num?)?.toInt() ?? 0,
      data: parsedData,
    );
  }

  /// Deterministically replays append-only `notebook_ops` (ordered by `op_seq`) onto a [StudioNotebook].
  static StudioNotebook replayNotebookOps(
    StudioNotebook base,
    List<Map<String, dynamic>> rawOps,
  ) {
    final pages = List<NotebookPage>.from(base.pages);
    var maxSeq = base.latestOpSeq;

    int findPageIdx(String? pageId) {
      if (pageId == null || pageId.isEmpty) return -1;
      return pages.indexWhere((p) => p.id == pageId);
    }

    for (final op in rawOps) {
      final opSeq = (op['op_seq'] as num?)?.toInt();
      if (opSeq != null && opSeq > maxSeq) {
        maxSeq = opSeq;
      }
      final opType = op['op_type']?.toString() ?? '';
      final pageId = op['page_id']?.toString();
      final payloadRaw = op['payload'];
      final payload = payloadRaw is Map<String, dynamic>
          ? payloadRaw
          : (payloadRaw is String && payloadRaw.isNotEmpty
                ? (jsonDecode(payloadRaw) as Map<String, dynamic>)
                : const <String, dynamic>{});

      switch (opType) {
        case 'add_stroke':
          final pIdx = findPageIdx(pageId);
          final stMap = payload['stroke'];
          if (pIdx >= 0 && stMap is Map<String, dynamic>) {
            final stroke = InkStroke.fromJson(stMap);
            final cur = pages[pIdx];
            pages[pIdx] = cur.copyWith(
              strokes: [
                ...cur.strokes.where((s) => s.id != stroke.id),
                stroke,
              ],
            );
          }
          break;

        case 'delete_stroke':
          final pIdx = findPageIdx(pageId);
          if (pIdx >= 0) {
            final ids = <String>{
              for (final x in (payload['stroke_ids'] as List<dynamic>? ?? const []))
                x.toString(),
              if (payload['stroke_id'] != null) payload['stroke_id'].toString(),
            };
            if (ids.isNotEmpty) {
              final cur = pages[pIdx];
              pages[pIdx] = cur.copyWith(
                strokes: cur.strokes.where((s) => !ids.contains(s.id)).toList(),
              );
            }
          }
          break;

        case 'update_stroke':
          final pIdx = findPageIdx(pageId);
          if (pIdx >= 0) {
            final updates = <InkStroke>[];
            final listRaw = payload['strokes'];
            if (listRaw is List<dynamic>) {
              for (final s in listRaw.whereType<Map<String, dynamic>>()) {
                updates.add(InkStroke.fromJson(s));
              }
            }
            if (payload['stroke'] is Map<String, dynamic>) {
              updates.add(
                InkStroke.fromJson(payload['stroke'] as Map<String, dynamic>),
              );
            }
            if (updates.isNotEmpty) {
              final byId = {for (final s in updates) s.id: s};
              final cur = pages[pIdx];
              final replaced = [
                for (final s in cur.strokes) byId[s.id] ?? s,
              ];
              final existingIds = replaced.map((s) => s.id).toSet();
              for (final s in updates) {
                if (!existingIds.contains(s.id)) {
                  replaced.add(s);
                }
              }
              pages[pIdx] = cur.copyWith(strokes: replaced);
            }
          }
          break;

        case 'replace_strokes':
          final pIdx = findPageIdx(pageId);
          if (pIdx >= 0) {
            final cur = pages[pIdx];
            if (payload['strokes'] is List<dynamic>) {
              final full = (payload['strokes'] as List<dynamic>)
                  .whereType<Map<String, dynamic>>()
                  .map(InkStroke.fromJson)
                  .toList();
              pages[pIdx] = cur.copyWith(strokes: full);
            } else {
              final removeIds = (payload['remove_ids'] as List<dynamic>? ?? const [])
                  .map((e) => e.toString())
                  .toSet();
              final added = (payload['add_strokes'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .map(InkStroke.fromJson)
                  .toList();
              final addedIds = added.map((s) => s.id).toSet();
              pages[pIdx] = cur.copyWith(
                strokes: [
                  ...cur.strokes.where(
                    (s) => !removeIds.contains(s.id) && !addedIds.contains(s.id),
                  ),
                  ...added,
                ],
              );
            }
          }
          break;

        case 'upsert_object':
          final pIdx = findPageIdx(pageId);
          final objMap = payload['object'];
          if (pIdx >= 0 && objMap is Map<String, dynamic>) {
            final parsed = _parseCloudObject({
              ...objMap,
              'page_id': objMap['page_id'] ?? pageId,
            });
            final cur = pages[pIdx];
            pages[pIdx] = cur.copyWith(
              objects: [
                ...cur.objects.where((o) => o.id != parsed.id),
                parsed,
              ],
            );
          }
          break;

        case 'delete_object':
          final delId = payload['object_id']?.toString();
          if (delId != null && delId.isNotEmpty) {
            final pIdx = findPageIdx(pageId);
            if (pIdx >= 0) {
              final cur = pages[pIdx];
              pages[pIdx] = cur.copyWith(
                objects: cur.objects.where((o) => o.id != delId).toList(),
              );
            } else {
              for (var i = 0; i < pages.length; i++) {
                if (pages[i].objects.any((o) => o.id == delId)) {
                  pages[i] = pages[i].copyWith(
                    objects: pages[i].objects
                        .where((o) => o.id != delId)
                        .toList(),
                  );
                }
              }
            }
          }
          break;

        case 'page_meta':
          final pIdx = findPageIdx(pageId);
          if (pIdx >= 0) {
            final cur = pages[pIdx];
            pages[pIdx] = cur.copyWith(
              orientation: payload.containsKey('orientation')
                  ? PageOrientation.fromWire(payload['orientation']?.toString())
                  : cur.orientation,
              template: payload.containsKey('template')
                  ? PaperTemplate.fromWire(payload['template']?.toString())
                  : cur.template,
              isBookmarked: payload.containsKey('is_bookmarked')
                  ? payload['is_bookmarked'] == true
                  : cur.isBookmarked,
              ocrMarkdown: payload.containsKey('ocr_markdown')
                  ? payload['ocr_markdown']?.toString() ?? ''
                  : cur.ocrMarkdown,
              structuredDocMarkdown: payload.containsKey('structured_doc_markdown')
                  ? payload['structured_doc_markdown']?.toString() ?? ''
                  : cur.structuredDocMarkdown,
            );
          }
          break;

        case 'page_insert':
          final newPid =
              payload['page_id']?.toString() ?? pageId ?? generateStudioUuid();
          final insertIdx = ((payload['page_index'] as num?)?.toInt() ??
                  pages.length)
              .clamp(0, pages.length);
          final strokes = (payload['strokes'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(InkStroke.fromJson)
              .toList();
          final objs = (payload['objects'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(
                (o) => _parseCloudObject({...o, 'page_id': newPid}),
              )
              .toList();
          final newPage = NotebookPage(
            id: newPid,
            notebookId: base.id,
            pageIndex: insertIdx,
            orientation: PageOrientation.fromWire(
              payload['orientation']?.toString(),
            ),
            template: PaperTemplate.fromWire(payload['template']?.toString()),
            isBookmarked: payload['is_bookmarked'] == true,
            pdfAssetPath: payload['pdf_asset_path']?.toString(),
            pdfPageIndex: (payload['pdf_page_index'] as num?)?.toInt(),
            ocrMarkdown: payload['ocr_markdown']?.toString() ?? '',
            strokes: strokes,
            objects: objs,
            updatedAt: op['created_at']?.toString() ?? '',
          );
          final existingIdx = pages.indexWhere((p) => p.id == newPid);
          if (existingIdx >= 0) {
            final cur = pages[existingIdx];
            final mergedStrokes = <String, InkStroke>{
              for (final s in cur.strokes) s.id: s,
              for (final s in strokes) s.id: s,
            };
            final mergedObjects = <String, CanvasObject>{
              for (final o in cur.objects) o.id: o,
              for (final o in objs) o.id: o,
            };
            pages[existingIdx] = cur.copyWith(
              orientation: payload.containsKey('orientation')
                  ? newPage.orientation
                  : cur.orientation,
              template: payload.containsKey('template')
                  ? newPage.template
                  : cur.template,
              isBookmarked: payload.containsKey('is_bookmarked')
                  ? newPage.isBookmarked
                  : cur.isBookmarked,
              pdfAssetPath: newPage.pdfAssetPath ?? cur.pdfAssetPath,
              pdfPageIndex: newPage.pdfPageIndex ?? cur.pdfPageIndex,
              ocrMarkdown: newPage.ocrMarkdown.isNotEmpty
                  ? newPage.ocrMarkdown
                  : cur.ocrMarkdown,
              strokes: mergedStrokes.values.toList(),
              objects: mergedObjects.values.toList(),
            );
          } else {
            pages.insert(insertIdx, newPage);
          }
          for (var i = 0; i < pages.length; i++) {
            pages[i] = pages[i].copyWith(pageIndex: i);
          }
          break;

        case 'page_delete':
          final targetPid = payload['page_id']?.toString() ?? pageId ?? '';
          if (targetPid.isNotEmpty) {
            pages.removeWhere((p) => p.id == targetPid);
            for (var i = 0; i < pages.length; i++) {
              pages[i] = pages[i].copyWith(pageIndex: i);
            }
          }
          break;

        case 'page_reorder':
          final orderedIds = (payload['page_ids'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList();
          if (orderedIds.isNotEmpty) {
            final byId = {for (final p in pages) p.id: p};
            final reordered = <NotebookPage>[];
            for (final id in orderedIds) {
              final found = byId.remove(id);
              if (found != null) reordered.add(found);
            }
            reordered.addAll(byId.values);
            pages
              ..clear()
              ..addAll([
                for (var i = 0; i < reordered.length; i++)
                  reordered[i].copyWith(pageIndex: i),
              ]);
          }
          break;

        case 'audio_attach':
          final pIdx = findPageIdx(pageId);
          if (pIdx >= 0) {
            final cur = pages[pIdx];
            pages[pIdx] = cur.copyWith(
              audioAssetPath:
                  payload['audio_asset_path']?.toString() ?? cur.audioAssetPath,
              audioDurationMs:
                  (payload['audio_duration_ms'] as num?)?.toInt() ??
                  cur.audioDurationMs,
            );
          }
          break;
      }
    }

    return base.copyWith(
      pages: pages,
      pageCount: pages.length,
      latestOpSeq: maxSeq,
    );
  }

  Future<void> deleteNotebook(String notebookId) async {
    final transport = await detectTransport();
    final cfg = _readConfig();
    if (transport == StudioTransport.localMacLan) {
      try {
        await _client
            .delete(Uri.parse('${_localBaseUrl(cfg)}/notebooks/$notebookId'))
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        await _client
            .delete(
              Uri.parse(
                '${_supabaseBaseUrl(cfg)}/rest/v1/notebooks?id=eq.$notebookId',
              ),
              headers: _supabaseHeaders(cfg),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    await _db.deleteLocalNotebook(notebookId);
  }

  /// Persist page change locally immediately (offline-first) and enqueue idempotent delta ops.
  Future<void> savePageAndEnqueueOps({
    required StudioNotebook notebook,
    required NotebookPage updatedPage,
    required List<NotebookOp> ops,
    bool createSnapshot = false,
  }) async {
    await _db.upsertLocalNotebookPage(updatedPage);
    await _db.upsertLocalNotebook(
      notebook.copyWith(
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        pageCount: notebook.pages.length,
      ),
    );
    for (final op in ops) {
      await _db.enqueueNotebookOp(op);
    }
    await flushPendingOps(
      notebookId: notebook.id,
      createSnapshot: createSnapshot,
    );
  }

  Future<void> saveWholeNotebookAndEnqueueOps({
    required StudioNotebook notebook,
    required List<NotebookOp> ops,
    bool createSnapshot = false,
  }) async {
    await _db.upsertLocalNotebook(
      notebook.copyWith(
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        pageCount: notebook.pages.length,
      ),
    );
    for (final op in ops) {
      await _db.enqueueNotebookOp(op);
    }
    await flushPendingOps(
      notebookId: notebook.id,
      createSnapshot: createSnapshot,
    );
  }

  /// Flush incremental delta operations via LAN Fast-Path (Mac FastAPI) or Supabase Cloud fallback.
  Future<int> flushPendingOps({
    String? notebookId,
    bool createSnapshot = false,
  }) async {
    List<PendingNotebookOp> pending;
    try {
      pending = await _db.loadPendingNotebookOps(notebookId);
    } catch (_) {
      return 0;
    }
    if (pending.isEmpty) return 0;

    final transport = await detectTransport();
    if (transport == StudioTransport.offline) return 0;
    final cfg = _readConfig();

    final byNotebook = <String, List<PendingNotebookOp>>{};
    for (final item in pending) {
      byNotebook.putIfAbsent(item.notebookId, () => []).add(item);
    }

    var flushed = 0;
    for (final entry in byNotebook.entries) {
      final nbId = entry.key;
      final items = entry.value;
      final domainOps = [
        for (final i in items)
          NotebookOp(
            clientOpId: i.clientOpId,
            notebookId: nbId,
            pageId: i.pageId,
            opType: i.opType,
            payload: (jsonDecode(i.payloadJson) as Map<String, dynamic>),
            createdAt: i.createdAt.toUtc().toIso8601String(),
          ),
      ];
      final compacted = compactPendingNotebookOps(domainOps);
      if (compacted.isEmpty) {
        await _db.clearPendingNotebookOps(items.map((e) => e.id).toList());
        flushed += items.length;
        continue;
      }
      final opsPayload = compacted
          .map(
            (op) => {
              'client_op_id': op.clientOpId,
              if (op.pageId != null) 'page_id': op.pageId,
              'op_type': op.opType,
              'payload': op.payload,
              if (op.createdAt != null) 'created_at': op.createdAt,
            },
          )
          .toList();

      if (transport == StudioTransport.localMacLan) {
        try {
          var resp = await _client
              .post(
                Uri.parse('${_localBaseUrl(cfg)}/notebooks/$nbId/ops'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'ops': opsPayload,
                  'auto_materialize': true,
                  'create_snapshot': createSnapshot,
                }),
              )
              .timeout(const Duration(seconds: 12));
          // If notebook was created offline on iPad and does not exist on Mac yet,
          // register its UUID & initial pages first and retry flushing delta ops.
          if (resp.statusCode == 404) {
            final localDoc = await _db.loadLocalNotebookDocument(nbId);
            if (localDoc != null &&
                await _ensureNotebookExistsOnMac(cfg, localDoc)) {
              resp = await _client
                  .post(
                    Uri.parse('${_localBaseUrl(cfg)}/notebooks/$nbId/ops'),
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode({
                      'ops': opsPayload,
                      'auto_materialize': true,
                      'create_snapshot': createSnapshot,
                    }),
                  )
                  .timeout(const Duration(seconds: 12));
            }
          }
          if (resp.statusCode >= 200 && resp.statusCode < 300) {
            await _db.clearPendingNotebookOps(items.map((e) => e.id).toList());
            flushed += items.length;
          }
        } catch (_) {}
      } else if (transport == StudioTransport.supabaseCloud) {
        try {
          final localDoc = await _db.loadLocalNotebookDocument(nbId);
          if (localDoc != null) {
            await _ensureNotebookExistsInSupabase(cfg, localDoc);
          }
          final rows = compacted
              .map(
                (op) => {
                  'client_op_id': op.clientOpId,
                  'notebook_id': nbId,
                  if (op.pageId != null) 'page_id': op.pageId,
                  'op_type': op.opType,
                  'payload': op.payload,
                },
              )
              .toList();
          final resp = await _client
              .post(
                Uri.parse(
                  '${_supabaseBaseUrl(cfg)}/rest/v1/notebook_ops?on_conflict=user_id,client_op_id',
                ),
                headers: {
                  ..._supabaseHeaders(cfg),
                  'Prefer': 'resolution=ignore-duplicates,return=minimal',
                },
                body: jsonEncode(rows),
              )
              .timeout(const Duration(seconds: 12));
          if (resp.statusCode >= 200 && resp.statusCode < 300) {
            await _db.clearPendingNotebookOps(items.map((e) => e.id).toList());
            flushed += items.length;
          }
        } catch (_) {}
      }
    }
    return flushed;
  }

  Future<int> pendingOpsCount() => _db.countPendingNotebookOps();

  Future<Uint8List?> fetchPdfPageBackground(
    String notebookId,
    int pageIndex,
  ) async {
    final cacheKey = 'pdfbg_${notebookId}_idx_$pageIndex';
    final cached = await _cacheStore.read(cacheKey);
    if (cached != null && cached.isNotEmpty) return cached;

    final transport = await detectTransport();
    if (transport != StudioTransport.localMacLan) return null;
    final cfg = _readConfig();
    try {
      final resp = await _client
          .get(
            Uri.parse(
              '${_localBaseUrl(cfg)}/notebooks/$notebookId/pdf-page/$pageIndex?dpi=180',
            ),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        await _cacheStore.write(cacheKey, resp.bodyBytes);
        return resp.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  /// Page-ID-safe PDF background fetcher backed by persistent offline [GraphicCacheStore].
  /// Survives page insertions, reordering, duplications, and full offline app restarts.
  Future<Uint8List?> fetchPdfPageBackgroundForPage(NotebookPage page) async {
    final cacheKey = pdfBackgroundCacheKey(
      page.notebookId,
      pageId: page.id,
      pdfAssetPath: page.pdfAssetPath,
      pdfPageIndex: page.pdfPageIndex,
    );
    final cached = await _cacheStore.read(cacheKey);
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    // Check if the raw PDF bytes were imported locally on-device -> rasterize via native PDFKit!
    final pdfRel = page.pdfAssetPath;
    if (pdfRel != null && pdfRel.startsWith('local_pdf://')) {
      final rawPdfKey = pdfRel.substring('local_pdf://'.length);
      final rawPdfBytes = await _cacheStore.read(rawPdfKey);
      if (rawPdfBytes != null && rawPdfBytes.isNotEmpty) {
        final rendered = await renderPdfPageLocally(
          pdfBytes: rawPdfBytes,
          pageIndex: page.pdfPageIndex ?? page.pageIndex,
          width: page.width * 1.5,
          height: page.height * 1.5,
        );
        if (rendered != null && rendered.isNotEmpty) {
          await _cacheStore.write(cacheKey, rendered);
          return rendered;
        }
      }
    }

    final transport = await detectTransport();
    if (transport != StudioTransport.localMacLan) return null;
    final cfg = _readConfig();
    final base = _localBaseUrl(cfg);
    try {
      var resp = await _client
          .get(
            Uri.parse(
              '$base/notebooks/${page.notebookId}/pages/${page.id}/pdf-background?dpi=180',
            ),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 404) {
        resp = await _client
            .get(
              Uri.parse(
                '$base/notebooks/${page.notebookId}/pdf-page/${page.pageIndex}?dpi=180',
              ),
            )
            .timeout(const Duration(seconds: 10));
      }
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        await _cacheStore.write(cacheKey, resp.bodyBytes);
        return resp.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  Future<StudioNotebook> importCnote({
    required Uint8List bytes,
    required String filename,
    String? title,
    String? subjectArea,
    String? folderId,
    String folderName = '',
  }) async {
    final transport = await detectTransport();
    final cfg = _readConfig();

    // Fast-path to Mac LAN server ONLY when actually reachable (never throws Connection refused on iPad!)
    if (transport == StudioTransport.localMacLan &&
        !filename.toLowerCase().endsWith('.json')) {
      try {
        final resp = await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/notebooks/import-cnote'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'cnote_base64': base64Encode(bytes),
                'filename': filename,
                if (title != null && title.isNotEmpty) 'title': title,
                'subject_area': ?subjectArea,
              }),
            )
            .timeout(const Duration(seconds: 45));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          var doc = StudioNotebook.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
          if (folderId != null && folderId.isNotEmpty) {
            doc = doc.copyWith(folderId: folderId, folderName: folderName);
          }
          await _db.upsertLocalNotebook(doc);
          return doc;
        }
      } catch (_) {
        // Fall through cleanly to 100% on-device pure-Dart parser!
      }
    }

    // 100% On-device pure-Dart `.cnote` / `.knote.json` parser (works offline on iPad, Mac & Web)
    final embeddedPdfKey = 'rawpdf_cnote_${generateStudioUuid()}';
    final parsedResult = LocalCnoteParser.parseCnoteWithAssets(
      bytes: bytes,
      filename: filename,
      titleOverride: title,
      subjectAreaOverride: subjectArea,
      folderId: folderId,
      folderName: folderName,
      embeddedPdfAssetRef: 'local_pdf://$embeddedPdfKey',
    );
    if (parsedResult.embeddedPdfBytes != null &&
        parsedResult.embeddedPdfBytes!.isNotEmpty) {
      await _cacheStore.write(embeddedPdfKey, parsedResult.embeddedPdfBytes!);
    }
    final parsed = parsedResult.notebook;
    await _db.upsertLocalNotebook(parsed);
    if (transport == StudioTransport.supabaseCloud) {
      await _ensureNotebookExistsInSupabase(cfg, parsed);
    }
    return parsed;
  }

  Future<StudioNotebook> importPdf({
    required Uint8List bytes,
    required String filename,
    String? title,
    String subjectArea = 'mathematics',
    String? folderId,
    String folderName = '',
    String? targetNotebookId,
    int? insertAfterPageIndex,
  }) async {
    final transport = await detectTransport();
    final cfg = _readConfig();

    if (transport == StudioTransport.localMacLan) {
      try {
        final resp = await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/notebooks/import-pdf'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'pdf_base64': base64Encode(bytes),
                'filename': filename,
                if (title != null && title.isNotEmpty) 'title': title,
                'subject_area': subjectArea,
                'target_notebook_id': ?targetNotebookId,
                'insert_after_page_index': ?insertAfterPageIndex,
              }),
            )
            .timeout(const Duration(seconds: 45));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          var doc = StudioNotebook.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
          if (folderId != null && folderId.isNotEmpty) {
            doc = doc.copyWith(folderId: folderId, folderName: folderName);
          }
          await _db.upsertLocalNotebook(doc);
          return doc;
        }
      } catch (_) {
        // Fall through cleanly to local on-device PDF importer!
      }
    }

    // 100% On-device PDF importer (works offline on iPad, Mac & Web)
    final pageCount = LocalCnoteParser.estimatePdfPageCount(bytes).clamp(1, 300);
    final rawPdfKey = 'rawpdf_${generateStudioUuid()}';
    await _cacheStore.write(rawPdfKey, bytes);
    final pdfAssetRef = 'local_pdf://$rawPdfKey';
    final nowIso = DateTime.now().toUtc().toIso8601String();

    if (targetNotebookId != null && targetNotebookId.isNotEmpty) {
      final existing = await _db.loadLocalNotebookDocument(targetNotebookId);
      if (existing != null) {
        final insertAt = ((insertAfterPageIndex ?? existing.pages.length - 1) + 1)
            .clamp(0, existing.pages.length);
        final nextPages = List<NotebookPage>.from(existing.pages);
        for (var i = 0; i < pageCount; i++) {
          nextPages.insert(
            insertAt + i,
            NotebookPage(
              id: generateStudioUuid(),
              notebookId: existing.id,
              pageIndex: insertAt + i,
              template: PaperTemplate.blank,
              pdfAssetPath: pdfAssetRef,
              pdfPageIndex: i,
              updatedAt: nowIso,
            ),
          );
        }
        final reindexed = [
          for (var i = 0; i < nextPages.length; i++)
            nextPages[i].copyWith(pageIndex: i),
        ];
        final updated = existing.copyWith(
          pages: reindexed,
          pageCount: reindexed.length,
          updatedAt: nowIso,
        );
        await _db.upsertLocalNotebook(updated);
        return updated;
      }
    }

    final nbId = generateStudioUuid();
    final cleanTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : filename
            .split('/')
            .last
            .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
            .replaceAll('_', ' ')
            .trim();
    final pages = [
      for (var i = 0; i < pageCount; i++)
        NotebookPage(
          id: generateStudioUuid(),
          notebookId: nbId,
          pageIndex: i,
          template: PaperTemplate.blank,
          pdfAssetPath: pdfAssetRef,
          pdfPageIndex: i,
          updatedAt: nowIso,
        ),
    ];
    final localDoc = StudioNotebook(
      id: nbId,
      title: cleanTitle.isEmpty ? 'Documento PDF' : cleanTitle,
      subjectArea: subjectArea,
      sourceType: 'pdf_reading',
      folderId: folderId,
      folderName: folderName,
      coverColor: '#1B365D',
      defaultTemplate: PaperTemplate.blank,
      pageCount: pages.length,
      updatedAt: nowIso,
      pages: pages,
    );
    await _db.upsertLocalNotebook(localDoc);
    return localDoc;
  }

  Future<void> uploadPageAudio({
    required String notebookId,
    required String pageId,
    required Uint8List bytes,
    required String mimeType,
    required int durationMs,
  }) async {
    // Cache audio bytes locally immediately so offline reopen/playback always works
    await _cacheStore.write(pageAudioCacheKey(notebookId, pageId), bytes);

    final localDoc = await _db.loadLocalNotebookDocument(notebookId);
    final localPage = localDoc?.pages.where((p) => p.id == pageId).firstOrNull;
    if (localPage != null) {
      await _db.upsertLocalNotebookPage(
        localPage.copyWith(
          audioDurationMs: durationMs,
          audioAssetPath:
              localPage.audioAssetPath ?? 'local_cache://$notebookId/$pageId',
        ),
      );
    }

    final transport = await detectTransport();
    if (transport != StudioTransport.localMacLan) return;
    final cfg = _readConfig();
    try {
      final resp = await _client
          .post(
            Uri.parse(
              '${_localBaseUrl(cfg)}/notebooks/$notebookId/audio/$pageId?duration_ms=$durationMs',
            ),
            headers: {'Content-Type': mimeType},
            body: bytes,
          )
          .timeout(const Duration(seconds: 30));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final decoded =
            jsonDecode(utf8.decode(resp.bodyBytes, allowMalformed: true))
                as Map<String, dynamic>;
        final assetPath = decoded['audio_asset_path']?.toString();
        if (assetPath != null && assetPath.isNotEmpty) {
          // Re-read fresh page from Drift so strokes drawn during upload are never lost
          final freshDoc = await _db.loadLocalNotebookDocument(notebookId);
          final freshPage =
              freshDoc?.pages.where((p) => p.id == pageId).firstOrNull;
          if (freshPage != null) {
            await _db.upsertLocalNotebookPage(
              freshPage.copyWith(
                audioDurationMs: durationMs,
                audioAssetPath: assetPath,
              ),
            );
          }
        }
      }
    } catch (_) {}
  }

  /// Fetches saved lecture audio for a page from offline local cache first,
  /// then from Mac FastAPI `GET /notebooks/{id}/audio/{pageId}` (and caches it locally).
  Future<({Uint8List bytes, String mimeType})?> fetchPageAudio(
    String notebookId,
    String pageId,
  ) async {
    final cacheKey = pageAudioCacheKey(notebookId, pageId);
    final cached = await _cacheStore.read(cacheKey);
    if (cached != null && cached.isNotEmpty) {
      return (bytes: cached, mimeType: detectAudioMimeType(cached));
    }

    final transport = await detectTransport();
    if (transport != StudioTransport.localMacLan) return null;
    final cfg = _readConfig();
    try {
      final resp = await _client
          .get(
            Uri.parse('${_localBaseUrl(cfg)}/notebooks/$notebookId/audio/$pageId'),
          )
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        await _cacheStore.write(cacheKey, resp.bodyBytes);
        final headerMime = resp.headers['content-type']?.split(';').first.trim();
        final mime = (headerMime != null && headerMime.startsWith('audio/'))
            ? headerMime
            : detectAudioMimeType(resp.bodyBytes);
        return (bytes: resp.bodyBytes, mimeType: mime);
      }
    } catch (_) {}
    return null;
  }

  // ---------------- Cognitive Lasso & Bidirectional FSRS ----------------

  Future<List<PageAnchorMarker>> fetchNotebookAnchors(String notebookId) async {
    final transport = await detectTransport();
    if (transport == StudioTransport.localMacLan) {
      final cfg = _readConfig();
      try {
        final resp = await _client
            .get(Uri.parse('${_localBaseUrl(cfg)}/notebooks/$notebookId/anchors'))
            .timeout(const Duration(seconds: 6));
        if (resp.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
          return (data['anchors'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(PageAnchorMarker.fromJson)
              .toList();
        }
      } catch (_) {}
    }

    // Offline fallback from cached FSRS cards anchored to this notebook
    final allCards = await _db.loadAllCards();
    return allCards
        .where((c) => c.notebookId == notebookId && c.pageId != null)
        .map(
          (c) => PageAnchorMarker(
            cardId: c.id,
            conceptId: c.id,
            notebookId: notebookId,
            pageId: c.pageId!,
            pageIndex: c.pageIndex ?? 0,
            title: c.title,
            archetype: c.archetype,
            anchorBbox: c.anchorBbox != null
                ? AnchorBBox.fromJson(c.anchorBbox!)
                : null,
            stability: c.stability,
            difficulty: c.difficulty,
            retrievability: c.stability != null && c.stability! > 0 ? 0.85 : 0.4,
            reps: c.reps,
            due: c.due ?? '',
          ),
        )
        .toList();
  }

  Future<LassoAuditResult> auditProofSelection({
    required String notebookId,
    required String pageId,
    required AnchorBBox bbox,
    required Uint8List pngBytes,
    String latexHint = '',
    String language = 'es',
  }) async {
    final noAi = await readLocalOnlyNoAiPref();
    if (noAi) {
      return LassoAuditResult(
        verdict: 'sound',
        marginalNote:
            'Revisión local (modo sin IA activo). Tus apuntes se evaluaron 100% en el dispositivo.',
        socraticQuestion: latexHint.isNotEmpty
            ? 'Verifica los signos y condiciones de borde en: $latexHint'
            : '¿Están explícitas todas las hipótesis antes de pasar al siguiente paso?',
        missingHypotheses: const [],
      );
    }
    final transport = await detectTransport();
    final cfg = _readConfig();
    final payload = {
      'action': 'audit_proof',
      'notebook_id': notebookId,
      'page_id': pageId,
      'anchor_bbox': bbox.toJson(),
      'image_base64': base64Encode(pngBytes),
      'mime_type': 'image/png',
      'latex_hint': latexHint,
      'language': language,
    };

    if (transport == StudioTransport.localMacLan) {
      try {
        final resp = await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/lasso/audit-proof'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 35));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          return LassoAuditResult.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
        }
        if (!cfg.hasGeminiByok) {
          throw StateError('Error auditando demostración (${resp.statusCode})');
        }
      } catch (_) {
        if (!cfg.hasGeminiByok) rethrow;
      }
    }

    if (transport == StudioTransport.supabaseCloud) {
      try {
        final resp = await _client
            .post(
              Uri.parse('${_supabaseBaseUrl(cfg)}/functions/v1/lasso-action'),
              headers: _supabaseHeaders(cfg),
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 35));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          return LassoAuditResult.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {
        if (!cfg.hasGeminiByok) rethrow;
      }
    }

    final aiBundle = await _resolveAiBundle();
    if (aiBundle.hasAnyConfiguredKey) {
      return _multiAi.auditProof(
        bundle: aiBundle,
        pngBytes: pngBytes,
        latexHint: latexHint,
        language: language,
      );
    }
    throw StateError(
      'Conecta tu Mac en Ajustes para auditar demostraciones.',
    );
  }

  Future<LassoGraphicResult> compileGraphicForLasso({
    required String notebookId,
    required String pageId,
    required String promptOrLatex,
    String engine = 'tikz',
    String themeMode = 'paper',
    String language = 'es',
  }) async {
    final noAi = await readLocalOnlyNoAiPref();
    if (noAi) {
      throw StateError(
        'Modo 100% local (sin IA) activo. Dibuja tus ejes o figuras directo con Apple Pencil o desactiva el modo sin IA en Ajustes.',
      );
    }
    final transport = await detectTransport();
    final cfg = _readConfig();
    if (transport == StudioTransport.localMacLan) {
      try {
        final resp = await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/lasso/embed-graphic'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'notebook_id': notebookId,
                'page_id': pageId,
                'prompt_or_latex': promptOrLatex,
                'engine': engine,
                'theme_mode': themeMode,
                'language': language,
              }),
            )
            .timeout(const Duration(seconds: 60));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          return LassoGraphicResult.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {
        if (!cfg.hasGeminiByok) rethrow;
      }
    }
    final aiBundle = await _resolveAiBundle();
    if (aiBundle.hasAnyConfiguredKey) {
      final res = await _multiAi.generateSvgDiagram(
        bundle: aiBundle,
        promptOrLatex: promptOrLatex,
        themeMode: themeMode,
        language: language,
      );
      if (res.svgContent.contains('<svg')) {
        return LassoGraphicResult(
          ok: res.ok,
          engine: res.engine,
          svgContent: LocalManuscriptEngine.fixSvgLabelCollisions(res.svgContent),
          assetUrl: res.assetUrl,
          sourceCode: res.sourceCode,
          auditApproved: res.auditApproved,
          error: res.error,
        );
      }
      return res;
    }
    throw StateError(
      'Compilar gráficos requiere conexión con tu Mac en red local.',
    );
  }

  Future<LassoDistillResult> distillCardsFromLasso({
    required String notebookId,
    required String pageId,
    required int pageIndex,
    required AnchorBBox bbox,
    required Uint8List pngBytes,
    required String subjectArea,
    String latexHint = '',
    String language = 'es',
  }) async {
    final noAi = await readLocalOnlyNoAiPref();
    if (noAi) {
      return _distillLassoLocally(
        notebookId: notebookId,
        pageId: pageId,
        pageIndex: pageIndex,
        bbox: bbox,
        pngBytes: pngBytes,
        subjectArea: subjectArea,
        latexHint: latexHint,
        language: language,
      );
    }
    final transport = await detectTransport();
    final cfg = _readConfig();
    final payload = {
      'action': 'distill_cards',
      'notebook_id': notebookId,
      'page_id': pageId,
      'page_index': pageIndex,
      'anchor_bbox': bbox.toJson(),
      'image_base64': base64Encode(pngBytes),
      'mime_type': 'image/png',
      'latex_hint': latexHint,
      'subject_area': subjectArea,
      'language': language,
    };

    if (transport == StudioTransport.localMacLan) {
      try {
        final resp = await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/lasso/distill-cards'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 45));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          return LassoDistillResult.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {
        if (!cfg.hasGeminiByok) rethrow;
      }
    } else if (transport == StudioTransport.supabaseCloud) {
      try {
        final resp = await _client
            .post(
              Uri.parse('${_supabaseBaseUrl(cfg)}/functions/v1/lasso-action'),
              headers: _supabaseHeaders(cfg),
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 45));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          return LassoDistillResult.fromJson(
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {
        if (!cfg.hasGeminiByok) rethrow;
      }
    }

    final aiBundle = await _resolveAiBundle();
    if (aiBundle.hasAnyConfiguredKey) {
      final localNb = await _db.loadLocalNotebookDocument(notebookId);
      final nb = localNb ??
          StudioNotebook(
            id: notebookId,
            title: 'Cuaderno',
            subjectArea: subjectArea,
            language: language,
          );
      final cards = await _multiAi.generateFlashcardsFromContent(
        bundle: aiBundle,
        notebook: nb,
        corpus: latexHint.isNotEmpty ? latexHint : nb.title,
        pagePngs: [pngBytes],
        anchorPageId: pageId,
        anchorPageIndex: pageIndex,
        anchorBbox: bbox.toJson().map((k, v) => MapEntry(k, (v as num).toDouble())),
        maxCards: 2,
        language: language,
      );
      for (final c in cards) {
        await _db.upsertSingleCard(c);
      }
      return LassoDistillResult(
        conceptId: cards.firstOrNull?.id ?? generateStudioUuid(),
        conceptTitle: cards.firstOrNull?.title ?? nb.title,
        cardIds: cards.map((c) => c.id).toList(),
      );
    }

    return _distillLassoLocally(
      notebookId: notebookId,
      pageId: pageId,
      pageIndex: pageIndex,
      bbox: bbox,
      pngBytes: pngBytes,
      subjectArea: subjectArea,
      latexHint: latexHint,
      language: language,
    );
  }

  Future<LassoDistillResult> _distillLassoLocally({
    required String notebookId,
    required String pageId,
    required int pageIndex,
    required AnchorBBox bbox,
    required Uint8List pngBytes,
    required String subjectArea,
    required String latexHint,
    required String language,
  }) async {
    final localNb = await _db.loadLocalNotebookDocument(notebookId);
    final nb =
        localNb ??
        StudioNotebook(
          id: notebookId,
          title: 'Apunte',
          subjectArea: subjectArea,
          language: language,
        );
    var snippet = latexHint.trim();
    if (snippet.isEmpty && pngBytes.isNotEmpty) {
      final ocr = await _visionOcr.recognizePngBytes(
        pngBytes,
        languages: language == 'en'
            ? const ['en-US', 'es-ES']
            : const ['es-ES', 'en-US'],
      );
      if (ocr != null && ocr.isNotEmpty) {
        snippet = LocalManuscriptEngine.normalizeOcrText(
          ocr.text,
          forLatexBlock: false,
        );
      }
    }
    final cards = LocalFlashcardEngine.generateFromLasso(
      notebook: nb,
      pageId: pageId,
      pageIndex: pageIndex,
      anchorBbox: bbox.toJson().map((k, v) => MapEntry(k, (v as num).toDouble())),
      snippet: snippet,
      maxCards: 2,
      idGenerator: generateStudioUuid,
    );
    for (final card in cards) {
      await _db.upsertSingleCard(card);
    }
    await pushLocalCardsToMac(cards);
    return LassoDistillResult(
      conceptId: cards.firstOrNull?.id ?? generateStudioUuid(),
      conceptTitle: cards.firstOrNull?.title ?? nb.title,
      cardIds: cards.map((c) => c.id).toList(),
    );
  }

  // ---------------- On-Device Apple Vision OCR Indexing ----------------

  /// Runs Apple Vision handwriting recognition on-device and updates local `ocrMarkdown`
  /// so handwritten notes become searchable offline with zero API calls.
  Future<String?> indexPageLocallyWithVision({
    required StudioNotebook notebook,
    required NotebookPage page,
    required Uint8List pagePngBytes,
  }) async {
    final res = await _visionOcr.recognizePngBytes(
      pagePngBytes,
      languages: notebook.language == 'en'
          ? const ['en-US', 'es-ES']
          : const ['es-ES', 'en-US'],
    );
    if (res == null || !res.isNotEmpty) return null;
    if (res.text == page.ocrMarkdown.trim()) return res.text;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await _db.upsertLocalNotebookPage(
      page.copyWith(ocrMarkdown: res.text, updatedAt: nowIso),
    );
    return res.text;
  }

  // ---------------- Structured Editorial Document & On-Demand Flashcards ----------------

  Future<GenerateStructuredDocResult> generateStructuredDocument({
    required StudioNotebook notebook,
    String? pageId,
    List<Uint8List> pagePngs = const [],
    EditorialDocumentMode mode = EditorialDocumentMode.faithfulClean,
    String themeMode = 'paper',
  }) async {
    final forceLocalNoAi =
        mode == EditorialDocumentMode.localOnly || await readLocalOnlyNoAiPref();
    final transport = forceLocalNoAi ? null : await detectTransport();
    final cfg = _readConfig();

    // 1. Mac LAN fast-path (skipped when testing Local sin IA)
    if (!forceLocalNoAi && transport == StudioTransport.localMacLan) {
      try {
        final endpoint = Uri.parse(
          '${_localBaseUrl(cfg)}/notebooks/${notebook.id}/structured-doc',
        );
        final bodyJson = jsonEncode({
          'page_id': ?pageId,
          'page_images_base64': pagePngs.map(base64Encode).toList(),
          'theme_mode': themeMode,
          'language': notebook.language,
          'mode': mode.wire,
        });
        var resp = await _client
            .post(
              endpoint,
              headers: {'Content-Type': 'application/json'},
              body: bodyJson,
            )
            .timeout(const Duration(seconds: 60));
        if (resp.statusCode == 404) {
          final created = await _ensureNotebookExistsOnMac(cfg, notebook);
          if (created) {
            await flushPendingOps(notebookId: notebook.id);
            resp = await _client
                .post(
                  endpoint,
                  headers: {'Content-Type': 'application/json'},
                  body: bodyJson,
                )
                .timeout(const Duration(seconds: 60));
          }
        }
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final decoded =
              jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
          final md = LocalManuscriptEngine.fixSvgCollisionsInMarkdown(
            decoded['markdown']?.toString() ?? '',
          );
          final tex = decoded['latex_document']?.toString() ??
              NotebookExporter.toLatex(notebook, overrideMarkdown: md);
          final updatedAt = decoded['updated_at']?.toString() ??
              DateTime.now().toUtc().toIso8601String();
          await _persistStructuredDocLocally(notebook, pageId: pageId, markdown: md);
          return GenerateStructuredDocResult(
            markdown: md,
            latexDocument: tex,
            updatedAt: updatedAt,
            source: 'mac_lan',
          );
        }
      } catch (_) {}
    }

    // Build local geometric + Vision OCR analysis for hybrid hints & strong offline mode
    final targetPages = pageId == null
        ? notebook.pages
        : notebook.pages.where((p) => p.id == pageId).toList();
    final langs = notebook.language == 'en'
        ? const ['en-US']
        : const ['es-ES', 'es-MX'];

    final pageOcrResults = <VisionOcrResult?>[];
    for (var i = 0; i < targetPages.length; i++) {
      final png = i < pagePngs.length ? pagePngs[i] : null;
      if (png != null && png.isNotEmpty) {
        pageOcrResults.add(await _visionOcr.recognizePngBytes(png, languages: langs));
      } else {
        pageOcrResults.add(null);
      }
    }

    final localAnalyses = <LocalPageAnalysis>[];
    for (var i = 0; i < targetPages.length; i++) {
      localAnalyses.add(
        LocalManuscriptEngine.analyzePageLocally(
          notebook: notebook,
          page: targetPages[i],
          ocrResult: i < pageOcrResults.length ? pageOcrResults[i] : null,
        ),
      );
    }
    final localHybridHints = localAnalyses
        .map((a) => a.structuralHints)
        .where((h) => h.isNotEmpty)
        .join('\n\n');

    // 2. Direct Gemini BYOK mode (skipped when Local sin IA is active)
    final aiBundle = await _resolveAiBundle();
    if (!forceLocalNoAi && aiBundle.hasAnyConfiguredKey) {
      final res = await _multiAi.generateStructuredDocument(
        bundle: aiBundle,
        notebook: notebook,
        pageId: pageId,
        pagePngs: pagePngs,
        mode: mode,
        language: notebook.language,
        localHybridHints: localHybridHints,
      );
      final cleanedMd = LocalManuscriptEngine.fixSvgCollisionsInMarkdown(
        res.markdown,
      );
      final cleanedRes = GenerateStructuredDocResult(
        markdown: cleanedMd,
        latexDocument: NotebookExporter.toLatex(
          notebook,
          overrideMarkdown: cleanedMd,
        ),
        updatedAt: res.updatedAt,
        source: res.source,
      );
      await _persistStructuredDocLocally(
        notebook,
        pageId: pageId,
        markdown: cleanedMd,
      );
      return cleanedRes;
    }

    // 3. On-device Local Hybrid Engine + Apple Vision OCR (zero API calls, 100% offline!)
    final hasAnyLocalContent =
        localAnalyses.any(
          (a) => a.diagramClusters.isNotEmpty || a.structuralHints.isNotEmpty,
        ) ||
        pageOcrResults.any((r) => r != null && r.isNotEmpty);
    if (hasAnyLocalContent) {
      final chunks = <String>[];
      for (var i = 0; i < localAnalyses.length; i++) {
        final body = localAnalyses[i].markdown.replaceFirst(
          '# ${notebook.title}\n\n',
          '',
        );
        if (body.trim().isEmpty) continue;
        if (localAnalyses.length > 1) {
          chunks.add('## Página ${i + 1}\n\n$body');
        } else {
          chunks.add(body);
        }
      }
      if (chunks.isNotEmpty) {
        final md = LocalManuscriptEngine.fixSvgCollisionsInMarkdown(
          '# ${notebook.title}\n\n${chunks.join('\n\n---\n\n')}',
        );
        await _persistStructuredDocLocally(notebook, pageId: pageId, markdown: md);
        return GenerateStructuredDocResult(
          markdown: md,
          latexDocument: NotebookExporter.toLatex(notebook, overrideMarkdown: md),
          updatedAt: DateTime.now().toUtc().toIso8601String(),
          source: forceLocalNoAi ? 'local_no_ai' : 'apple_vision_local',
        );
      }
    }

    // 4. Deterministic offline fallback
    final targetNb = pageId == null
        ? notebook
        : notebook.copyWith(
            structuredDocMarkdown: '',
            pages: notebook.pages.where((p) => p.id == pageId).toList(),
          );
    var md = NotebookExporter.toMarkdown(targetNb);
    if (md.trim().isEmpty || !md.contains('\n\n')) {
      final strokesCount = targetNb.pages.fold<int>(
        0,
        (acc, p) => acc + p.strokes.length,
      );
      md = '# ${notebook.title}\n\n'
          '> **Nota editorial:** Se detectaron $strokesCount trazos manuscritos. '
          'En iPad/Mac con Apple Vision el reconocimiento de texto funciona 100% local, '
          'o conecta tu Mac en **Ajustes** para ecuaciones LaTeX y diagramas SVG.\n\n$md';
    }
    await _persistStructuredDocLocally(notebook, pageId: pageId, markdown: md);
    return GenerateStructuredDocResult(
      markdown: md,
      latexDocument: NotebookExporter.toLatex(notebook, overrideMarkdown: md),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      source: 'offline_local',
    );
  }

  Future<void> _persistStructuredDocLocally(
    StudioNotebook notebook, {
    String? pageId,
    required String markdown,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    if (pageId != null) {
      final updatedPages = [
        for (final p in notebook.pages)
          p.id == pageId
              ? p.copyWith(structuredDocMarkdown: markdown, updatedAt: nowIso)
              : p,
      ];
      await _db.upsertLocalNotebook(
        notebook.copyWith(
          pages: updatedPages,
          structuredDocMarkdown: notebook.structuredDocMarkdown.isEmpty
              ? markdown
              : notebook.structuredDocMarkdown,
          updatedAt: nowIso,
        ),
      );
    } else {
      await _db.upsertLocalNotebook(
        notebook.copyWith(structuredDocMarkdown: markdown, updatedAt: nowIso),
      );
    }
  }

  Future<int> pushLocalCardsToMac(List<StudyCard> cards) async {
    if (cards.isEmpty) return 0;
    final transport = await detectTransport();
    if (transport != StudioTransport.localMacLan) return 0;
    final cfg = _readConfig();
    try {
      final resp = await _client
          .post(
            Uri.parse('${_localBaseUrl(cfg)}/cards/sync-batch'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'cards': [
                for (final c in cards)
                  {
                    'id': c.id,
                    'title': c.title,
                    'archetype': c.archetype,
                    'language': c.language,
                    'subject_area': c.subjectArea,
                    'notebook_id': c.notebookId,
                    'notebook_title': c.notebookTitle,
                    'page_id': c.pageId,
                    'prompt_latex': c.promptLatex,
                    'formal_synthesis_latex': c.formalSynthesisLatex,
                    'atomic_rubric': c.atomicRubric.toJson(),
                    'glossary_terms': c.glossaryTerms,
                    'status': c.status,
                    if (c.due != null) 'due': c.due,
                    'reps': c.reps,
                    'lapses': c.lapses,
                    if (c.stability != null) 'stability': c.stability,
                    if (c.difficulty != null) 'difficulty': c.difficulty,
                  },
              ],
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final decoded =
            jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
        return (decoded['synced_count'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  Future<GenerateFlashcardsResult> generateFlashcardsNow({
    List<String> folderIds = const [],
    List<String> notebookIds = const [],
    String? pageId,
    int maxCardsPerNotebook = 4,
    String themeMode = 'paper',
  }) async {
    final noAi = await readLocalOnlyNoAiPref();
    final transport = noAi ? null : await detectTransport();
    final cfg = _readConfig();

    // 1. Mac LAN fast-path
    if (!noAi && transport == StudioTransport.localMacLan) {
      try {
        await flushPendingOps();
      } catch (_) {}
      try {
        for (final nbId in notebookIds) {
          final localDoc = await _db.loadLocalNotebookDocument(nbId);
          if (localDoc != null) {
            await _ensureNotebookExistsOnMac(cfg, localDoc);
          }
        }
      } catch (_) {}
      try {
        final resp = await _client
            .post(
              Uri.parse('${_localBaseUrl(cfg)}/flashcards/generate-now'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'folder_ids': folderIds,
                'notebook_ids': notebookIds,
                if (pageId != null && pageId.isNotEmpty) 'page_id': pageId,
                'max_cards_per_notebook': maxCardsPerNotebook,
                'theme_mode': themeMode,
              }),
            )
            .timeout(const Duration(seconds: 60));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final decoded =
              jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
          return GenerateFlashcardsResult(
            processedNotebooks:
                (decoded['processed_notebooks'] as num?)?.toInt() ?? 0,
            createdCards: (decoded['created_cards'] as num?)?.toInt() ?? 0,
            cardIds: (decoded['card_ids'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toList(),
            message: decoded['message']?.toString() ?? 'Flashcards generadas.',
          );
        }
      } catch (_) {}
    }

    // 2. Local + Direct Gemini BYOK instant generation
    final allNbs = await _db.loadLocalNotebooks();
    final folders = await _db.loadLocalFolders();
    final folderMap = {for (final f in folders) f.id: f};
    final nbSet = notebookIds.toSet();
    final folderSet = folderIds.toSet();

    final targets = <StudioNotebook>[];
    for (final nb in allNbs) {
      if (nbSet.isNotEmpty) {
        if (nbSet.contains(nb.id)) targets.add(nb);
      } else if (folderSet.isNotEmpty) {
        if (nb.folderId != null && folderSet.contains(nb.folderId)) {
          targets.add(nb);
        }
      } else {
        final f = nb.folderId != null ? folderMap[nb.folderId] : null;
        final folderAllows = f?.includeInFlashcards ?? true;
        if (folderAllows && nb.includeInFlashcards) {
          targets.add(nb);
        }
      }
    }

    if (targets.isEmpty) {
      return const GenerateFlashcardsResult(
        processedNotebooks: 0,
        createdCards: 0,
        cardIds: [],
        message: 'No hay carpetas o cuadernos marcados para generar flashcards.',
      );
    }

    final createdIds = <String>[];
    final createdCardsList = <StudyCard>[];
    var skippedDuplicates = 0;
    var skippedEmpty = 0;
    var processedCount = 0;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final allExistingCards = await _db.loadAllCards();

    for (final summary in targets) {
      final loaded = await _db.loadLocalNotebookDocument(summary.id) ?? summary;
      final full = (pageId != null && pageId.isNotEmpty)
          ? loaded.copyWith(
              structuredDocMarkdown: '',
              pages: loaded.pages.where((p) => p.id == pageId).toList(),
            )
          : loaded;
      final existingForNb = allExistingCards
          .where((c) => c.notebookId == full.id)
          .toList();
      final existingTitles = existingForNb
          .map((c) => c.title.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      var effectiveCorpus = NotebookExporter.toMarkdown(full);
      final needsLocalEnrichment =
          full.structuredDocMarkdown.trim().isEmpty &&
          !effectiveCorpus.contains('<svg') &&
          !effectiveCorpus.contains(r'$$') &&
          full.pages.any(
            (p) =>
                p.strokes.isNotEmpty ||
                p.objects.isNotEmpty ||
                p.ocrMarkdown.trim().isNotEmpty,
          );
      if (needsLocalEnrichment) {
        final localChunks = <String>[];
        for (final p in full.pages) {
          if (p.structuredDocMarkdown.trim().isNotEmpty) {
            localChunks.add(p.structuredDocMarkdown.trim());
            continue;
          }
          VisionOcrResult? ocr;
          if (p.ocrMarkdown.trim().isNotEmpty) {
            final lines = p.ocrMarkdown
                .split('\n')
                .map((l) => l.trim())
                .where((l) => l.isNotEmpty)
                .toList();
            ocr = VisionOcrResult(
              text: p.ocrMarkdown,
              lines: lines,
              confidence: 0.9,
            );
          }
          final analysis = LocalManuscriptEngine.analyzePageLocally(
            notebook: full,
            page: p,
            ocrResult: ocr,
          );
          final body = analysis.markdown.replaceFirst('# ${full.title}\n\n', '');
          if (body.trim().isNotEmpty) {
            localChunks.add(body.trim());
          }
        }
        if (localChunks.isNotEmpty) {
          effectiveCorpus = '# ${full.title}\n\n${localChunks.join('\n\n---\n\n')}';
        }
      }

      final hasExplicitVisual = full.pages.any(
        (p) => p.objects.any(
          (o) =>
              o.objectType == CanvasObjectType.image ||
              o.objectType == CanvasObjectType.svgGraphic,
        ),
      );
      final budget = computeEffectiveCardBudget(
        effectiveCorpus,
        maxCardsPerNotebook,
        hasExplicitVisual: hasExplicitVisual,
      );
      if (budget.isEmptySource || budget.effectiveMaxCards == 0) {
        skippedEmpty++;
        continue;
      }
      processedCount++;

      // Find a genuine related card from another notebook for semantic_bridge gating
      StudyCard? bestBridge;
      var bestBridgeSim = 0.0;
      for (final other in allExistingCards) {
        if (other.notebookId == null ||
            other.notebookId!.isEmpty ||
            other.notebookId == full.id) {
          continue;
        }
        final sim = LocalFlashcardEngine.hybridSemanticSimilarity(
          effectiveCorpus,
          '${other.title} ${other.promptLatex} ${other.formalSynthesisLatex}',
        );
        if (sim >= 0.22 && sim <= 0.72 && sim > bestBridgeSim) {
          bestBridgeSim = sim;
          bestBridge = other;
        }
      }
      final bridgeMap = bestBridge == null
          ? null
          : <String, String>{
              'title': bestBridge.title,
              'notebookTitle': bestBridge.notebookTitle,
              'summary': bestBridge.formalSynthesisLatex,
            };
      final allowedArchetypes = <String>[
        'oral_synthesis',
        if (budget.hasConditional) 'hypothesis_breaker',
        if (budget.hasVisual) 'visual_prediction',
        if (bridgeMap != null) 'semantic_bridge',
      ];

      List<StudyCard> cards = const [];
      var llmSucceeded = false;
      final aiBundle = await _resolveAiBundle();
      if (!noAi && aiBundle.hasAnyConfiguredKey) {
        try {
          cards = await _multiAi.generateFlashcardsFromContent(
            bundle: aiBundle,
            notebook: full,
            corpus: effectiveCorpus,
            existingTitles: existingTitles,
            allowedArchetypes: allowedArchetypes,
            bridgeCandidate: bridgeMap,
            maxCards: budget.effectiveMaxCards,
            language: full.language,
          );
          llmSucceeded = true;
        } catch (_) {}
      }
      if (!llmSucceeded) {
        cards = LocalFlashcardEngine.generateFromNotebook(
          notebook: full,
          corpus: effectiveCorpus,
          existingCards: allExistingCards,
          pageId: full.pages.firstOrNull?.id,
          pageIndex: full.pages.firstOrNull?.pageIndex ?? 0,
          maxCards: budget.effectiveMaxCards,
          idGenerator: generateStudioUuid,
          nowIso: nowIso,
        );
      }
      for (final c in cards) {
        if (isDuplicateStudyCard(c, existingForNb)) {
          skippedDuplicates++;
          continue;
        }
        await _db.upsertSingleCard(c);
        existingForNb.add(c);
        allExistingCards.add(c);
        createdIds.add(c.id);
        createdCardsList.add(c);
      }
    }

    if (!noAi &&
        transport == StudioTransport.localMacLan &&
        createdCardsList.isNotEmpty) {
      await pushLocalCardsToMac(createdCardsList);
    }

    final String msg;
    if (createdIds.isEmpty && skippedEmpty > 0 && processedCount == 0) {
      msg =
          'Sin contenido suficiente para generar flashcards ($skippedEmpty cuaderno(s) sin texto o ecuaciones).';
    } else if (createdIds.isEmpty && skippedDuplicates > 0) {
      msg =
          'Todas las flashcards ya estaban creadas ($skippedDuplicates duplicada(s) omitidas).';
    } else {
      final details = <String>[
        if (skippedDuplicates > 0) '$skippedDuplicates duplicada(s) omitidas',
        if (skippedEmpty > 0) '$skippedEmpty sin contenido omitidos',
      ];
      final suffix = details.isEmpty ? '' : ' (${details.join(', ')})';
      msg =
          'Generadas ${createdIds.length} flashcard(s) desde $processedCount cuaderno(s)$suffix.';
    }

    return GenerateFlashcardsResult(
      processedNotebooks: processedCount,
      createdCards: createdIds.length,
      cardIds: createdIds,
      message: msg,
    );
  }

  // ---------------- Semantic Search & Git Time Machine ----------------

  Future<List<NotebookSearchHit>> searchHandwrittenNotes(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final transport = await detectTransport();
    if (transport == StudioTransport.localMacLan) {
      final cfg = _readConfig();
      try {
        final uri = Uri.parse('${_localBaseUrl(cfg)}/search/notebooks')
            .replace(queryParameters: {'q': q, 'limit': '20'});
        final resp = await _client.get(uri).timeout(const Duration(seconds: 8));
        if (resp.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
          return (data['hits'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(NotebookSearchHit.fromJson)
              .toList();
        }
      } catch (_) {}
    }
    return _db.searchLocalNotebookPages(q);
  }

  Future<List<VaultCommitInfo>> fetchTimeMachineHistory({
    String? notebookId,
  }) async {
    final cfg = _readConfig();
    final uri = Uri.parse('${_localBaseUrl(cfg)}/vault/history').replace(
      queryParameters: {
        'limit': '30',
        'notebook_id': ?notebookId,
      },
    );
    final resp = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw StateError('Historial Time Machine no disponible (${resp.statusCode})');
    }
    final data =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return (data['commits'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(VaultCommitInfo.fromJson)
        .toList();
  }

  Future<StudioNotebook?> restoreFromTimeMachine({
    required String commitHash,
    required String notebookId,
    int? pageIndex,
  }) async {
    final cfg = _readConfig();
    final resp = await _client
        .post(
          Uri.parse('${_localBaseUrl(cfg)}/vault/restore'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'commit_hash': commitHash,
            'notebook_id': notebookId,
            'page_index': ?pageIndex,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError('No se pudo restaurar versión (${resp.statusCode})');
    }
    return loadNotebook(notebookId);
  }

  Future<int> triggerFinderReadingsScan() async {
    final cfg = _readConfig();
    final resp = await _client
        .post(Uri.parse('${_localBaseUrl(cfg)}/vault/scan-readings'))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode == 200) {
      final data =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      return (data['imported_count'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }
}
