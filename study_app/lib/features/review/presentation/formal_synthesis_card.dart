import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../notebooks/domain/notebook_models.dart';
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
    final textTheme = Theme.of(context).textTheme;
    final formalText = synthesisOverride ?? card.formalSynthesisLatex;
    final backGraphic = card.effectiveBackGraphicUrl;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final content = KandlySurfaceCard(
      padding: const EdgeInsets.all(22),
      backgroundColor: k.accentSoft,
      borderColor: k.accent.withValues(alpha: 0.24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.book, size: 18, color: k.accentInk),
              const SizedBox(width: 8),
              Text(
                'Síntesis formal',
                style: textTheme.titleMedium?.copyWith(color: k.accentInk),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: k.accent.withValues(alpha: 0.20)),
          const SizedBox(height: 12),
          SynthesisWithSupportNote(formalText),
          if (backGraphic != null && backGraphic.isNotEmpty) ...[
            const SizedBox(height: 16),
            GraphicZoomViewer(
              graphicUrl: backGraphic,
              engineLabel: card.graphicEngine,
              caption: 'Diagrama de síntesis',
            ),
          ],
          if (card.notebookId != null && card.notebookId!.isNotEmpty) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () {
                HapticFeedback.selectionClick();
                final pageIdx = card.pageIndex ?? 0;
                final bbox = card.anchorBbox != null
                    ? '&bbox=${AnchorBBox.fromJson(card.anchorBbox!).toQueryParam()}'
                    : '';
                context.go('/notebooks/${card.notebookId}?page=$pageIdx$bbox');
              },
              icon: const Icon(CupertinoIcons.doc_richtext, size: 15),
              label: const Text('Abrir en mi cuaderno'),
            ),
          ],
        ],
      ),
    );

    if (reduceMotion) return content;
    return content
        .animate()
        .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
        .slideY(
          begin: 0.03,
          end: 0,
          duration: 220.ms,
          curve: Curves.easeOutCubic,
        );
  }
}
