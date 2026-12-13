import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_glass_bar.dart';
import '../../review/presentation/fsrs_rating_bar.dart';
import 'session_controller.dart';
import 'session_step.dart';

/// Pinned Liquid Glass bottom bar for all 4 progressive disclosure steps in Session.
/// Guarantees the primary CTA is always visible without scrolling on iPad landscape & portrait.
class SessionBottomBar extends StatelessWidget {
  const SessionBottomBar({
    super.key,
    required this.step,
    required this.state,
    required this.onContinueFromQuestion,
    required this.onBackToQuestion,
    required this.onContinueToAnswer,
    required this.onBackToConfidence,
    required this.onSubmitAnswer,
    required this.onRate,
    required this.onNextCard,
  });

  final SessionStep step;
  final StudySessionState state;
  final VoidCallback onContinueFromQuestion;
  final VoidCallback onBackToQuestion;
  final VoidCallback onContinueToAnswer;
  final VoidCallback onBackToConfidence;
  final VoidCallback onSubmitAnswer;
  final ValueChanged<int> onRate;
  final VoidCallback onNextCard;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final width = MediaQuery.sizeOf(context).width;
    final isRegular = width >= 900;
    final hPad = isRegular ? 32.0 : 16.0;

    return KandlyGlassBar(
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12 + bottomInset),
      child: switch (step) {
        SessionStep.question => _QuestionBar(
            isRegular: isRegular,
            textTheme: textTheme,
            k: k,
            onContinue: onContinueFromQuestion,
          ),
        SessionStep.confidence => _ConfidenceBar(
            hasConfidence: state.confidence != null,
            onBack: onBackToQuestion,
            onContinue: onContinueToAnswer,
          ),
        SessionStep.answer => _AnswerBar(
            isRegular: isRegular,
            hasConfidence: state.confidence != null,
            submitting: state.submitting,
            attemptCount: state.attemptCount,
            textTheme: textTheme,
            k: k,
            onBack: onBackToConfidence,
            onSubmit: onSubmitAnswer,
          ),
        SessionStep.result => FsrsRatingBar(
            suggestedRating: state.evaluation?.suggestedRating ?? 3,
            selectedRating: state.selectedRating,
            hasLastCard: state.hasLastCard,
            nextDue: state.evaluation?.nextDue,
            queuedOffline: state.evaluation?.queuedOffline ?? false,
            onRate: onRate,
            onNext: onNextCard,
          ),
      },
    );
  }
}

class _QuestionBar extends StatelessWidget {
  const _QuestionBar({
    required this.isRegular,
    required this.textTheme,
    required this.k,
    required this.onContinue,
  });

  final bool isRegular;
  final TextTheme textTheme;
  final KandlyTheme k;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (isRegular)
          Expanded(
            child: Text(
              'Tómate un momento para pensar tu respuesta antes de evaluar tu certeza.',
              style: textTheme.bodySmall?.copyWith(color: k.inkSecondary),
            ),
          )
        else
          const Spacer(),
        const SizedBox(width: 16),
        FilledButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            onContinue();
          },
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Continuar'),
              SizedBox(width: 6),
              Icon(CupertinoIcons.chevron_right, size: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConfidenceBar extends StatelessWidget {
  const _ConfidenceBar({
    required this.hasConfidence,
    required this.onBack,
    required this.onContinue,
  });

  final bool hasConfidence;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        OutlinedButton(
          onPressed: onBack,
          child: const Text('Volver a la pregunta'),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FilledButton(
            onPressed: hasConfidence
                ? () {
                    HapticFeedback.lightImpact();
                    onContinue();
                  }
                : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    hasConfidence ? 'Responder' : 'Elige tu certeza',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(CupertinoIcons.chevron_right, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AnswerBar extends StatelessWidget {
  const _AnswerBar({
    required this.isRegular,
    required this.hasConfidence,
    required this.submitting,
    required this.attemptCount,
    required this.textTheme,
    required this.k,
    required this.onBack,
    required this.onSubmit,
  });

  final bool isRegular;
  final bool hasConfidence;
  final bool submitting;
  final int attemptCount;
  final TextTheme textTheme;
  final KandlyTheme k;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final label = submitting
        ? 'Evaluando...'
        : attemptCount == 2
            ? 'Enviar segundo intento'
            : 'Evaluar';

    return Row(
      children: [
        if (isRegular)
          Expanded(
            child: Text(
              'Atajo rápido: ⌘ + Enter para evaluar',
              style: textTheme.bodySmall?.copyWith(color: k.inkMuted),
            ),
          )
        else
          const Spacer(),
        OutlinedButton(
          onPressed: submitting ? null : onBack,
          child: const Text('Atrás'),
        ),
        const SizedBox(width: 10),
        FilledButton(
          onPressed: hasConfidence && !submitting
              ? () {
                  HapticFeedback.lightImpact();
                  onSubmit();
                }
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (submitting) ...[
                SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: k.onAccent,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text(label),
              if (!submitting) ...[
                const SizedBox(width: 6),
                const Icon(CupertinoIcons.paperplane, size: 15),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
