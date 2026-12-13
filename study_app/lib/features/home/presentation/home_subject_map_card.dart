import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../../core/widgets/subject_pill.dart';
import '../../session/domain/study_models.dart';

class HomeSubjectMapCard extends StatelessWidget {
  const HomeSubjectMapCard({
    super.key,
    required this.breakdown,
    required this.activeTotal,
  });

  final List<SubjectMastery> breakdown;
  final int activeTotal;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final total = breakdown.fold<int>(0, (acc, e) => acc + e.totalCards);

    return EditorialCard(
      radius: 24,
      onTap: () => context.go('/library'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text('MAPA DE MATERIAS', style: AppTheme.labelMeta(context)),
              Text('$activeTotal activas', style: AppTheme.labelMeta(context, color: k.accentInk)),
            ],
          ),
          const SizedBox(height: 14),
          if (breakdown.isEmpty || total == 0)
            Text(
              'Aún no hay conceptos clasificados por materia.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    for (final item in breakdown.where((s) => s.totalCards > 0))
                      Expanded(
                        flex: item.totalCards,
                        child: Container(
                          margin: const EdgeInsets.only(right: 2),
                          color: k.subject.forArea(item.subjectArea).dot,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            for (final item in breakdown)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SubjectPill(subjectArea: item.subjectArea, compact: true),
                    Text(
                      '${item.dueCards} hoy  ·  ${item.totalCards} total',
                      style: AppTheme.labelMeta(context),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              Flexible(
                child: Text(
                  'Abrir biblioteca completa',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: k.accentInk),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded, size: 16, color: k.accentInk),
            ],
          ),
        ],
      ),
    );
  }
}
