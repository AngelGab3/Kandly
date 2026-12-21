import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_tactile_button.dart';

/// Docked rating bar inside the pinned bottom glass bar for Step 4.
/// Uses soft semantic pastel pills ("Otra vez", "Difícil", "Bien", "Fácil").
class FsrsRatingBar extends StatelessWidget {
  const FsrsRatingBar({
    super.key,
    required this.suggestedRating,
    required this.selectedRating,
    required this.hasLastCard,
    this.nextDue,
    this.queuedOffline = false,
    this.isSelfReview = false,
    required this.onRate,
    required this.onNext,
  });

  final int suggestedRating;
  final int? selectedRating;
  final bool hasLastCard;
  final String? nextDue;
  final bool queuedOffline;
  final bool isSelfReview;
  final ValueChanged<int> onRate;
  final VoidCallback onNext;

  static const _ratings = [1, 2, 3, 4];

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final activeRating = isSelfReview
        ? selectedRating
        : (selectedRating ?? suggestedRating);
    final isRegular = MediaQuery.sizeOf(context).width >= 900;

    final nextStatusText = (isSelfReview && selectedRating == null)
        ? 'Elige cómo te fue'
        : queuedOffline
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
            rating: rating,
            label: (!isSelfReview && rating == suggestedRating)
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

    final nextButton = KandlyTactileButton(
      label: hasLastCard ? 'Finalizar sesión' : 'Siguiente',
      trailingIcon: hasLastCard
          ? CupertinoIcons.checkmark
          : CupertinoIcons.chevron_right,
      onPressed: (isSelfReview && selectedRating == null) ? null : onNext,
    );

    if (isRegular) {
      return Row(
        children: [
          Text(
            '¿Cómo te fue?',
            style: textTheme.titleSmall?.copyWith(color: k.inkPrimary),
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
    required this.rating,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final int rating;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final tint = switch (rating) {
      1 => k.dangerSoft,
      2 => k.butterTint,
      3 => k.mintTint,
      _ => k.skyTint,
    };
    final accent = switch (rating) {
      1 => k.danger,
      2 => k.warning,
      3 => k.success,
      _ => k.isDark ? const Color(0xFF9AC5FF) : const Color(0xFF3A6EC7),
    };

    return Semantics(
      button: true,
      selected: selected,
      label: 'Calificar repaso: $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? tint : k.surfaceRaised,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? accent : k.borderSubtle,
              width: selected ? 1.8 : 1.1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontDisplay,
              fontSize: 13.5,
              color: selected ? accent : k.inkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
