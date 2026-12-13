import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../../core/widgets/editorial_svg_accent.dart';
import '../../../core/widgets/subject_pill.dart';
import '../domain/study_models.dart';
import 'graphic_zoom_viewer.dart';
import 'math_markdown_text.dart';

class ConceptPromptCard extends StatelessWidget {
  const ConceptPromptCard({super.key, required this.card});

  final StudyCard card;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final frontUrl = card.effectiveFrontGraphicUrl;
    final textTheme = Theme.of(context).textTheme;

    return EditorialCard(
      radius: 24,
      floatingShadow: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -6,
            top: -8,
            child: EditorialSvgAccent(
              assetPath: 'assets/illustrations/starburst_4pt.svg',
              width: 18,
              height: 18,
              opacity: 0.5,
              tint: k.isDark ? k.inkMuted : null,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 22),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SubjectPill(subjectArea: card.subjectArea),
                    Container(width: 1, height: 11, color: k.borderStrong),
                    Text(
                      humanArchetypeLabel(card.archetype).toUpperCase(),
                      style: AppTheme.labelMeta(context, color: k.inkSecondary),
                    ),
                    Text('·', style: AppTheme.labelMeta(context, color: k.inkMuted)),
                    Text(
                      card.language.toUpperCase(),
                      style: AppTheme.microMeta(context, color: k.inkMuted),
                    ),
                  ],
                ),
              ),
              if (card.notebookTitle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  card.notebookTitle.toUpperCase(),
                  style: AppTheme.microMeta(context, color: k.inkMuted),
                ),
              ],
              const SizedBox(height: 12),
              Text(card.title, style: textTheme.headlineLarge),
              Container(
                height: 2,
                width: 56,
                margin: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: k.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              MathMarkdownText(card.promptLatex),
              if (frontUrl != null && frontUrl.isNotEmpty) ...[
                const SizedBox(height: 18),
                GraphicZoomViewer(
                  graphicUrl: frontUrl,
                  engineLabel: card.graphicEngine,
                  caption: 'Configuración Inicial',
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
