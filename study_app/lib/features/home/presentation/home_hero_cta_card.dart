import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../../core/widgets/subject_dot.dart';
import '../../session/domain/study_models.dart';
import '../../session/presentation/math_markdown_text.dart';

/// Single protagonist card on Hoy: due count + time estimate, next concept, and primary CTA.
class HomeHeroCtaCard extends StatelessWidget {
  const HomeHeroCtaCard({
    super.key,
    required this.nextCard,
    required this.dueCount,
    required this.backlogCount,
  });

  final StudyCard? nextCard;
  final int dueCount;
  final int backlogCount;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    if (nextCard == null || dueCount == 0) {
      return KandlySurfaceCard(
        elevated: true,
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  CupertinoIcons.checkmark_circle_fill,
                  size: 18,
                  color: k.success,
                ),
                const SizedBox(width: 8),
                Text(
                  'Sin pendientes para hoy',
                  style: textTheme.bodyMedium?.copyWith(
                    color: k.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Estás al día', style: textTheme.headlineLarge),
            const SizedBox(height: 8),
            Text(
              backlogCount > 0
                  ? 'Tienes $backlogCount conceptos en reserva para los próximos días. Puedes explorar tu biblioteca cuando quieras.'
                  : 'Todos tus conceptos están repasados. Puedes explorar definiciones y gráficos en tu biblioteca.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    context.go('/library');
                  },
                  icon: const Icon(
                    CupertinoIcons.square_stack_3d_up,
                    size: 18,
                  ),
                  label: const Text('Explorar biblioteca'),
                ),
                OutlinedButton(
                  onPressed: () => context.go('/session'),
                  child: const Text('Abrir sesión'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final card = nextCard!;
    final estimate = formatSessionEstimate(dueCount);

    return KandlySurfaceCard(
      elevated: true,
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                estimate,
                style: textTheme.bodyMedium?.copyWith(
                  color: k.accentInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SubjectDot(subjectArea: card.subjectArea),
            ],
          ),
          const SizedBox(height: 14),
          Text(card.title, style: textTheme.headlineLarge),
          const SizedBox(height: 10),
          MathMarkdownText(
            card.promptLatex,
            textStyle: textTheme.bodyMedium?.copyWith(
              color: k.inkSecondary,
              height: 1.52,
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 16,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  context.go('/session', extra: card.id);
                },
                icon: const Icon(CupertinoIcons.play_fill, size: 16),
                label: const Text('Empezar repaso'),
              ),
              if (dueCount > 1)
                Text(
                  'Siguiente de $dueCount conceptos listos',
                  style: textTheme.bodySmall,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
