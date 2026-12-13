import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../../core/widgets/editorial_svg_accent.dart';
import '../../../core/widgets/subject_pill.dart';
import '../../session/domain/study_models.dart';
import '../../session/presentation/math_markdown_text.dart';

class HomeHeroConceptCard extends StatelessWidget {
  const HomeHeroConceptCard({
    super.key,
    required this.nextCard,
    required this.dueCount,
    required this.backlogCount,
  });

  final StudyCard? nextCard;
  final int dueCount;
  final int backlogCount;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    if (nextCard == null || dueCount == 0) {
      return EditorialCard(
        radius: 28,
        padding: const EdgeInsets.all(28),
        backgroundColor: k.surfaceRaised,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('COLA FSRS AL DÍA', style: AppTheme.labelMeta(context, color: k.success)),
                  const SizedBox(height: 10),
                  Text('Sin tarjetas vencidas ahora', style: textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    backlogCount > 0
                        ? '$backlogCount conceptos en reserva para la dosificación diaria.'
                        : 'Puedes explorar demostraciones y diagramas en tu biblioteca o ajustar el servidor.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: () => context.go('/library'),
                        icon: const Icon(Icons.collections_bookmark_outlined, size: 18),
                        label: const Text('Explorar biblioteca'),
                      ),
                      OutlinedButton(
                        onPressed: () => context.go('/session'),
                        child: const Text('Revisar cola'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (MediaQuery.sizeOf(context).width >= 600) ...[
              const SizedBox(width: 20),
              const EditorialSvgAccent(
                assetPath: 'assets/illustrations/empty_desk_sketch.svg',
                width: 170,
                height: 130,
              ),
            ],
          ],
        ),
      );
    }

    final card = nextCard!;
    return EditorialCard(
      radius: 28,
      padding: const EdgeInsets.all(28),
      floatingShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('PRÓXIMO CONCEPTO EN COLA', style: AppTheme.labelMeta(context, color: k.accentInk)),
              Text(
                humanArchetypeLabel(card.archetype),
                style: AppTheme.labelMeta(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              SubjectPill(subjectArea: card.subjectArea),
              if (card.notebookTitle.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: k.surfaceSunken,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(card.notebookTitle, style: AppTheme.microMeta(context)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(card.title, style: textTheme.headlineMedium),
          const SizedBox(height: 10),
          MathMarkdownText(card.promptLatex),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => context.go('/session', extra: card.id),
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                label: const Text('Iniciar sesión de consolidación'),
              ),
              if (MediaQuery.sizeOf(context).width >= 560)
                const EditorialSvgAccent(
                  assetPath: 'assets/illustrations/hand_arrow_curve.svg',
                  width: 36,
                  height: 28,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
