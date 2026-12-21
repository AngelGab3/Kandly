import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_stationery_decor.dart';
import '../../../core/widgets/user_tag_dialog.dart';
import '../../session/domain/study_models.dart';

/// Cozy horizontal carousel of pending flashcards on "Hoy" with soft pastel
/// header bands and rounded pill badges.
class HomeDueCarousel extends ConsumerWidget {
  const HomeDueCarousel({
    super.key,
    required this.cards,
  });

  final List<StudyCard> cards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final userTags = ref.watch(userTagsProvider);

    if (cards.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KandlySectionHeader(
          title: 'Pendientes (${cards.length})',
          actionLabel: 'Ver todas',
          onAction: () => context.go('/library'),
        ),
        SizedBox(
          height: 228,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, idx) {
              final card = cards[idx];
              final tagInfo = resolveUserTagDisplay(
                card.subjectArea,
                userTags,
                theme: k,
              );
              final isPriority = card.lapses > 0;
              final headerWash = isPriority
                  ? k.dangerSoft
                  : k.surfaceSecondary.withValues(
                      alpha: k.isDark ? 0.75 : 0.7,
                    );
              final cleanPrompt = card.promptLatex
                  .replaceAll(r'$$', '')
                  .replaceAll(r'$', '')
                  .replaceAll('\n', ' ')
                  .trim();

              return Container(
                width: 288,
                decoration: BoxDecoration(
                  color: k.surfaceRaised,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isPriority
                        ? k.danger.withValues(alpha: 0.36)
                        : k.borderSubtle,
                    width: 1.2,
                  ),
                  boxShadow: k.elevationSoft,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(23),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Soft pastel stationery header band
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        color: headerWash.withValues(
                          alpha: k.isDark ? 0.85 : 0.78,
                        ),
                        child: Row(
                          children: [
                            if (isPriority)
                              KandlyPillBadge(
                                icon: CupertinoIcons.exclamationmark_circle_fill,
                                label: 'Prioritaria',
                                backgroundColor: k.surfaceRaised.withValues(
                                  alpha: k.isDark ? 0.55 : 0.92,
                                ),
                                foregroundColor: k.danger,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                fontSize: 11.5,
                              )
                            else
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.bookmark,
                                    size: 13,
                                    color: k.accentInk,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Para hoy',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: k.accentInk,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            const Spacer(),
                            if (tagInfo.label.isNotEmpty)
                              Flexible(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: tagInfo.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        tagInfo.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: k.inkPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (card.notebookTitle.isNotEmpty)
                              Flexible(
                                child: Text(
                                  card.notebookTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: k.inkSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Card body
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Expanded(
                                child: Text(
                                  cleanPrompt.isNotEmpty
                                      ? cleanPrompt
                                      : humanArchetypeLabel(card.archetype),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: k.inkSecondary,
                                    height: 1.38,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      card.notebookTitle.isNotEmpty
                                          ? card.notebookTitle
                                          : '${card.reps} repaso(s)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: k.inkMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.tonalIcon(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      context.go('/session', extra: card.id);
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: k.accentSoft,
                                      foregroundColor: k.accentInk,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 13,
                                        vertical: 8,
                                      ),
                                      minimumSize: const Size(0, 38),
                                      shape: const StadiumBorder(),
                                      textStyle: const TextStyle(
                                        fontFamily: AppTheme.fontDisplay,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    icon: const Icon(
                                      CupertinoIcons.play_fill,
                                      size: 12,
                                    ),
                                    label: const Text('Repasar'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
