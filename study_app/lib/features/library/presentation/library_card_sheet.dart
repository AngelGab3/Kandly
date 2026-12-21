import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/subject_dot.dart';
import '../../notebooks/domain/notebook_models.dart';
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
    shape: const ContinuousRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
    ),
    builder: (ctx) {
      final textTheme = Theme.of(ctx).textTheme;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: k.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SubjectDot(subjectArea: card.subjectArea),
                Text('·', style: textTheme.bodySmall),
                Text(
                  humanArchetypeLabel(card.archetype),
                  style: textTheme.bodySmall?.copyWith(color: k.inkSecondary),
                ),
                Text('·', style: textTheme.bodySmall),
                Text(
                  '${card.reps} repasos',
                  style: textTheme.bodySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (card.title.contains(r'$') ||
                card.title.contains(r'\(') ||
                card.title.contains('**'))
              MathMarkdownText(card.title, textStyle: textTheme.headlineLarge)
            else
              Text(card.title, style: textTheme.headlineLarge),
            const SizedBox(height: 12),
            MathMarkdownText(card.promptLatex),
            const SizedBox(height: 18),
            Divider(color: k.borderSubtle),
            const SizedBox(height: 14),
            Text(
              'Síntesis formal',
              style: textTheme.titleMedium?.copyWith(color: k.accentInk),
            ),
            const SizedBox(height: 8),
            SynthesisWithSupportNote(card.formalSynthesisLatex),
            if (backUrl != null && backUrl.isNotEmpty) ...[
              const SizedBox(height: 18),
              GraphicZoomViewer(
                graphicUrl: backUrl,
                engineLabel: card.graphicEngine,
                caption: 'Diagrama de síntesis',
              ),
            ],
            const SizedBox(height: 24),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(ctx).pop();
                    context.go('/session', extra: card.id);
                  },
                  icon: const Icon(CupertinoIcons.play_fill, size: 16),
                  label: const Text('Repasar ahora'),
                ),
                if (card.notebookId != null && card.notebookId!.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(ctx).pop();
                      final pageIdx = card.pageIndex ?? 0;
                      final bbox = card.anchorBbox != null
                          ? '&bbox=${AnchorBBox.fromJson(card.anchorBbox!).toQueryParam()}'
                          : '';
                      context.go(
                        '/notebooks/${card.notebookId}?page=$pageIdx$bbox',
                      );
                    },
                    icon: const Icon(CupertinoIcons.doc_richtext, size: 16),
                    label: const Text('Abrir en mi cuaderno'),
                  ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
