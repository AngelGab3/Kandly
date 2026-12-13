import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/subject_pill.dart';
import '../../session/domain/study_models.dart';
import '../../session/presentation/graphic_zoom_viewer.dart';
import '../../session/presentation/math_markdown_text.dart';

void showLibraryCardSheet(BuildContext context, StudyCard card) {
  final k = context.kandly;
  final backUrl = card.effectiveBackGraphicUrl;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: k.surfaceRaised,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      builder: (_, ctrl) => ListView(
        controller: ctrl,
        padding: const EdgeInsets.all(24),
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SubjectPill(subjectArea: card.subjectArea),
              Container(width: 1, height: 11, color: k.borderStrong),
              Text(
                humanArchetypeLabel(card.archetype).toUpperCase(),
                style: AppTheme.labelMeta(ctx, color: k.inkSecondary),
              ),
              Text('·', style: AppTheme.labelMeta(ctx, color: k.inkMuted)),
              Text('reps=${card.reps}', style: AppTheme.microMeta(ctx, color: k.inkMuted)),
            ],
          ),
          const SizedBox(height: 14),
          Text(card.title, style: Theme.of(ctx).textTheme.headlineMedium),
          const SizedBox(height: 12),
          MathMarkdownText(card.promptLatex),
          const SizedBox(height: 16),
          Divider(color: k.borderSubtle),
          const SizedBox(height: 14),
          Text('SÍNTESIS FORMAL', style: AppTheme.labelMeta(ctx, color: k.accentInk)),
          const SizedBox(height: 8),
          MathMarkdownText(card.formalSynthesisLatex),
          if (backUrl != null && backUrl.isNotEmpty) ...[
            const SizedBox(height: 18),
            GraphicZoomViewer(
              graphicUrl: backUrl,
              engineLabel: card.graphicEngine,
              caption: 'Diagrama de Síntesis',
            ),
          ],
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.go('/session', extra: card.id);
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Repasar este concepto ahora'),
          ),
        ],
      ),
    ),
  );
}
