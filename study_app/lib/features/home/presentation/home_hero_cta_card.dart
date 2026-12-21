import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_stationery_decor.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../../core/widgets/kandly_tactile_button.dart';
import '../../../core/widgets/subject_dot.dart';
import '../../session/domain/study_models.dart';

/// Cozy stationery protagonist card on Hoy: harmonious theme wash, clean text
/// without unnecessary pill boxes, and tactile CTA "Empezar sesión completa".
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
        backgroundColor: k.surfaceRaised,
        washiColor: k.accentSoft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            PastelIconBadge(
              icon: CupertinoIcons.checkmark_seal_fill,
              backgroundColor: k.successSoft,
              iconColor: k.success,
              size: 56,
              iconSize: 28,
              radius: 19,
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        size: 14,
                        color: k.success,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Sin pendientes para hoy',
                        style: textTheme.labelMedium?.copyWith(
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
                        : 'Tómate un respiro, abre un cuaderno o explora tus apuntes cuando quieras.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: k.inkSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      KandlyTactileButton(
                        icon: CupertinoIcons.book_fill,
                        label: 'Ir a Cuadernos',
                        onPressed: () => context.go('/notebooks'),
                      ),
                      KandlyTactileButton.tonal(
                        icon: CupertinoIcons.square_stack_3d_up,
                        label: 'Explorar biblioteca',
                        onPressed: () => context.go('/library'),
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
      padding: EdgeInsets.zero,
      backgroundColor: k.surfaceRaised,
      borderColor: k.accent.withValues(alpha: k.isDark ? 0.28 : 0.18),
      washiColor: k.accentSoft,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              k.accentSoft.withValues(alpha: k.isDark ? 0.45 : 0.55),
              k.surfaceRaised,
              k.surfaceRaised,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.clock,
                        size: 14,
                        color: k.accentInk,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        estimate,
                        style: textTheme.labelMedium?.copyWith(
                          color: k.accentInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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
              style: textTheme.headlineLarge?.copyWith(fontSize: 25),
            ),
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                style: textTheme.bodyMedium?.copyWith(
                  color: k.inkSecondary,
                  height: 1.4,
                ),
                children: [
                  const TextSpan(text: 'Siguiente: '),
                  TextSpan(
                    text: card.title,
                    style: TextStyle(
                      color: k.inkPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                KandlyTactileButton(
                  icon: CupertinoIcons.play_fill,
                  label: 'Empezar sesión completa',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    context.go('/session');
                  },
                ),
                KandlyTactileButton.tonal(
                  label: 'Explorar biblioteca',
                  onPressed: () => context.go('/library'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
