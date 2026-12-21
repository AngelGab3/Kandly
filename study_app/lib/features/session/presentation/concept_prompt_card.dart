import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../../core/widgets/subject_dot.dart';
import '../domain/study_models.dart';
import 'graphic_zoom_viewer.dart';
import 'math_markdown_text.dart';

class ConceptPromptCard extends StatelessWidget {
  const ConceptPromptCard({
    super.key,
    required this.card,
    this.compact = false,
  });

  final StudyCard card;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final frontUrl = card.effectiveFrontGraphicUrl;
    final textTheme = Theme.of(context).textTheme;

    return KandlySurfaceCard(
      elevated: !compact,
      padding: EdgeInsets.all(compact ? 18 : 26),
      washiColor: compact ? null : k.accentSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SubjectDot(subjectArea: card.subjectArea),
          const SizedBox(height: 10),
          if (card.title.contains(r'$') ||
              card.title.contains(r'\(') ||
              card.title.contains('**'))
            MathMarkdownText(
              card.title,
              textStyle: compact
                  ? textTheme.headlineLarge?.copyWith(fontSize: 23)
                  : textTheme.headlineLarge,
            )
          else
            Text(
              card.title,
              style: compact
                  ? textTheme.headlineLarge?.copyWith(fontSize: 23)
                  : textTheme.headlineLarge,
            ),
          const SizedBox(height: 12),
          MathMarkdownText(
            card.promptLatex,
            textStyle: compact
                ? textTheme.bodyMedium?.copyWith(
                    color: k.inkPrimary,
                    fontSize: 15.5,
                    height: 1.5,
                  )
                : textTheme.bodyLarge,
          ),
          if (frontUrl != null && frontUrl.isNotEmpty) ...[
            const SizedBox(height: 18),
            GraphicZoomViewer(
              graphicUrl: frontUrl,
              engineLabel: card.graphicEngine,
              caption: 'Diagrama del concepto',
              maxHeight: compact ? 210 : 260,
            ),
          ],
        ],
      ),
    );
  }
}
