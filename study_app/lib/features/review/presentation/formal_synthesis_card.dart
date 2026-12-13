import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';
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
    final k = context.kandly;
    final formalText = synthesisOverride ?? card.formalSynthesisLatex;
    final backGraphic = card.effectiveBackGraphicUrl;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final content = EditorialCard(
      radius: 24,
      padding: const EdgeInsets.all(22),
      backgroundColor: k.accentSoft,
      borderColor: k.accent.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_stories_outlined, size: 18, color: k.accentInk),
              const SizedBox(width: 8),
              Text(
                'SÍNTESIS FORMAL',
                style: AppTheme.labelMeta(context, color: k.accentInk),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: k.accent.withValues(alpha: 0.25)),
          const SizedBox(height: 12),
          MathMarkdownText(formalText),
          if (backGraphic != null && backGraphic.isNotEmpty) ...[
            const SizedBox(height: 16),
            GraphicZoomViewer(
              graphicUrl: backGraphic,
              engineLabel: card.graphicEngine,
              caption: 'Diagrama de Síntesis',
            ),
          ],
        ],
      ),
    );

    if (reduceMotion) return content;
    return content
        .animate()
        .fadeIn(duration: 260.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.04, end: 0, duration: 260.ms, curve: Curves.easeOutCubic);
  }
}
