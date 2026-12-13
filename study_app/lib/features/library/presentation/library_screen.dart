import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/subject_dot.dart';
import 'library_card_sheet.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _query = '';
  String _subjectFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final cardsAsync = ref.watch(libraryCardsProvider);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 680;
    final hPad = compact ? 16.0 : 40.0;

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.library,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(hPad, compact ? 16 : 32, hPad, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Biblioteca', style: textTheme.displayLarge),
                      const SizedBox(height: 16),
                      TextField(
                        onChanged: (v) =>
                            setState(() => _query = v.trim().toLowerCase()),
                        style: textTheme.bodyLarge,
                        decoration: InputDecoration(
                          prefixIcon: Icon(
                            CupertinoIcons.search,
                            size: 18,
                            color: k.inkMuted,
                          ),
                          hintText: 'Buscar concepto, fórmula o cuaderno...',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 4),
                    children: [
                      for (final (key, label) in const [
                        ('all', 'Todas'),
                        ('physics', 'Física'),
                        ('mathematics', 'Matemáticas'),
                        ('computer_science', 'Computación'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _SubjectFilterPill(
                            subjectKey: key,
                            label: label,
                            selected: _subjectFilter == key,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _subjectFilter = key);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: cardsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(
                      child: Text(
                        'Error al cargar conceptos: $e',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                    data: (res) {
                      final filtered = res.cards.where((c) {
                        if (_subjectFilter != 'all' &&
                            c.subjectArea != _subjectFilter) {
                          return false;
                        }
                        if (_query.isEmpty) return true;
                        return c.title.toLowerCase().contains(_query) ||
                            c.notebookTitle.toLowerCase().contains(_query) ||
                            c.promptLatex.toLowerCase().contains(_query);
                      }).toList();

                      if (filtered.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.search,
                                  size: 32,
                                  color: k.inkMuted,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Sin conceptos coincidentes.',
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 28),
                        child: KandlyGroupedList(
                          children: [
                            for (final card in filtered)
                              KandlyGroupedRow(
                                onTap: () => showLibraryCardSheet(context, card),
                                leading: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color:
                                        k.subject.forArea(card.subjectArea).dot,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                title: Text(
                                  card.title,
                                  style: textTheme.titleMedium,
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 2,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        humanSubjectLabel(card.subjectArea),
                                        style: textTheme.bodySmall,
                                      ),
                                      Text('·', style: textTheme.bodySmall),
                                      Text(
                                        humanArchetypeLabel(card.archetype),
                                        style: textTheme.bodySmall,
                                      ),
                                      Text('·', style: textTheme.bodySmall),
                                      Text(
                                        '${card.reps} repasos · Próximo: ${formatDueShort(card.due)}',
                                        style: textTheme.bodySmall?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (card.effectiveBackGraphicUrl != null ||
                                        card.effectiveFrontGraphicUrl != null)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8),
                                        child: Icon(
                                          CupertinoIcons.chart_bar_square,
                                          size: 17,
                                          color: k.inkMuted,
                                        ),
                                      ),
                                    Icon(
                                      CupertinoIcons.chevron_right,
                                      size: 16,
                                      color: k.inkMuted,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectFilterPill extends StatelessWidget {
  const _SubjectFilterPill({
    required this.subjectKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String subjectKey;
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
      label: 'Filtrar por $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? k.accentSoft : k.surfaceRaised,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? k.accent : k.borderSubtle,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: subjectKey == 'all'
              ? Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    color: selected ? k.accentInk : k.inkSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                )
              : SubjectDot(
                  subjectArea: subjectKey,
                  textStyle: textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    color: selected ? k.accentInk : k.inkSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
        ),
      ),
    );
  }
}
