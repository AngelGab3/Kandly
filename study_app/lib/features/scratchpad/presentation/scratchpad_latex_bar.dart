import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_switch.dart';
import '../../session/presentation/math_markdown_text.dart';

const List<({String label, String snippet, int cursorOffset})>
    kQuickLatexSnippets = [
  (label: 'a/b', snippet: r'\frac{}{}', cursorOffset: 6),
  (label: 'v⃗', snippet: r'\vec{}', cursorOffset: 5),
  (label: '⟨·,·⟩', snippet: r'\langle , \rangle', cursorOffset: 8),
  (label: '‖·‖', snippet: r'\|\cdot\|', cursorOffset: 9),
  (label: '∑', snippet: r'\sum_{i=1}^{n}', cursorOffset: 14),
  (label: '∫', snippet: r'\int_{a}^{b}', cursorOffset: 12),
  (label: 'δᵢⱼ', snippet: r'\delta_{ij}', cursorOffset: 11),
  (label: '∈ ℝ', snippet: r'\in \mathbb{R}', cursorOffset: 14),
];

/// Inserts [snippet] at the current selection/cursor inside [controller].
void insertSnippetAtCursor(
  TextEditingController controller,
  String snippet, {
  int? cursorOffset,
}) {
  final value = controller.value;
  final text = value.text;
  final sel = value.selection;
  final start = sel.isValid ? sel.start.clamp(0, text.length) : text.length;
  final end = sel.isValid ? sel.end.clamp(0, text.length) : text.length;
  final nextText = text.replaceRange(start, end, snippet);
  final nextOffset = start + (cursorOffset ?? snippet.length);
  controller.value = TextEditingValue(
    text: nextText,
    selection: TextSelection.collapsed(
      offset: nextOffset.clamp(0, nextText.length),
    ),
  );
}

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
    final textTheme = Theme.of(context).textTheme;
    final currentLatex = latexController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KandlySwitch(
                      value: autoConvert,
                      onChanged: onToggleAutoConvert,
                      semanticLabel: 'Auto-LaTeX',
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Auto-LaTeX',
                      style: textTheme.bodySmall?.copyWith(
                        color: k.inkPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                ChoiceChip(
                  label: const Text('Solo Pencil'),
                  selected: stylusOnly,
                  selectedColor: k.accentSoft,
                  labelStyle: textTheme.bodySmall?.copyWith(
                    color: stylusOnly ? k.accentInk : k.inkSecondary,
                    fontWeight: stylusOnly ? FontWeight.w600 : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: stylusOnly ? k.accent : k.borderSubtle,
                  ),
                  onSelected: onToggleStylusOnly,
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: hasStrokes && !recognizing ? onConvert : null,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: recognizing
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: k.accentInk,
                      ),
                    )
                  : const Icon(CupertinoIcons.wand_stars, size: 16),
              label: Text(
                recognizing ? 'Convirtiendo...' : 'Convertir a LaTeX',
              ),
            ),
          ],
        ),
        if (errorMsg != null) ...[
          const SizedBox(height: 8),
          Text(
            errorMsg!,
            style: textTheme.bodySmall?.copyWith(color: k.danger),
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: latexController,
          style: AppTheme.monoData(context, color: k.inkPrimary),
          onChanged: (_) => onLatexEdited(),
          decoration: InputDecoration(
            hintText: 'LaTeX reconocido (editable)',
            isDense: true,
            suffixText: lastConfidence != null
                ? '${(lastConfidence! * 100).round()}%'
                : null,
            suffixStyle: AppTheme.monoData(
              context,
              color: k.success,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final chip in kQuickLatexSnippets)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    label: Text(chip.label),
                    visualDensity: VisualDensity.compact,
                    labelStyle: textTheme.labelSmall?.copyWith(
                      color: k.inkPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: k.surfaceSunken,
                    side: BorderSide(color: k.borderSubtle),
                    onPressed: () {
                      insertSnippetAtCursor(
                        latexController,
                        chip.snippet,
                        cursorOffset: chip.cursorOffset,
                      );
                      onLatexEdited();
                    },
                  ),
                ),
            ],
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
