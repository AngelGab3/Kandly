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

/// Cozy protagonist card on Hoy: due count + time estimate, "Empezar sesión completa" CTA,
/// or a warm mascot empty state when everything is reviewed.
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
        padding: const EdgeInsets.all(24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: k.accentSoft,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: k.accent.withValues(alpha: 0.2)),
              ),
              child: Image.asset(
                'assets/branding/kandly_logo.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        size: 16,
                        color: k.success,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Sin pendientes para hoy',
                        style: textTheme.labelLarge?.copyWith(
                          color: k.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('¡Todo al día!', style: textTheme.headlineMedium),
                  const SizedBox(height: 4),
                  Text(
                    backlogCount > 0
                        ? 'Tienes $backlogCount tarjeta(s) programadas para los próximos días. Tómate un respiro o abre un cuaderno.'
                        : 'Tómate un respiro, abre un cuaderno o explora tu biblioteca cuando quieras.',
                    style: textTheme.bodySmall?.copyWith(
                      color: k.inkSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          context.go('/notebooks');
                        },
                        icon: const Icon(
                          CupertinoIcons.book_fill,
                          size: 16,
                        ),
                        label: const Text('Ir a Cuadernos'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/library'),
                        icon: const Icon(
                          CupertinoIcons.square_stack_3d_up,
                          size: 15,
                        ),
                        label: const Text('Biblioteca'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final card = nextCard!;
    final estimate = formatSessionEstimate(dueCount);

    return KandlySurfaceCard(
      elevated: true,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: k.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    estimate,
                    style: textTheme.labelMedium?.copyWith(
                      color: k.accentInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SubjectDot(subjectArea: card.subjectArea),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            dueCount == 1
                ? '1 tarjeta lista para repasar'
                : '$dueCount tarjetas listas en tu sesión de hoy',
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          MathMarkdownText(
            'Siguiente: **${card.title}**',
            textStyle: textTheme.bodyMedium?.copyWith(
              color: k.inkSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  context.go('/session');
                },
                icon: const Icon(CupertinoIcons.play_fill, size: 16),
                label: const Text('Empezar sesión completa'),
              ),
              OutlinedButton(
                onPressed: () => context.go('/library'),
                child: const Text('Explorar biblioteca'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
