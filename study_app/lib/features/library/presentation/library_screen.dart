import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/editorial_svg_accent.dart';
import '../../../core/widgets/subject_pill.dart';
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

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.library,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1020),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ARCHIVO DISCIPLINAR', style: AppTheme.labelMeta(context, color: k.accentInk)),
                      const SizedBox(height: 6),
                      Text('Biblioteca de Conceptos', style: textTheme.headlineLarge),
                      const SizedBox(height: 14),
                      TextField(
                        onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search_rounded),
                          hintText: 'Buscar concepto, fórmula o cuaderno...',
                        ),
                      ),
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                  child: Row(
                    children: [
                      for (final (key, label) in const [
                        ('all', 'Todas'),
                        ('physics', 'Física'),
                        ('mathematics', 'Matemáticas'),
                        ('computer_science', 'Computación'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(label),
                            selected: _subjectFilter == key,
                            selectedColor: k.surfaceTinted,
                            onSelected: (_) => setState(() => _subjectFilter = key),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: cardsAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Error al cargar conceptos: $e')),
                    data: (res) {
                      final filtered = res.cards.where((c) {
                        if (_subjectFilter != 'all' && c.subjectArea != _subjectFilter) return false;
                        if (_query.isEmpty) return true;
                        return c.title.toLowerCase().contains(_query) ||
                            c.notebookTitle.toLowerCase().contains(_query) ||
                            c.promptLatex.toLowerCase().contains(_query);
                      }).toList();

                      if (filtered.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const EditorialSvgAccent(
                                assetPath: 'assets/illustrations/empty_desk_sketch.svg',
                                width: 150,
                                height: 110,
                              ),
                              const SizedBox(height: 12),
                              Text('Sin conceptos coincidentes.', style: textTheme.bodyMedium),
                            ],
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (ctx, i) {
                          final card = filtered[i];
                          return EditorialCard(
                            radius: 22,
                            padding: const EdgeInsets.all(18),
                            onTap: () => showLibraryCardSheet(context, card),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    SubjectPill(subjectArea: card.subjectArea, compact: true),
                                    const SizedBox(width: 8),
                                    Text('·', style: AppTheme.microMeta(context)),
                                    const SizedBox(width: 8),
                                    Text(humanArchetypeLabel(card.archetype).toUpperCase(), style: AppTheme.microMeta(context)),
                                    const Spacer(),
                                    if (card.effectiveBackGraphicUrl != null)
                                      Icon(Icons.auto_graph_rounded, size: 17, color: k.accentInk),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(card.title, style: textTheme.titleLarge),
                                const SizedBox(height: 6),
                                Text(
                                  'Reps: ${card.reps}  ·  Próximo: ${formatDueShort(card.due)}',
                                  style: AppTheme.labelMeta(context),
                                ),
                              ],
                            ),
                          );
                        },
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
