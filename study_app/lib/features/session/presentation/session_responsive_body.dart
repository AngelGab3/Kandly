import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../review/presentation/confidence_stamp_bar.dart';
import '../../review/presentation/formal_synthesis_card.dart';
import '../../review/presentation/fsrs_rating_bar.dart';
import '../../review/presentation/hypercorrection_banner.dart';
import '../../review/presentation/rubric_breakdown_card.dart';
import '../../scratchpad/presentation/math_scratchpad.dart';
import '../domain/study_models.dart';
import 'concept_prompt_card.dart';
import 'math_markdown_text.dart';
import 'session_controller.dart';
import 'study_input_panel.dart';

class SessionResponsiveBody extends StatelessWidget {
  const SessionResponsiveBody({
    super.key,
    required this.state,
    required this.card,
    required this.controller,
    required this.textController,
    required this.latexController,
    required this.scratchpadKey,
  });

  final StudySessionState state;
  final StudyCard card;
  final SessionController controller;
  final TextEditingController textController;
  final TextEditingController latexController;
  final GlobalKey<MathScratchpadState> scratchpadKey;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1024;
        final compact = constraints.maxWidth < 680;
        final leftPane = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConceptPromptCard(card: card),
            if (state.isCardCompleted) ...[
              const SizedBox(height: 20),
              FormalSynthesisCard(
                card: card,
                synthesisOverride: state.evaluation?.formalSynthesisLatex,
              ),
            ],
          ],
        );

        final rightPane = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConfidenceStampBar(
              selectedConfidence: state.confidence,
              enabled: !state.isCardCompleted,
              onSelect: controller.selectConfidence,
            ),
            const SizedBox(height: 16),
            if (state.isWaitingFollowup) ...[
              EditorialCard(
                radius: 22,
                padding: const EdgeInsets.all(20),
                backgroundColor: k.butterSurface,
                borderColor: k.secondary.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'REPREGUNTA SOCRÁTICA (INTENTO 2 DE 2)',
                      style: AppTheme.labelMeta(context, color: k.secondary),
                    ),
                    const SizedBox(height: 10),
                    MathMarkdownText(state.evaluation!.socraticQuestion!),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (!state.isCardCompleted)
              StudyInputPanel(
                cardId: card.id,
                cardTitle: card.title,
                textController: textController,
                latexController: latexController,
                scratchpadKey: scratchpadKey,
                hasConfidence: state.confidence != null,
                submitting: state.submitting,
                attemptCount: state.attemptCount,
                isCompact: compact,
                onSubmit: (audioBytes, mime) => controller.submitAnswer(
                  studentText: textController.text,
                  scratchpadLatex: latexController.text,
                  audioBytes: audioBytes,
                  audioMimeType: mime,
                ),
                onError: (msg) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg)),
                  );
                },
              ),
            if (state.errorMsg != null) ...[
              const SizedBox(height: 12),
              Text(
                state.errorMsg!,
                style: TextStyle(color: k.danger),
              ),
            ],
            if (state.isCardCompleted) ...[
              if (state.evaluation!.hypercorrectionTriggered) ...[
                HypercorrectionBanner(
                  detectedErrors: state.evaluation!.detectedErrors,
                ),
                const SizedBox(height: 16),
              ],
              RubricBreakdownCard(
                evaluation: state.evaluation!,
                card: card,
              ),
              const SizedBox(height: 16),
              FsrsRatingBar(
                suggestedRating: state.evaluation!.suggestedRating,
                selectedRating: state.selectedRating,
                hasLastCard: state.hasLastCard,
                nextDue: state.evaluation!.nextDue,
                queuedOffline: state.evaluation!.queuedOffline,
                onRate: controller.overrideRating,
                onNext: controller.advanceOrFinish,
              ),
            ],
          ],
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 52,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: leftPane,
                ),
              ),
              Expanded(
                flex: 48,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(0, 24, 24, 24),
                  child: rightPane,
                ),
              ),
            ],
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              leftPane,
              const SizedBox(height: 16),
              rightPane,
            ],
          ),
        );
      },
    );
  }
}
