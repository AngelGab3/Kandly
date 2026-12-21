import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_glass_bar.dart';
import '../../../core/widgets/kandly_tactile_button.dart';
import '../../review/presentation/fsrs_rating_bar.dart';
import 'session_controller.dart';
import 'session_step.dart';

/// Pinned Liquid Glass bottom bar for all 4 progressive disclosure steps in Session.
/// Uses chunky tactile primary buttons and guarantees the CTA is always visible.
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
    this.onSkipToSelfReview,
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
  final VoidCallback? onSkipToSelfReview;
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
            onSkip: onSkipToSelfReview,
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
            onSkip: onSkipToSelfReview,
          ),
        SessionStep.result => FsrsRatingBar(
            suggestedRating: state.evaluation?.suggestedRating ?? 3,
            selectedRating: state.selectedRating,
            hasLastCard: state.hasLastCard,
            nextDue: state.evaluation?.nextDue,
            queuedOffline: state.evaluation?.queuedOffline ?? false,
            isSelfReview:
                state.evaluation?.finalRating == null &&
                state.selectedRating == null,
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
        KandlyTactileButton(
          label: 'Continuar',
          trailingIcon: CupertinoIcons.chevron_right,
          onPressed: onContinue,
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
    this.onSkip,
  });

  final bool hasConfidence;
  final VoidCallback onBack;
  final VoidCallback onContinue;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: KandlyTactileButton.tonal(
            label: 'Volver a la pregunta',
            onPressed: onBack,
          ),
        ),
        const Spacer(),
        if (onSkip != null) ...[
          TextButton(
            onPressed: onSkip,
            child: const Text('Ver respuesta'),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: KandlyTactileButton(
            label: hasConfidence ? 'Responder' : 'Elige tu certeza',
            trailingIcon: CupertinoIcons.chevron_right,
            onPressed: hasConfidence ? onContinue : null,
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
    this.onSkip,
  });

  final bool isRegular;
  final bool hasConfidence;
  final bool submitting;
  final int attemptCount;
  final TextTheme textTheme;
  final KandlyTheme k;
  final VoidCallback onBack;
  final VoidCallback onSubmit;
  final VoidCallback? onSkip;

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
        KandlyTactileButton.tonal(
          label: 'Atrás',
          onPressed: submitting ? null : onBack,
        ),
        if (onSkip != null) ...[
          const SizedBox(width: 8),
          KandlyTactileButton.tonal(
            label: isRegular ? 'Saltar y ver respuesta' : 'Saltar',
            onPressed: submitting ? null : onSkip,
          ),
        ],
        const SizedBox(width: 10),
        KandlyTactileButton(
          label: label,
          trailingIcon: submitting ? null : CupertinoIcons.paperplane,
          onPressed: hasConfidence && !submitting ? onSubmit : null,
        ),
      ],
    );
  }
}
