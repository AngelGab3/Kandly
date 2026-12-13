import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../session/domain/study_models.dart';
import '../../session/presentation/concept_prompt_card.dart';
import '../../session/presentation/graphic_zoom_viewer.dart';
import '../../session/presentation/math_markdown_text.dart';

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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/'),
        ),
        title: const Text('Biblioteca de Conceptos'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Buscar concepto, fórmula o cuaderno...',
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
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
                      onSelected: (_) => setState(() => _subjectFilter = key),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: cardsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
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
                    child: Text(
                      'Sin conceptos coincidentes.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final card = filtered[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(card.title),
                        subtitle: Text(
                          '${formatSubjectLabel(card.subjectArea)} · ${formatArchetypeBadge(card.archetype)} · reps=${card.reps}',
                        ),
                        trailing: card.effectiveBackGraphicUrl != null
                            ? const Icon(Icons.auto_graph_outlined)
                            : null,
                        onTap: () => _showDetailSheet(context, card),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showDetailSheet(BuildContext context, StudyCard card) {
    final backUrl = card.effectiveBackGraphicUrl;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(20),
          children: [
            Text(card.title, style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: 12),
            MathMarkdownText(card.promptLatex),
            const Divider(height: 24),
            MathMarkdownText(card.formalSynthesisLatex),
            if (backUrl != null && backUrl.isNotEmpty) ...[
              const SizedBox(height: 16),
              GraphicZoomViewer(
                graphicUrl: backUrl,
                engineLabel: card.graphicEngine,
                caption: 'Diagrama de Síntesis',
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.go('/session', extra: card.id);
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Repasar este concepto ahora'),
            ),
          ],
        ),
      ),
    );
  }
}
