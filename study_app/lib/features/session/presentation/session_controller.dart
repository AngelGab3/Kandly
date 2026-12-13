import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/providers.dart';
import '../domain/study_models.dart';

part 'session_controller.g.dart';

@immutable
class StudySessionState {
  const StudySessionState({
    this.loading = true,
    this.isOffline = false,
    this.pendingSyncCount = 0,
    this.queue = const [],
    this.currentIndex = 0,
    this.confidence,
    this.attemptCount = 1,
    this.priorSocraticQuestion,
    this.submitting = false,
    this.errorMsg,
    this.evaluation,
    this.selectedRating,
    this.completed = false,
    this.confidentCorrectCount = 0,
    this.hypercorrectionCount = 0,
    this.hypercorrectionTitles = const [],
    this.completedTitles = const [],
  });

  final bool loading;
  final bool isOffline;
  final int pendingSyncCount;
  final List<StudyCard> queue;
  final int currentIndex;
  final int? confidence;
  final int attemptCount;
  final String? priorSocraticQuestion;
  final bool submitting;
  final String? errorMsg;
  final EvaluationResult? evaluation;
  final int? selectedRating;
  final bool completed;
  final int confidentCorrectCount;
  final int hypercorrectionCount;
  final List<String> hypercorrectionTitles;
  final List<String> completedTitles;

  StudyCard? get currentCard =>
      queue.isNotEmpty && currentIndex >= 0 && currentIndex < queue.length
      ? queue[currentIndex]
      : null;

  bool get isWaitingFollowup =>
      evaluation != null &&
      evaluation!.status == 'socratic_followup' &&
      (evaluation!.socraticQuestion ?? '').isNotEmpty;

  bool get isCardCompleted => evaluation != null && evaluation!.isCompleted;

  bool get hasLastCard => currentIndex + 1 >= queue.length;

  SessionOutcome toOutcome() => SessionOutcome(
    totalReviewed: completedTitles.length,
    confidentCorrect: confidentCorrectCount,
    hypercorrectionsTriggered: hypercorrectionCount,
    hypercorrectionTitles: hypercorrectionTitles,
    completedCardTitles: completedTitles,
  );

  StudySessionState copyWith({
    bool? loading,
    bool? isOffline,
    int? pendingSyncCount,
    List<StudyCard>? queue,
    int? currentIndex,
    int? Function()? confidence,
    int? attemptCount,
    String? Function()? priorSocraticQuestion,
    bool? submitting,
    String? Function()? errorMsg,
    EvaluationResult? Function()? evaluation,
    int? Function()? selectedRating,
    bool? completed,
    int? confidentCorrectCount,
    int? hypercorrectionCount,
    List<String>? hypercorrectionTitles,
    List<String>? completedTitles,
  }) {
    return StudySessionState(
      loading: loading ?? this.loading,
      isOffline: isOffline ?? this.isOffline,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      confidence: confidence != null ? confidence() : this.confidence,
      attemptCount: attemptCount ?? this.attemptCount,
      priorSocraticQuestion: priorSocraticQuestion != null
          ? priorSocraticQuestion()
          : this.priorSocraticQuestion,
      submitting: submitting ?? this.submitting,
      errorMsg: errorMsg != null ? errorMsg() : this.errorMsg,
      evaluation: evaluation != null ? evaluation() : this.evaluation,
      selectedRating: selectedRating != null
          ? selectedRating()
          : this.selectedRating,
      completed: completed ?? this.completed,
      confidentCorrectCount:
          confidentCorrectCount ?? this.confidentCorrectCount,
      hypercorrectionCount: hypercorrectionCount ?? this.hypercorrectionCount,
      hypercorrectionTitles:
          hypercorrectionTitles ?? this.hypercorrectionTitles,
      completedTitles: completedTitles ?? this.completedTitles,
    );
  }
}

@riverpod
class SessionController extends _$SessionController {
  @override
  StudySessionState build() => const StudySessionState();

  Future<void> loadQueue({String? focusCardId}) async {
    state = state.copyWith(loading: true, errorMsg: () => null, completed: false);
    final repo = ref.read(backendRepositoryProvider);
    final res = await repo.fetchDueCards();
    var cards = res.cards;
    var startIdx = 0;

    if (focusCardId != null) {
      final found = cards.indexWhere((c) => c.id == focusCardId);
      if (found >= 0) {
        startIdx = found;
      } else {
        final allRes = await repo.fetchAllCards();
        final match = allRes.cards.where((c) => c.id == focusCardId).toList();
        if (match.isNotEmpty) {
          cards = [match.first, ...cards];
        }
      }
    }

    state = StudySessionState(
      loading: false,
      isOffline: res.isOffline,
      pendingSyncCount: res.pendingSyncCount,
      queue: cards,
      currentIndex: startIdx,
    );
  }

  void selectConfidence(int level) {
    if (level < 1 || level > 3 || state.isCardCompleted) return;
    state = state.copyWith(confidence: () => level, errorMsg: () => null);
  }

  Future<void> submitAnswer({
    required String studentText,
    required String scratchpadLatex,
    Uint8List? audioBytes,
    String? audioMimeType,
  }) async {
    final card = state.currentCard;
    final confidence = state.confidence;
    if (card == null || confidence == null || state.submitting) return;

    if (studentText.trim().isEmpty &&
        scratchpadLatex.trim().isEmpty &&
        audioBytes == null) {
      state = state.copyWith(
        errorMsg: () => 'Escribe, habla o usa el pizarrón antes de enviar.',
      );
      return;
    }

    state = state.copyWith(submitting: true, errorMsg: () => null);
    try {
      final repo = ref.read(backendRepositoryProvider);
      final result = await repo.evaluateAnswer(
        cardId: card.id,
        confidenceLevel: confidence,
        attemptCount: state.attemptCount,
        studentText: studentText.trim(),
        scratchpadLatex: scratchpadLatex.trim(),
        audioBytes: audioBytes,
        audioMimeType: audioMimeType,
        priorSocraticQuestion: state.priorSocraticQuestion,
      );

      final isFollowup =
          result.status == 'socratic_followup' &&
          (result.socraticQuestion ?? '').isNotEmpty;
      final effectiveRating = result.finalRating ?? result.suggestedRating;
      final newPendingCount = await repo.pendingQueueCount();

      if (isFollowup) {
        state = state.copyWith(
          submitting: false,
          evaluation: () => result,
          attemptCount: 2,
          priorSocraticQuestion: () => result.socraticQuestion,
          pendingSyncCount: newPendingCount,
        );
      } else {
        final nextTitles = [...state.completedTitles, card.title];
        var confCorrect = state.confidentCorrectCount;
        if (confidence == 3 && effectiveRating >= 3) {
          confCorrect += 1;
        }
        var hcCount = state.hypercorrectionCount;
        final hcTitles = [...state.hypercorrectionTitles];
        if (result.hypercorrectionTriggered) {
          hcCount += 1;
          hcTitles.add(card.title);
        }

        state = state.copyWith(
          submitting: false,
          evaluation: () => result,
          selectedRating: () => effectiveRating,
          pendingSyncCount: newPendingCount,
          confidentCorrectCount: confCorrect,
          hypercorrectionCount: hcCount,
          hypercorrectionTitles: hcTitles,
          completedTitles: nextTitles,
        );
      }
    } catch (e) {
      state = state.copyWith(
        submitting: false,
        errorMsg: () => e.toString(),
      );
    }
  }

  Future<void> overrideRating(int rating) async {
    final card = state.currentCard;
    final eval = state.evaluation;
    if (card == null || eval == null || !eval.isCompleted) return;
    if (state.selectedRating == rating) return;

    state = state.copyWith(selectedRating: () => rating, errorMsg: () => null);
    try {
      final repo = ref.read(backendRepositoryProvider);
      final res = await repo.overrideRating(
        cardId: card.id,
        rating: rating,
        reviewLogId: eval.reviewLogId,
      );
      final pending = await repo.pendingQueueCount();
      state = state.copyWith(
        pendingSyncCount: pending,
        evaluation: () => eval.copyWith(
          finalRating: rating,
          nextDue: res.nextDue ?? eval.nextDue,
          hypercorrectionTriggered: res.hypercorrectionTriggered,
        ),
      );
    } catch (e) {
      state = state.copyWith(errorMsg: () => 'No se pudo ajustar nota FSRS: $e');
    }
  }

  void advanceOrFinish() {
    if (state.hasLastCard) {
      state = state.copyWith(completed: true);
      return;
    }
    state = state.copyWith(
      currentIndex: state.currentIndex + 1,
      confidence: () => null,
      attemptCount: 1,
      priorSocraticQuestion: () => null,
      evaluation: () => null,
      selectedRating: () => null,
      errorMsg: () => null,
    );
  }
}
