import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';

/// Docked rating bar inside the pinned bottom glass bar for Step 4.
/// Uses plain Spanish labels ("Otra vez", "Difícil", "Bien", "Fácil").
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

  static const _ratings = [1, 2, 3, 4];

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final activeRating = selectedRating ?? suggestedRating;
    final isRegular = MediaQuery.sizeOf(context).width >= 900;

    final nextStatusText = queuedOffline
        ? 'Guardado sin conexión'
        : (nextDue != null && nextDue!.isNotEmpty)
            ? 'Próximo: ${formatDueShort(nextDue)}'
            : null;

    final chips = Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final rating in _ratings)
          _RatingPill(
            label: rating == suggestedRating
                ? '${humanRatingLabel(rating)} · Sugerida'
                : humanRatingLabel(rating),
            selected: activeRating == rating,
            onTap: () {
              HapticFeedback.selectionClick();
              onRate(rating);
            },
          ),
      ],
    );

    final nextButton = FilledButton(
      onPressed: () {
        HapticFeedback.lightImpact();
        onNext();
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(hasLastCard ? 'Finalizar sesión' : 'Siguiente'),
          const SizedBox(width: 6),
          Icon(
            hasLastCard
                ? CupertinoIcons.checkmark
                : CupertinoIcons.chevron_right,
            size: 16,
          ),
        ],
      ),
    );

    if (isRegular) {
      return Row(
        children: [
          Text(
            '¿Cómo te fue?',
            style: textTheme.bodyMedium?.copyWith(
              color: k.inkSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  chips,
                  if (nextStatusText != null) ...[
                    const SizedBox(width: 14),
                    Text(
                      nextStatusText,
                      style: textTheme.bodySmall?.copyWith(
                        color: queuedOffline ? k.warning : k.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          nextButton,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: chips,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                nextStatusText ?? '¿Cómo te fue?',
                style: textTheme.bodySmall?.copyWith(
                  color: queuedOffline ? k.warning : k.inkMuted,
                ),
              ),
            ),
            const SizedBox(width: 12),
            nextButton,
          ],
        ),
      ],
    );
  }
}

class _RatingPill extends StatelessWidget {
  const _RatingPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Calificar repaso: $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? k.accentSoft : k.surfaceRaised,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? k.accent : k.borderSubtle,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              color: selected ? k.accentInk : k.inkPrimary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
