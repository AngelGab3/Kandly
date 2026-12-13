import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../session/domain/study_models.dart';
import '../../session/presentation/concept_prompt_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(homeMetricsProvider);
    final cardsAsync = ref.watch(libraryCardsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kandly'),
        actions: [
          IconButton(
            tooltip: 'Sincronizar',
            icon: const Icon(Icons.sync_rounded),
            onPressed: () async {
              await ref.read(backendRepositoryProvider).flushPendingQueue();
              ref.invalidate(homeMetricsProvider);
              ref.invalidate(libraryCardsProvider);
            },
          ),
          IconButton(
            tooltip: 'Biblioteca',
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => context.go('/library'),
          ),
          IconButton(
            tooltip: 'Ajustes',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      body: metricsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error al cargar métricas: $e')),
        data: (metrics) {
          final allCards = cardsAsync.asData?.value.cards ?? const <StudyCard>[];
          final firstDue = allCards.where((c) => c.status == 'active').firstOrNull;
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(homeMetricsProvider);
              ref.invalidate(libraryCardsProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'CONSOLIDACIÓN NEUROCOGNITIVA',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  metrics.dueCount > 0
                      ? '${metrics.dueCount} conceptos listos para consolidar'
                      : 'Memoria FSRS al día',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                _KpiStrip(metrics: metrics),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          firstDue != null ? firstDue.title : 'Cola FSRS vacía',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          firstDue != null
                              ? '${formatSubjectLabel(firstDue.subjectArea)} · ${firstDue.notebookTitle}'
                              : 'Procesa nuevas notas en tu Mac o revisa tu biblioteca.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => context.go('/session'),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            metrics.dueCount > 0
                                ? 'Iniciar sesión (${metrics.dueCount})'
                                : 'Abrir sesión',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (metrics.subjectBreakdown.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Mapa de Materias', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final sub in metrics.subjectBreakdown)
                    Card(
                      child: ListTile(
                        title: Text(formatSubjectLabel(sub.subjectArea)),
                        subtitle: Text(
                          '${sub.totalCards} tarjetas · Estabilidad media ${sub.avgStability.toStringAsFixed(1)} d',
                        ),
                        trailing: Text('${sub.dueCards} pendientes'),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KpiStrip extends StatelessWidget {
  const _KpiStrip({required this.metrics});
  final HomeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final cal = metrics.calibrationAccuracyC3 != null
        ? '${(metrics.calibrationAccuracyC3! * 100).round()}%'
        : '—';
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _MetricItem(value: '${metrics.dueCount}', label: 'Pendientes'),
            _MetricItem(value: '${metrics.streakDays} d', label: 'Racha'),
            _MetricItem(value: cal, label: 'Calibración'),
            _MetricItem(
              value: '${metrics.pendingHypercorrections}',
              label: 'Hipercorrec.',
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 2),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
