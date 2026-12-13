import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../session/domain/study_models.dart';

class SessionSummaryScreen extends StatelessWidget {
  const SessionSummaryScreen({
    super.key,
    this.outcome,
  });

  final SessionOutcome? outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = outcome ??
        const SessionOutcome(
          totalReviewed: 0,
          confidentCorrect: 0,
          hypercorrectionsTriggered: 0,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Síntesis de Sesión')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'CONSOLIDACIÓN COMPLETADA',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                summary.totalReviewed == 0
                    ? 'Cola FSRS al día'
                    : '${summary.totalReviewed} conceptos consolidados',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatCol(
                        value: '${summary.totalReviewed}',
                        label: 'Conceptos',
                      ),
                      _StatCol(
                        value: '${summary.confidentCorrect}',
                        label: 'Certeza exacta',
                      ),
                      _StatCol(
                        value: '${summary.hypercorrectionsTriggered}',
                        label: 'Contraejemplos',
                      ),
                    ],
                  ),
                ),
              ),
              if (summary.hypercorrectionTitles.isNotEmpty) ...[
                const SizedBox(height: 16),
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Contraejemplos nocturnos programados',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final t in summary.hypercorrectionTitles)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('• $t'),
                          ),
                      ],
                    ),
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
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Volver a Hoy'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/library'),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('Explorar Biblioteca'),
                  ),
                ],
              ),
            ],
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
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
