import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/subject_dot.dart';
import '../../session/domain/study_models.dart';

class HomeSubjectsList extends StatelessWidget {
  const HomeSubjectsList({
    super.key,
    required this.breakdown,
  });

  final List<SubjectMastery> breakdown;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KandlySectionHeader(
          title: 'Materias',
          actionLabel: 'Ver biblioteca',
          onAction: () => context.go('/library'),
        ),
        if (breakdown.isEmpty)
          KandlyGroupedList(
            children: [
              KandlyGroupedRow(
                leading: null,
                title: Text(
                  'Aún no hay conceptos organizados por materia.',
                  style: textTheme.bodyMedium,
                ),
              ),
            ],
          )
        else
          KandlyGroupedList(
            children: [
              for (final item in breakdown)
                KandlyGroupedRow(
                  onTap: () => context.go('/library'),
                  leading: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: k.subject.forArea(item.subjectArea).dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: SubjectDot(
                    subjectArea: item.subjectArea,
                    dotSize: 0,
                    textStyle: textTheme.bodyLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: k.inkPrimary,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${item.dueCards} hoy · ${item.totalCards} total',
                        style: textTheme.bodySmall?.copyWith(
                          color: k.inkMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _ProgressMiniBar(
                        ratio: item.totalCards == 0
                            ? 0.0
                            : ((item.totalCards - item.dueCards) /
                                    item.totalCards)
                                .clamp(0.12, 1.0),
                        color: k.subject.forArea(item.subjectArea).dot,
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _ProgressMiniBar extends StatelessWidget {
  const _ProgressMiniBar({
    required this.ratio,
    required this.color,
  });

  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Container(
      width: 56,
      height: 5,
      decoration: BoxDecoration(
        color: k.surfaceSunken,
        borderRadius: BorderRadius.circular(999),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: ratio.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}
