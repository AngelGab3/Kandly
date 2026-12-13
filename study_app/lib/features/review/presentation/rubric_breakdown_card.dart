import 'package:flutter/material.dart';

import '../../session/domain/study_models.dart';
import '../../session/presentation/math_markdown_text.dart';

class RubricBreakdownCard extends StatelessWidget {
  const RubricBreakdownCard({
    super.key,
    required this.evaluation,
    required this.card,
  });

  final EvaluationResult evaluation;
  final StudyCard card;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stmtById = {
      for (final p in card.atomicRubric.propositions) p.id: p.statement,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Desglose de Rúbrica Atómica',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 10),
            MathMarkdownText(evaluation.feedback),
            if (evaluation.propositionResults.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final pr in evaluation.propositionResults) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StatusIcon(status: pr.status),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (stmtById.containsKey(pr.id))
                              MathMarkdownText(
                                stmtById[pr.id]!,
                                textStyle: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (pr.note.isNotEmpty)
                              Text(pr.note, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            if (evaluation.detectedErrors.isNotEmpty) ...[
              const Divider(height: 20),
              Text(
                'Imprecisiones detectadas',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              for (final err in evaluation.detectedErrors)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 16,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: Text(err, style: theme.textTheme.bodySmall)),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return switch (status) {
      'covered' => const Icon(Icons.check_circle, color: Color(0xFF237052), size: 18),
      'partial' => Icon(Icons.timelapse, color: theme.colorScheme.primary, size: 18),
      _ => Icon(Icons.cancel_outlined, color: theme.colorScheme.error, size: 18),
    };
  }
}
