import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_switch.dart';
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
        if (currentLatex.isNotEmpty) ...[
          const SizedBox(height: 8),
          MathMarkdownText('\$\$$currentLatex\$\$'),
        ],
      ],
    );
  }
}
