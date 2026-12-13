import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/notebooks/domain/notebook_models.dart';
import '../../features/session/domain/study_models.dart';

part 'app_database.g.dart';

class CachedCards extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get archetype => text()();
  TextColumn get language => text()();
  TextColumn get subjectArea => text()();
  TextColumn get notebookTitle => text()();
  TextColumn get promptLatex => text()();
  TextColumn get formalSynthesisLatex => text()();
  TextColumn get atomicRubricJson => text()();
  TextColumn get glossaryTermsJson => text()();
  TextColumn get frontSvgUrl => text().nullable()();
  TextColumn get backSvgUrl => text().nullable()();
  TextColumn get frontPngUrl => text().nullable()();
  TextColumn get backPngUrl => text().nullable()();
  TextColumn get graphicEngine => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get due => text().nullable()();
  RealColumn get stability => real().nullable()();
  RealColumn get difficulty => real().nullable()();
  IntColumn get reps => integer().withDefault(const Constant(0))();
  IntColumn get lapses => integer().withDefault(const Constant(0))();
  TextColumn get notebookId => text().nullable()();
  TextColumn get pageId => text().nullable()();
  IntColumn get pageIndex => integer().nullable()();
  TextColumn get anchorBboxJson => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CachedConcepts extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get subjectArea => text()();
  TextColumn get notebookTitle => text()();
  TextColumn get summaryLatex => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CachedFsrsStates extends Table {
  TextColumn get cardId => text()();
  TextColumn get due => text()();
  RealColumn get stability => real().nullable()();
  RealColumn get difficulty => real().nullable()();
  IntColumn get reps => integer().withDefault(const Constant(0))();
  IntColumn get lapses => integer().withDefault(const Constant(0))();
  TextColumn get lastReview => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {cardId};
}

class CachedReviewLogs extends Table {
  TextColumn get id => text()();
  TextColumn get cardId => text()();
  IntColumn get confidenceLevel => integer()();
  IntColumn get rating => integer()();
  BoolColumn get hypercorrectionTriggered =>
      boolean().withDefault(const Constant(false))();
  TextColumn get feedback => text().withDefault(const Constant(''))();
  DateTimeColumn get reviewedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PendingSyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get operation => text()(); // "evaluate_answer" | "override_rating"
  TextColumn get cardId => text()();
  TextColumn get payloadJson => text()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get nextRetryAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class LocalNotebookFolders extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get subjectArea =>
      text().withDefault(const Constant('interdisciplinary'))();
  TextColumn get coverColor => text().withDefault(const Constant('#3B82C4'))();
  BoolColumn get includeInFlashcards =>
      boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get createdAt => text().withDefault(const Constant(''))();
  TextColumn get updatedAt => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalNotebooks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get subjectArea => text()();
  TextColumn get language => text().withDefault(const Constant('es'))();
  TextColumn get sourceType =>
      text().withDefault(const Constant('kandly_native'))();
  TextColumn get folderId => text().nullable()();
  TextColumn get folderName => text().withDefault(const Constant(''))();
  TextColumn get coverColor => text().withDefault(const Constant('#E65C00'))();
  TextColumn get coverStyle => text().withDefault(const Constant('classic'))();
  BoolColumn get includeInFlashcards =>
      boolean().withDefault(const Constant(true))();
  TextColumn get structuredDocMarkdown =>
      text().withDefault(const Constant(''))();
  TextColumn get defaultTemplate =>
      text().withDefault(const Constant('dot_grid'))();
  IntColumn get pageCount => integer().withDefault(const Constant(1))();
  IntColumn get latestOpSeq => integer().withDefault(const Constant(0))();
  TextColumn get updatedAt => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalNotebookPages extends Table {
  TextColumn get id => text()();
  TextColumn get notebookId => text()();
  IntColumn get pageIndex => integer()();
  TextColumn get orientation =>
      text().withDefault(const Constant('portrait'))();
  TextColumn get template => text().withDefault(const Constant('dot_grid'))();
  BoolColumn get isBookmarked =>
      boolean().withDefault(const Constant(false))();
  TextColumn get pdfAssetPath => text().nullable()();
  IntColumn get pdfPageIndex => integer().nullable()();
  TextColumn get audioAssetPath => text().nullable()();
  IntColumn get audioDurationMs => integer().withDefault(const Constant(0))();
  TextColumn get ocrMarkdown => text().withDefault(const Constant(''))();
  TextColumn get structuredDocMarkdown =>
      text().withDefault(const Constant(''))();
  TextColumn get strokesJson => text().withDefault(const Constant('[]'))();
  TextColumn get objectsJson => text().withDefault(const Constant('[]'))();
  TextColumn get updatedAt => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PendingNotebookOps extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get clientOpId => text().unique()();
  TextColumn get notebookId => text()();
  TextColumn get pageId => text().nullable()();
  TextColumn get opType => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(
  tables: [
    CachedCards,
    CachedConcepts,
    CachedFsrsStates,
    CachedReviewLogs,
    PendingSyncQueue,
    LocalNotebookFolders,
    LocalNotebooks,
    LocalNotebookPages,
    PendingNotebookOps,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(cachedCards, cachedCards.notebookId);
        await m.addColumn(cachedCards, cachedCards.pageId);
        await m.addColumn(cachedCards, cachedCards.pageIndex);
        await m.addColumn(cachedCards, cachedCards.anchorBboxJson);
        await m.createTable(localNotebooks);
        await m.createTable(localNotebookPages);
        await m.createTable(pendingNotebookOps);
      }
      if (from < 3) {
        await m.createTable(localNotebookFolders);
        await m.addColumn(localNotebooks, localNotebooks.folderId);
        await m.addColumn(localNotebooks, localNotebooks.coverStyle);
        await m.addColumn(localNotebooks, localNotebooks.includeInFlashcards);
        await m.addColumn(
          localNotebooks,
          localNotebooks.structuredDocMarkdown,
        );
        await m.addColumn(
          localNotebookPages,
          localNotebookPages.structuredDocMarkdown,
        );
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'kandly_offline_v2',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  Future<void> replaceCachedCards(List<StudyCard> cards) async {
    await transaction(() async {
      final incomingIds = cards.map((c) => c.id).toSet();
      final existing = await select(cachedCards).get();
      for (final row in existing) {
        if (!incomingIds.contains(row.id)) {
          await (delete(cachedCards)..where((t) => t.id.equals(row.id))).go();
        }
      }
      for (final c in cards) {
        await into(cachedCards).insertOnConflictUpdate(
          CachedCardsCompanion.insert(
            id: c.id,
            title: c.title,
            archetype: c.archetype,
            language: c.language,
            subjectArea: c.subjectArea,
            notebookTitle: c.notebookTitle,
            promptLatex: c.promptLatex,
            formalSynthesisLatex: c.formalSynthesisLatex,
            atomicRubricJson: jsonEncode(c.atomicRubric.toJson()),
            glossaryTermsJson: jsonEncode(c.glossaryTerms),
            frontSvgUrl: Value(c.frontSvgUrl),
            backSvgUrl: Value(c.backSvgUrl),
            frontPngUrl: Value(c.frontPngUrl),
            backPngUrl: Value(c.backPngUrl),
            graphicEngine: Value(c.graphicEngine),
            status: Value(c.status),
            due: Value(c.due),
            stability: Value(c.stability),
            difficulty: Value(c.difficulty),
            reps: Value(c.reps),
            lapses: Value(c.lapses),
            notebookId: Value(c.notebookId),
            pageId: Value(c.pageId),
            pageIndex: Value(c.pageIndex),
            anchorBboxJson: Value(
              c.anchorBbox != null ? jsonEncode(c.anchorBbox) : null,
            ),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
        if (c.due != null) {
          await into(cachedFsrsStates).insertOnConflictUpdate(
            CachedFsrsStatesCompanion.insert(
              cardId: c.id,
              due: c.due!,
              stability: Value(c.stability),
              difficulty: Value(c.difficulty),
              reps: Value(c.reps),
              lapses: Value(c.lapses),
            ),
          );
        }
      }
    });
  }

  Future<List<StudyCard>> loadAllCards() async {
    final rows = await select(cachedCards).get();
    return rows.map(_rowToStudyCard).toList();
  }

  Future<List<StudyCard>> loadDueCards([DateTime? asOf]) async {
    final cutoff = (asOf ?? DateTime.now()).toUtc();
    final rows = await (select(cachedCards)
          ..where((t) => t.status.equals('active')))
        .get();
    final dueCards = <StudyCard>[];
    for (final r in rows) {
      final card = _rowToStudyCard(r);
      final dueStr = card.due;
      if (dueStr == null || dueStr.isEmpty) {
        dueCards.add(card);
        continue;
      }
      final parsedDue = DateTime.tryParse(dueStr)?.toUtc();
      if (parsedDue == null || !parsedDue.isAfter(cutoff)) {
        dueCards.add(card);
      }
    }
    return dueCards;
  }

  Future<void> upsertSingleCard(StudyCard card) async {
    await into(cachedCards).insertOnConflictUpdate(
      CachedCardsCompanion.insert(
        id: card.id,
        title: card.title,
        archetype: card.archetype,
        language: card.language,
        subjectArea: card.subjectArea,
        notebookTitle: card.notebookTitle,
        promptLatex: card.promptLatex,
        formalSynthesisLatex: card.formalSynthesisLatex,
        atomicRubricJson: jsonEncode(card.atomicRubric.toJson()),
        glossaryTermsJson: jsonEncode(card.glossaryTerms),
        frontSvgUrl: Value(card.frontSvgUrl),
        backSvgUrl: Value(card.backSvgUrl),
        frontPngUrl: Value(card.frontPngUrl),
        backPngUrl: Value(card.backPngUrl),
        graphicEngine: Value(card.graphicEngine),
        status: Value(card.status),
        due: Value(card.due),
        stability: Value(card.stability),
        difficulty: Value(card.difficulty),
        reps: Value(card.reps),
        lapses: Value(card.lapses),
        notebookId: Value(card.notebookId),
        pageId: Value(card.pageId),
        pageIndex: Value(card.pageIndex),
        anchorBboxJson: Value(
          card.anchorBbox != null ? jsonEncode(card.anchorBbox) : null,
        ),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> deleteCachedCards(List<String> cardIds) async {
    if (cardIds.isEmpty) return;
    await transaction(() async {
      await (delete(cachedCards)..where((t) => t.id.isIn(cardIds))).go();
      await (delete(cachedFsrsStates)..where((t) => t.cardId.isIn(cardIds)))
          .go();
      await (delete(cachedReviewLogs)..where((t) => t.cardId.isIn(cardIds)))
          .go();
    });
  }

  Future<void> upsertLocalFolder(NotebookFolder folder) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await transaction(() async {
      await into(localNotebookFolders).insertOnConflictUpdate(
        LocalNotebookFoldersCompanion.insert(
          id: folder.id,
          name: folder.name,
          subjectArea: Value(folder.subjectArea),
          coverColor: Value(folder.coverColor),
          includeInFlashcards: Value(folder.includeInFlashcards),
          sortOrder: Value(folder.sortOrder),
          createdAt: Value(folder.createdAt.isNotEmpty ? folder.createdAt : nowIso),
          updatedAt: Value(folder.updatedAt.isNotEmpty ? folder.updatedAt : nowIso),
        ),
      );
      await (update(localNotebooks)..where((t) => t.folderId.equals(folder.id)))
          .write(LocalNotebooksCompanion(folderName: Value(folder.name)));
    });
  }

  Future<List<NotebookFolder>> loadLocalFolders() async {
    final rows = await (select(localNotebookFolders)
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.desc(t.updatedAt),
          ]))
        .get();
    final nbs = await select(localNotebooks).get();
    final counts = <String, int>{};
    for (final n in nbs) {
      final fid = n.folderId;
      if (fid != null && fid.isNotEmpty) {
        counts[fid] = (counts[fid] ?? 0) + 1;
      }
    }
    return rows
        .map(
          (r) => NotebookFolder(
            id: r.id,
            name: r.name,
            subjectArea: r.subjectArea,
            coverColor: r.coverColor,
            includeInFlashcards: r.includeInFlashcards,
            sortOrder: r.sortOrder,
            notebookCount: counts[r.id] ?? 0,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }

  Future<void> deleteLocalFolder(String folderId) async {
    await transaction(() async {
      await (update(localNotebooks)..where((t) => t.folderId.equals(folderId)))
          .write(
            const LocalNotebooksCompanion(
              folderId: Value(null),
              folderName: Value(''),
            ),
          );
      await (delete(localNotebookFolders)..where((t) => t.id.equals(folderId)))
          .go();
    });
  }

  Future<void> recordReviewLocally({
    required String logId,
    required String cardId,
    required int confidenceLevel,
    required int rating,
    required bool hypercorrectionTriggered,
    required String feedback,
    String? nextDue,
  }) async {
    await transaction(() async {
      await into(cachedReviewLogs).insertOnConflictUpdate(
        CachedReviewLogsCompanion.insert(
          id: logId,
          cardId: cardId,
          confidenceLevel: confidenceLevel,
          rating: rating,
          hypercorrectionTriggered: Value(hypercorrectionTriggered),
          feedback: Value(feedback),
        ),
      );
      if (nextDue != null && nextDue.isNotEmpty) {
        await (update(cachedCards)..where((t) => t.id.equals(cardId))).write(
          CachedCardsCompanion(
            due: Value(nextDue),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
      }
    });
  }

  Future<int> enqueueSyncOperation({
    required String operation,
    required String cardId,
    required Map<String, dynamic> payload,
  }) {
    return into(pendingSyncQueue).insert(
      PendingSyncQueueCompanion.insert(
        operation: operation,
        cardId: cardId,
        payloadJson: jsonEncode(payload),
      ),
    );
  }

  Future<List<PendingSyncQueueData>> getDueSyncItems([DateTime? now]) {
    final cutoff = (now ?? DateTime.now()).toUtc();
    return (select(pendingSyncQueue)
          ..where((t) => t.nextRetryAt.isSmallerOrEqualValue(cutoff))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Future<int> countPendingSyncItems() async {
    final all = await select(pendingSyncQueue).get();
    return all.length;
  }

  Future<void> removeSyncItem(int id) async {
    await (delete(pendingSyncQueue)..where((t) => t.id.equals(id))).go();
  }

  Future<void> scheduleSyncRetry(
    int id,
    int currentRetryCount,
    String errorMessage,
  ) async {
    final nextRetries = currentRetryCount + 1;
    final delaySeconds = 15 * (1 << nextRetries.clamp(0, 6));
    final nextAt = DateTime.now().toUtc().add(Duration(seconds: delaySeconds));
    await (update(pendingSyncQueue)..where((t) => t.id.equals(id))).write(
      PendingSyncQueueCompanion(
        retryCount: Value(nextRetries),
        lastError: Value(errorMessage),
        nextRetryAt: Value(nextAt),
      ),
    );
  }

  Future<HomeMetrics> computeOfflineHomeMetrics() async {
    final all = await loadAllCards();
    final active = all.where((c) => c.status == 'active').toList();
    final due = await loadDueCards();
    final backlogCount = all.where((c) => c.status == 'backlog').length;
    final logs = await select(cachedReviewLogs).get();

    final matrix = <String, Map<String, int>>{
      '1': {'recalled': 0, 'missed': 0},
      '2': {'recalled': 0, 'missed': 0},
      '3': {'recalled': 0, 'missed': 0},
    };
    var pendingHc = 0;
    for (final l in logs) {
      final key = '${l.confidenceLevel}';
      if (matrix.containsKey(key)) {
        if (l.rating >= 3) {
          matrix[key]!['recalled'] = matrix[key]!['recalled']! + 1;
        } else {
          matrix[key]!['missed'] = matrix[key]!['missed']! + 1;
        }
      }
      if (l.hypercorrectionTriggered) pendingHc++;
    }
    final c3Total = matrix['3']!['recalled']! + matrix['3']!['missed']!;
    final c3Acc = c3Total > 0 ? matrix['3']!['recalled']! / c3Total : null;

    final bySubject = <String, List<StudyCard>>{};
    for (final c in active) {
      bySubject.putIfAbsent(c.subjectArea, () => []).add(c);
    }
    final dueIds = due.map((e) => e.id).toSet();
    final breakdown = bySubject.entries.map((e) {
      final list = e.value;
      final avgStab = list.isEmpty
          ? 0.0
          : list.map((c) => c.stability ?? 0.0).reduce((a, b) => a + b) /
                list.length;
      return SubjectMastery(
        subjectArea: e.key,
        totalCards: list.length,
        dueCards: list.where((c) => dueIds.contains(c.id)).length,
        avgStability: avgStab,
      );
    }).toList();

    return HomeMetrics(
      dueCount: due.length,
      activeTotal: active.length,
      backlogCount: backlogCount,
      releasedTodayCount: active.length,
      streakDays: logs.isEmpty ? 0 : 1,
      calibrationAccuracyC3: c3Acc,
      calibrationC3Total: c3Total,
      pendingHypercorrections: pendingHc,
      subjectBreakdown: breakdown,
      calibrationMatrix: matrix,
    );
  }

  StudyCard _rowToStudyCard(CachedCard r) {
    final rubric = AtomicRubric.fromJson(
      jsonDecode(r.atomicRubricJson) as Map<String, dynamic>,
    );
    final glossary = (jsonDecode(r.glossaryTermsJson) as List<dynamic>)
        .map((e) => e.toString())
        .toList();
    return StudyCard(
      id: r.id,
      title: r.title,
      archetype: r.archetype,
      language: r.language,
      subjectArea: r.subjectArea,
      notebookTitle: r.notebookTitle,
      promptLatex: r.promptLatex,
      formalSynthesisLatex: r.formalSynthesisLatex,
      atomicRubric: rubric,
      glossaryTerms: glossary,
      frontSvgUrl: r.frontSvgUrl,
      backSvgUrl: r.backSvgUrl,
      frontPngUrl: r.frontPngUrl,
      backPngUrl: r.backPngUrl,
      graphicEngine: r.graphicEngine,
      status: r.status,
      due: r.due,
      stability: r.stability,
      difficulty: r.difficulty,
      reps: r.reps,
      lapses: r.lapses,
      notebookId: r.notebookId,
      pageId: r.pageId,
      pageIndex: r.pageIndex,
      anchorBbox: _decodeBbox(r.anchorBboxJson),
    );
  }

  Map<String, double>? _decodeBbox(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return {
        'x': (map['x'] as num).toDouble(),
        'y': (map['y'] as num).toDouble(),
        'width': (map['width'] as num).toDouble(),
        'height': (map['height'] as num).toDouble(),
      };
    } catch (_) {
      return null;
    }
  }

  // ---------------- Kandly Studio Notebooks Offline Storage ----------------

  Future<void> upsertLocalNotebook(StudioNotebook notebook) async {
    await transaction(() async {
      await into(localNotebooks).insertOnConflictUpdate(
        LocalNotebooksCompanion.insert(
          id: notebook.id,
          title: notebook.title,
          subjectArea: notebook.subjectArea,
          language: Value(notebook.language),
          sourceType: Value(notebook.sourceType),
          folderId: Value(notebook.folderId),
          folderName: Value(notebook.folderName),
          coverColor: Value(notebook.coverColor),
          coverStyle: Value(notebook.coverStyle.wire),
          includeInFlashcards: Value(notebook.includeInFlashcards),
          structuredDocMarkdown: Value(notebook.structuredDocMarkdown),
          defaultTemplate: Value(notebook.defaultTemplate.wire),
          pageCount: Value(
            notebook.pages.isNotEmpty ? notebook.pages.length : notebook.pageCount,
          ),
          latestOpSeq: Value(notebook.latestOpSeq),
          updatedAt: Value(
            notebook.updatedAt.isNotEmpty
                ? notebook.updatedAt
                : DateTime.now().toUtc().toIso8601String(),
          ),
        ),
      );
      if (notebook.pages.isNotEmpty) {
        final incomingPageIds = notebook.pages.map((p) => p.id).toSet();
        final existing = await (select(localNotebookPages)
              ..where((t) => t.notebookId.equals(notebook.id)))
            .get();
        for (final row in existing) {
          if (!incomingPageIds.contains(row.id)) {
            await (delete(localNotebookPages)
                  ..where((t) => t.id.equals(row.id)))
                .go();
          }
        }
        for (final p in notebook.pages) {
          await upsertLocalNotebookPage(p);
        }
      }
    });
  }

  Future<void> upsertLocalNotebookPage(NotebookPage page) async {
    await into(localNotebookPages).insertOnConflictUpdate(
      LocalNotebookPagesCompanion.insert(
        id: page.id,
        notebookId: page.notebookId,
        pageIndex: page.pageIndex,
        orientation: Value(page.orientation.wire),
        template: Value(page.template.wire),
        isBookmarked: Value(page.isBookmarked),
        pdfAssetPath: Value(page.pdfAssetPath),
        pdfPageIndex: Value(page.pdfPageIndex),
        audioAssetPath: Value(page.audioAssetPath),
        audioDurationMs: Value(page.audioDurationMs),
        ocrMarkdown: Value(page.ocrMarkdown),
        structuredDocMarkdown: Value(page.structuredDocMarkdown),
        strokesJson: Value(
          jsonEncode(page.strokes.map((s) => s.toJson()).toList()),
        ),
        objectsJson: Value(
          jsonEncode(page.objects.map((o) => o.toJson()).toList()),
        ),
        updatedAt: Value(
          page.updatedAt.isNotEmpty
              ? page.updatedAt
              : DateTime.now().toUtc().toIso8601String(),
        ),
      ),
    );
  }

  Future<List<StudioNotebook>> loadLocalNotebooks() async {
    final rows = await (select(localNotebooks)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
    return rows
        .map(
          (r) => StudioNotebook(
            id: r.id,
            title: r.title,
            subjectArea: r.subjectArea,
            language: r.language,
            sourceType: r.sourceType,
            folderId: r.folderId,
            folderName: r.folderName,
            coverColor: r.coverColor,
            coverStyle: NotebookCoverStyle.fromWire(r.coverStyle),
            includeInFlashcards: r.includeInFlashcards,
            structuredDocMarkdown: r.structuredDocMarkdown,
            defaultTemplate: PaperTemplate.fromWire(r.defaultTemplate),
            pageCount: r.pageCount,
            updatedAt: r.updatedAt,
            latestOpSeq: r.latestOpSeq,
          ),
        )
        .toList();
  }

  Future<StudioNotebook?> loadLocalNotebookDocument(String notebookId) async {
    final nb = await (select(localNotebooks)
          ..where((t) => t.id.equals(notebookId)))
        .getSingleOrNull();
    if (nb == null) return null;
    final pageRows = await (select(localNotebookPages)
          ..where((t) => t.notebookId.equals(notebookId))
          ..orderBy([(t) => OrderingTerm.asc(t.pageIndex)]))
        .get();
    final pages = pageRows.map((p) {
      final strokes = (jsonDecode(p.strokesJson) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(InkStroke.fromJson)
          .toList();
      final objects = (jsonDecode(p.objectsJson) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(CanvasObject.fromJson)
          .toList();
      return NotebookPage(
        id: p.id,
        notebookId: p.notebookId,
        pageIndex: p.pageIndex,
        orientation: PageOrientation.fromWire(p.orientation),
        template: PaperTemplate.fromWire(p.template),
        isBookmarked: p.isBookmarked,
        pdfAssetPath: p.pdfAssetPath,
        pdfPageIndex: p.pdfPageIndex,
        audioAssetPath: p.audioAssetPath,
        audioDurationMs: p.audioDurationMs,
        ocrMarkdown: p.ocrMarkdown,
        structuredDocMarkdown: p.structuredDocMarkdown,
        strokes: strokes,
        objects: objects,
        updatedAt: p.updatedAt,
      );
    }).toList();

    return StudioNotebook(
      id: nb.id,
      title: nb.title,
      subjectArea: nb.subjectArea,
      language: nb.language,
      sourceType: nb.sourceType,
      folderId: nb.folderId,
      folderName: nb.folderName,
      coverColor: nb.coverColor,
      coverStyle: NotebookCoverStyle.fromWire(nb.coverStyle),
      includeInFlashcards: nb.includeInFlashcards,
      structuredDocMarkdown: nb.structuredDocMarkdown,
      defaultTemplate: PaperTemplate.fromWire(nb.defaultTemplate),
      pageCount: pages.length,
      updatedAt: nb.updatedAt,
      pages: pages,
      latestOpSeq: nb.latestOpSeq,
    );
  }

  Future<void> deleteLocalNotebook(String notebookId) async {
    await transaction(() async {
      await (delete(localNotebookPages)
            ..where((t) => t.notebookId.equals(notebookId)))
          .go();
      await (delete(pendingNotebookOps)
            ..where((t) => t.notebookId.equals(notebookId)))
          .go();
      await (delete(localNotebooks)..where((t) => t.id.equals(notebookId)))
          .go();
    });
  }

  Future<void> enqueueNotebookOp(NotebookOp op) async {
    await into(pendingNotebookOps).insert(
      PendingNotebookOpsCompanion.insert(
        clientOpId: op.clientOpId,
        notebookId: op.notebookId,
        pageId: Value(op.pageId),
        opType: op.opType,
        payloadJson: jsonEncode(op.payload),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<List<PendingNotebookOp>> loadPendingNotebookOps([
    String? notebookId,
  ]) async {
    final query = select(pendingNotebookOps)
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    if (notebookId != null) {
      query.where((t) => t.notebookId.equals(notebookId));
    }
    return query.get();
  }

  Future<void> clearPendingNotebookOps(List<int> ids) async {
    if (ids.isEmpty) return;
    await (delete(pendingNotebookOps)..where((t) => t.id.isIn(ids))).go();
  }

  Future<int> countPendingNotebookOps() async {
    final all = await select(pendingNotebookOps).get();
    return all.length;
  }

  Future<List<NotebookSearchHit>> searchLocalNotebookPages(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final nbs = await loadLocalNotebooks();
    final nbMap = {for (final n in nbs) n.id: n};
    final pages = await select(localNotebookPages).get();
    final hits = <NotebookSearchHit>[];
    for (final p in pages) {
      final nb = nbMap[p.notebookId];
      if (nb == null) continue;
      final buf = StringBuffer()
        ..writeln(nb.title)
        ..writeln(p.ocrMarkdown);
      try {
        final objs = (jsonDecode(p.objectsJson) as List<dynamic>)
            .whereType<Map<String, dynamic>>();
        for (final o in objs) {
          final data = o['data'] as Map<String, dynamic>? ?? const {};
          for (final k in const ['text', 'latex', 'marginal_note']) {
            final v = data[k]?.toString();
            if (v != null && v.isNotEmpty) buf.writeln(v);
          }
        }
      } catch (_) {}
      final combined = buf.toString();
      if (combined.toLowerCase().contains(q)) {
        hits.add(
          NotebookSearchHit(
            notebookId: nb.id,
            notebookTitle: nb.title,
            subjectArea: nb.subjectArea,
            pageId: p.id,
            pageIndex: p.pageIndex,
            snippet: combined.trim().replaceAll(RegExp(r'\s+'), ' '),
            score: 0.75,
          ),
        );
      }
    }
    return hits;
  }
}
