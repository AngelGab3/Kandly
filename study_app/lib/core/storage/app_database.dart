import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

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

@DriftDatabase(
  tables: [
    CachedCards,
    CachedConcepts,
    CachedFsrsStates,
    CachedReviewLogs,
    PendingSyncQueue,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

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
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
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
    );
  }
}
