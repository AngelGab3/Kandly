import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/user_tag_dialog.dart';
import '../../session/domain/study_models.dart';

/// Horizontal scrollable carousel of individual pending flashcards on "Hoy".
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
          height: 224,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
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
              final cleanPrompt = card.promptLatex
                  .replaceAll(r'$$', '')
                  .replaceAll(r'$', '')
                  .replaceAll('\n', ' ')
                  .trim();

              return Container(
                width: 286,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: k.surfaceRaised,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isPriority
                        ? k.danger.withValues(alpha: 0.38)
                        : k.borderSubtle,
                  ),
                  boxShadow: k.elevationCard,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isPriority ? k.dangerSoft : k.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isPriority
                                    ? CupertinoIcons.exclamationmark_circle_fill
                                    : CupertinoIcons.sparkles,
                                size: 12,
                                color: isPriority ? k.danger : k.accentInk,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isPriority ? 'Prioritaria' : 'Para hoy',
                                style: textTheme.labelSmall?.copyWith(
                                  color: isPriority ? k.danger : k.accentInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (tagInfo.label.isNotEmpty)
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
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
                                      color: k.inkSecondary,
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
                                color: k.inkMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      card.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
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
                    const SizedBox(height: 10),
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: const Size(0, 36),
                          ),
                          icon: const Icon(CupertinoIcons.play_fill, size: 13),
                          label: const Text('Repasar'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
