import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';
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
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final stmtById = {
      for (final p in card.atomicRubric.propositions) p.id: p.statement,
    };

    return EditorialCard(
      radius: 22,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DESGLOSE DE RÚBRICA ATÓMICA',
            style: AppTheme.labelMeta(context, color: k.secondary),
          ),
          const SizedBox(height: 10),
          MathMarkdownText(evaluation.feedback),
          if (evaluation.propositionResults.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final pr in evaluation.propositionResults)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatusIcon(status: pr.status),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (stmtById.containsKey(pr.id))
                            MathMarkdownText(
                              stmtById[pr.id]!,
                              textStyle: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: k.inkPrimary,
                              ),
                            ),
                          if (pr.note.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(pr.note, style: textTheme.bodySmall),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (evaluation.detectedErrors.isNotEmpty) ...[
            Divider(height: 22, color: k.borderSubtle),
            Text(
              'IMPRECISIONES DETECTADAS',
              style: AppTheme.microMeta(context, color: k.danger),
            ),
            const SizedBox(height: 8),
            for (final err in evaluation.detectedErrors)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, size: 16, color: k.danger),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(err, style: textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return switch (status) {
      'covered' => Icon(Icons.check_circle_rounded, color: k.success, size: 18),
      'partial' => Icon(Icons.timelapse_rounded, color: k.warning, size: 18),
      _ => Icon(Icons.cancel_outlined, color: k.danger, size: 18),
    };
  }
}
