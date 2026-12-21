import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/animated_hand_underline.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_stationery_decor.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../../core/widgets/kandly_tactile_button.dart';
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
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              children: [
                KandlySurfaceCard(
                  elevated: true,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  backgroundColor: k.mintTint.withValues(
                    alpha: k.isDark ? 0.65 : 0.72,
                  ),
                  borderColor: k.success.withValues(alpha: 0.22),
                  washiColor: k.butterTint,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      PastelIconBadge(
                        icon: CupertinoIcons.checkmark_seal_fill,
                        backgroundColor: k.surfaceRaised,
                        iconColor: k.success,
                        size: 48,
                        iconSize: 24,
                        radius: 16,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sesión completada',
                              style: textTheme.headlineLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: textTheme.bodyMedium?.copyWith(
                                color: k.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _SummaryMetricCard(
                      value: '${summary.totalReviewed}',
                      label: 'Repasados',
                      tint: k.peachTint,
                      valueColor: k.inkPrimary,
                    ),
                    _SummaryMetricCard(
                      value: '${summary.confidentCorrect}',
                      label: 'Certeza exacta',
                      tint: k.mintTint,
                      valueColor: k.success,
                    ),
                    _SummaryMetricCard(
                      value: '${summary.hypercorrectionsTriggered}',
                      label: 'Para reforzar',
                      tint: k.butterTint,
                      valueColor: summary.hypercorrectionsTriggered > 0
                          ? k.accentInk
                          : k.inkPrimary,
                    ),
                  ],
                ),
                if (summary.hypercorrectionTitles.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  KandlySurfaceCard(
                    padding: const EdgeInsets.all(16),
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
                                    fontWeight: FontWeight.w700,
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
                  const SizedBox(height: 14),
                  KandlySectionHeader(
                    title: 'Conceptos repasados',
                    dotColor: k.success,
                  ),
                  KandlyGroupedList(
                    children: [
                      for (final title in summary.completedCardTitles)
                        KandlyGroupedRow(
                          leading: PastelIconBadge(
                            icon: CupertinoIcons.checkmark,
                            backgroundColor: k.mintTint,
                            iconColor: k.success,
                            size: 30,
                            iconSize: 15,
                            radius: 10,
                          ),
                          title: Text(
                            title,
                            style: textTheme.bodyMedium?.copyWith(
                              color: k.inkPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    KandlyTactileButton(
                      icon: CupertinoIcons.book,
                      label: 'Volver a Hoy',
                      onPressed: () => context.go('/'),
                    ),
                    KandlyTactileButton.tonal(
                      icon: CupertinoIcons.square_stack_3d_up,
                      label: 'Ir a Biblioteca',
                      onPressed: () => context.go('/library'),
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

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.value,
    required this.label,
    required this.tint,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color tint;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Container(
      constraints: const BoxConstraints(minWidth: 148),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: k.borderSubtle),
        boxShadow: k.elevationSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: AppTheme.fontDisplay,
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontBody,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: k.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
