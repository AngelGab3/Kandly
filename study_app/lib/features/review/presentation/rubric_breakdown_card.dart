import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_surface_card.dart';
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

    final isSelfReviewChecklist =
        evaluation.propositionResults.isEmpty &&
        card.atomicRubric.propositions.isNotEmpty;

    return KandlySurfaceCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isSelfReviewChecklist
                ? 'Puntos clave para autoevaluarte'
                : 'Qué cubriste',
            style: textTheme.titleMedium?.copyWith(color: k.inkPrimary),
          ),
          const SizedBox(height: 8),
          MathMarkdownText(
            evaluation.feedback,
            textStyle: textTheme.bodyMedium?.copyWith(color: k.inkSecondary),
          ),
          if (evaluation.propositionResults.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (var i = 0; i < evaluation.propositionResults.length; i++) ...[
              _PropositionRow(
                result: evaluation.propositionResults[i],
                statement: stmtById[evaluation.propositionResults[i].id],
              ),
              if (i < evaluation.propositionResults.length - 1)
                Divider(height: 20, color: k.borderSubtle),
            ],
          ] else if (isSelfReviewChecklist) ...[
            const SizedBox(height: 14),
            for (var i = 0; i < card.atomicRubric.propositions.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      card.atomicRubric.propositions[i].required
                          ? CupertinoIcons.checkmark_alt_circle
                          : CupertinoIcons.circle,
                      color: k.accentInk,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MathMarkdownText(
                      card.atomicRubric.propositions[i].statement,
                      textStyle: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: k.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (i < card.atomicRubric.propositions.length - 1)
                Divider(height: 20, color: k.borderSubtle),
            ],
          ],
          if (evaluation.detectedErrors.isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(height: 1, color: k.borderSubtle),
            const SizedBox(height: 14),
            Text(
              'Puntos a corregir',
              style: textTheme.titleSmall?.copyWith(color: k.danger),
            ),
            const SizedBox(height: 8),
            for (final err in evaluation.detectedErrors)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        CupertinoIcons.exclamationmark_circle,
                        size: 16,
                        color: k.danger,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MathMarkdownText(
                        err,
                        textStyle: textTheme.bodyMedium?.copyWith(
                          color: k.inkPrimary,
                        ),
                      ),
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

class _PropositionRow extends StatelessWidget {
  const _PropositionRow({
    required this.result,
    this.statement,
  });

  final PropositionResult result;
  final String? statement;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: _StatusIcon(status: result.status),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (statement != null && statement!.isNotEmpty)
                MathMarkdownText(
                  statement!,
                  textStyle: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: k.inkPrimary,
                  ),
                ),
              if (result.note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: MathMarkdownText(
                    result.note,
                    textStyle: textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ],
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
      'covered' => Icon(
          CupertinoIcons.checkmark_circle_fill,
          color: k.success,
          size: 18,
        ),
      'partial' => Icon(
          CupertinoIcons.clock_fill,
          color: k.warning,
          size: 18,
        ),
      _ => Icon(
          CupertinoIcons.xmark_circle,
          color: k.danger,
          size: 18,
        ),
    };
  }
}
