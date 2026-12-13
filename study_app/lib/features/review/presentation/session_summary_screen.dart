import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/animated_hand_underline.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/editorial_svg_accent.dart';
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

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.session,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: 0,
                      top: -10,
                      child: EditorialSvgAccent(
                        assetPath: 'assets/illustrations/botanical_twig.svg',
                        width: 24,
                        height: 80,
                        opacity: 0.45,
                        tint: k.inkMuted,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CONSOLIDACIÓN COMPLETADA',
                          style: AppTheme.labelMeta(context, color: k.accentInk),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          summary.totalReviewed == 0
                              ? 'Cola FSRS al día'
                              : '${summary.totalReviewed} conceptos consolidados',
                          style: textTheme.displayLarge,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                EditorialCard(
                  radius: 28,
                  backgroundColor: k.surfaceTinted,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatCol(
                            value: '${summary.totalReviewed}',
                            label: 'CONCEPTOS',
                          ),
                        ),
                        VerticalDivider(width: 24, color: k.borderSubtle),
                        Expanded(
                          child: _StatCol(
                            value: '${summary.confidentCorrect}',
                            label: 'CERTEZA EXACTA',
                          ),
                        ),
                        VerticalDivider(width: 24, color: k.borderSubtle),
                        Expanded(
                          child: _StatCol(
                            value: '${summary.hypercorrectionsTriggered}',
                            label: 'CONTRAEJEMPLOS',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (summary.hypercorrectionTitles.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  EditorialCard(
                    radius: 22,
                    backgroundColor: k.dangerSoft,
                    borderColor: k.accent.withValues(alpha: 0.45),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CONTRAEJEMPLOS PROGRAMADOS',
                          style: AppTheme.labelMeta(context, color: k.danger),
                        ),
                        const SizedBox(height: 8),
                        const AnimatedHandUnderline(width: 170, height: 10),
                        const SizedBox(height: 10),
                        for (final t in summary.hypercorrectionTitles)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('• $t', style: textTheme.bodyLarge),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed: () => context.go('/'),
                      icon: const Icon(Icons.auto_stories_outlined),
                      label: const Text('Volver a Hoy'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/library'),
                      icon: const Icon(Icons.collections_bookmark_outlined),
                      label: const Text('Explorar Biblioteca'),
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

class _StatCol extends StatelessWidget {
  const _StatCol({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
        const SizedBox(height: 6),
        Text(label, style: AppTheme.microMeta(context, color: k.inkSecondary)),
      ],
    );
  }
}
