import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/editorial_card.dart';

class FsrsRatingBar extends StatelessWidget {
  const FsrsRatingBar({
    super.key,
    required this.suggestedRating,
    required this.selectedRating,
    required this.hasLastCard,
    this.nextDue,
    this.queuedOffline = false,
    required this.onRate,
    required this.onNext,
  });

  final int suggestedRating;
  final int? selectedRating;
  final bool hasLastCard;
  final String? nextDue;
  final bool queuedOffline;
  final ValueChanged<int> onRate;
  final VoidCallback onNext;

  static const _buttons = <(int, String)>[
    (1, 'Again'),
    (2, 'Hard'),
    (3, 'Good'),
    (4, 'Easy'),
  ];

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final activeRating = selectedRating ?? suggestedRating;

    return EditorialCard(
      radius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'CALIBRACIÓN FSRS',
                style: AppTheme.labelMeta(context, color: k.secondary),
              ),
              if (queuedOffline)
                Text(
                  'EN COLA OFFLINE',
                  style: AppTheme.microMeta(context, color: k.warning),
                )
              else if (nextDue != null && nextDue!.isNotEmpty)
                Text(
                  'Próximo: ${formatDueShort(nextDue)}',
                  style: AppTheme.labelMeta(context),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (rating, label) in _buttons)
                Semantics(
                  button: true,
                  selected: activeRating == rating,
                  label: 'Calificar FSRS $label',
                  child: ChoiceChip(
                    label: Text(
                      rating == suggestedRating ? '$label · Sugerida' : label,
                    ),
                    selected: activeRating == rating,
                    selectedColor: k.surfaceTinted,
                    side: BorderSide(
                      color: activeRating == rating ? k.accent : k.borderSubtle,
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      onRate(rating);
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onNext,
            icon: Icon(
              hasLastCard ? Icons.flag_outlined : Icons.arrow_forward_rounded,
            ),
            label: Text(
              hasLastCard ? 'Finalizar sesión' : 'Siguiente concepto',
            ),
          ),
        ],
      ),
    );
  }
}
