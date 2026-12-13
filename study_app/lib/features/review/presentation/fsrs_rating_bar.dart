import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final theme = Theme.of(context);
    final activeRating = selectedRating ?? suggestedRating;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Calibración FSRS',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const Spacer(),
                if (queuedOffline)
                  Text(
                    'En cola offline',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  )
                else if (nextDue != null && nextDue!.isNotEmpty)
                  Text(
                    'Próximo repaso: ${_shortDue(nextDue!)}',
                    style: theme.textTheme.labelSmall,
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
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        onRate(rating);
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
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
      ),
    );
  }

  String _shortDue(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    final local = dt.toLocal();
    final diff = local.difference(DateTime.now());
    if (diff.inMinutes.abs() < 60) {
      return 'en ${diff.inMinutes.clamp(1, 59)} min';
    }
    if (diff.inHours < 24) {
      return 'en ${diff.inHours} h';
    }
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }
}
