import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/animated_hand_underline.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../session/domain/study_models.dart';

class SessionSummaryScreen extends StatelessWidget {
  const SessionSummaryScreen({super.key, this.outcome});

  final SessionOutcome? outcome;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final summary = outcome ??
        const SessionOutcome(
          totalReviewed: 0,
          confidentCorrect: 0,
          hypercorrectionsTriggered: 0,
        );

    final count = summary.totalReviewed;
    final subtitle = count == 0
        ? 'No quedaron conceptos pendientes en este repaso.'
        : count == 1
            ? '1 concepto repasado'
            : '$count conceptos repasados';

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.session,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              children: [
                Text(
                  'Sesión completada',
                  style: textTheme.displayLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: textTheme.bodyLarge?.copyWith(color: k.inkSecondary),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: k.borderSubtle),
                      bottom: BorderSide(color: k.borderSubtle),
                    ),
                  ),
                  child: Wrap(
                    spacing: 28,
                    runSpacing: 10,
                    children: [
                      _SummaryMetric(
                        value: '${summary.totalReviewed}',
                        label: 'Repasados',
                      ),
                      _SummaryMetric(
                        value: '${summary.confidentCorrect}',
                        label: 'Certeza exacta',
                      ),
                      _SummaryMetric(
                        value: '${summary.hypercorrectionsTriggered}',
                        label: 'Para reforzar',
                        accent: summary.hypercorrectionsTriggered > 0,
                      ),
                    ],
                  ),
                ),
                if (summary.hypercorrectionTitles.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  KandlySurfaceCard(
                    padding: const EdgeInsets.all(20),
                    backgroundColor: k.dangerSoft,
                    borderColor: k.danger.withValues(alpha: 0.25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Contraejemplos programados',
                          style: textTheme.titleMedium?.copyWith(
                            color: k.danger,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Preparamos tarjetas enfocadas en los puntos que conviene reforzar en tu próximo repaso:',
                          style: textTheme.bodyMedium?.copyWith(
                            color: k.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const AnimatedHandUnderline(width: 170, height: 10),
                        const SizedBox(height: 12),
                        for (final title in summary.hypercorrectionTitles)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '•',
                                  style: textTheme.bodyLarge?.copyWith(
                                    color: k.danger,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(title, style: textTheme.bodyLarge),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (summary.completedCardTitles.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const KandlySectionHeader(title: 'Conceptos repasados'),
                  KandlyGroupedList(
                    children: [
                      for (final title in summary.completedCardTitles)
                        KandlyGroupedRow(
                          leading: Icon(
                            CupertinoIcons.checkmark_circle_fill,
                            size: 18,
                            color: k.success,
                          ),
                          title: Text(
                            title,
                            style: textTheme.bodyMedium?.copyWith(
                              color: k.inkPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        context.go('/');
                      },
                      icon: const Icon(CupertinoIcons.book, size: 17),
                      label: const Text('Volver a Hoy'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/library'),
                      icon: const Icon(
                        CupertinoIcons.square_stack_3d_up,
                        size: 17,
                      ),
                      label: const Text('Ir a Biblioteca'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.value,
    required this.label,
    this.accent = false,
  });

  final String value;
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: textTheme.headlineMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
            color: accent ? k.accentInk : k.inkPrimary,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: k.inkSecondary),
        ),
      ],
    );
  }
}
