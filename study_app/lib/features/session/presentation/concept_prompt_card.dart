import 'package:flutter/material.dart';

import '../domain/study_models.dart';
import 'graphic_zoom_viewer.dart';
import 'math_markdown_text.dart';

String formatArchetypeBadge(String archetype) {
  return switch (archetype) {
    'oral_synthesis' => 'Síntesis Oral',
    'hypothesis_breaker' => 'Ruptura de Hipótesis',
    'visual_prediction' => 'Predicción Visual',
    'semantic_bridge' => 'Puente Semántico',
    _ => archetype,
  };
}

String formatSubjectLabel(String subjectArea) {
  return switch (subjectArea) {
    'physics' => 'Física',
    'mathematics' => 'Matemáticas',
    'computer_science' => 'Computación',
    _ => 'Interdisciplinario',
  };
}

class ConceptPromptCard extends StatelessWidget {
  const ConceptPromptCard({
    super.key,
    required this.card,
  });

  final StudyCard card;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final frontUrl = card.effectiveFrontGraphicUrl;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(label: Text(formatSubjectLabel(card.subjectArea))),
                Chip(label: Text(formatArchetypeBadge(card.archetype))),
                Chip(label: Text(card.language.toUpperCase())),
                if (card.notebookTitle.isNotEmpty)
                  Text('· ${card.notebookTitle}', style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 12),
            Text(card.title, style: theme.textTheme.headlineSmall),
            Container(
              height: 2,
              width: 64,
              margin: const EdgeInsets.symmetric(vertical: 12),
              color: theme.colorScheme.primary,
            ),
            MathMarkdownText(card.promptLatex),
            if (frontUrl != null && frontUrl.isNotEmpty) ...[
              const SizedBox(height: 16),
              GraphicZoomViewer(
                graphicUrl: frontUrl,
                engineLabel: card.graphicEngine,
                caption: 'Configuración Inicial',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
