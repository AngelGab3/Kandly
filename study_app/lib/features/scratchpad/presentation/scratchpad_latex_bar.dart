import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../session/presentation/math_markdown_text.dart';

class ScratchpadLatexBar extends StatelessWidget {
  const ScratchpadLatexBar({
    super.key,
    required this.autoConvert,
    required this.stylusOnly,
    required this.hasStrokes,
    required this.recognizing,
    required this.lastConfidence,
    required this.errorMsg,
    required this.latexController,
    required this.onToggleAutoConvert,
    required this.onToggleStylusOnly,
    required this.onConvert,
    required this.onLatexEdited,
  });

  final bool autoConvert;
  final bool stylusOnly;
  final bool hasStrokes;
  final bool recognizing;
  final double? lastConfidence;
  final String? errorMsg;
  final TextEditingController latexController;
  final ValueChanged<bool> onToggleAutoConvert;
  final ValueChanged<bool> onToggleStylusOnly;
  final VoidCallback onConvert;
  final VoidCallback onLatexEdited;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final currentLatex = latexController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch.adaptive(value: autoConvert, onChanged: onToggleAutoConvert),
                Text('Auto-LaTeX', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Solo Pencil'),
                  selected: stylusOnly,
                  selectedColor: k.surfaceTinted,
                  onSelected: onToggleStylusOnly,
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: hasStrokes && !recognizing ? onConvert : null,
              icon: recognizing
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: k.onAccent),
                    )
                  : const Icon(Icons.auto_fix_high_rounded, size: 16),
              label: Text(recognizing ? 'Convirtiendo...' : 'Convertir a LaTeX'),
            ),
          ],
        ),
        if (errorMsg != null) ...[
          const SizedBox(height: 8),
          Text(errorMsg!, style: TextStyle(color: k.danger, fontSize: 12)),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: latexController,
          style: AppTheme.labelMeta(context, color: k.inkPrimary),
          onChanged: (_) => onLatexEdited(),
          decoration: InputDecoration(
            labelText: 'LaTeX reconocido (editable)',
            isDense: true,
            suffixText: lastConfidence != null ? '${(lastConfidence! * 100).round()}%' : null,
          ),
        ),
        if (currentLatex.isNotEmpty) ...[
          const SizedBox(height: 8),
          MathMarkdownText('\$\$$currentLatex\$\$'),
        ],
      ],
    );
  }
}
