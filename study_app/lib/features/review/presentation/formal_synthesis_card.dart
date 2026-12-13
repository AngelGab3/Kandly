import 'package:flutter/material.dart';

import '../../session/domain/study_models.dart';
import '../../session/presentation/graphic_zoom_viewer.dart';
import '../../session/presentation/math_markdown_text.dart';

class FormalSynthesisCard extends StatelessWidget {
  const FormalSynthesisCard({
    super.key,
    required this.card,
    this.synthesisOverride,
  });

  final StudyCard card;
  final String? synthesisOverride;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formalText = synthesisOverride ?? card.formalSynthesisLatex;
    final backGraphic = card.effectiveBackGraphicUrl;

    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_stories_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Síntesis Formal',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            MathMarkdownText(formalText),
            if (backGraphic != null && backGraphic.isNotEmpty) ...[
              const SizedBox(height: 14),
              GraphicZoomViewer(
                graphicUrl: backGraphic,
                engineLabel: card.graphicEngine,
                caption: 'Diagrama de Síntesis',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
