import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_segmented_control.dart';
import 'session_step.dart';

class SessionModeSelector extends StatelessWidget {
  const SessionModeSelector({
    super.key,
    required this.mode,
    required this.confidence,
    required this.onModeChanged,
    required this.onChangeConfidence,
    this.hasPencilContent = false,
    this.hasVoiceContent = false,
    this.hasTextContent = false,
  });

  final AnswerInputMode mode;
  final int? confidence;
  final ValueChanged<AnswerInputMode> onModeChanged;
  final VoidCallback onChangeConfidence;
  final bool hasPencilContent;
  final bool hasVoiceContent;
  final bool hasTextContent;

  String _confidenceLabel(int? c) => switch (c) {
        1 => 'Dudo',
        2 => 'Probable',
        3 => 'Seguro',
        _ => 'Sin definir',
      };

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final readyParts = <String>[
      if (hasPencilContent) 'Pencil',
      if (hasVoiceContent) 'Voz',
      if (hasTextContent) 'Texto',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Tu respuesta', style: textTheme.titleMedium),
            Semantics(
              button: true,
              label: 'Cambiar nivel de certeza',
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onChangeConfidence,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: k.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Certeza: ${_confidenceLabel(confidence)} · Cambiar',
                    style: textTheme.bodySmall?.copyWith(
                      color: k.accentInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        KandlySegmentedControl<AnswerInputMode>(
          selected: mode,
          onSelected: onModeChanged,
          items: const [
            KandlySegmentItem(
              value: AnswerInputMode.pencil,
              label: 'Pencil',
              icon: CupertinoIcons.pencil,
            ),
            KandlySegmentItem(
              value: AnswerInputMode.voice,
              label: 'Voz',
              icon: CupertinoIcons.mic,
            ),
            KandlySegmentItem(
              value: AnswerInputMode.text,
              label: 'Texto',
              icon: CupertinoIcons.text_alignleft,
            ),
          ],
        ),
        if (readyParts.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: k.success,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Listo: ${readyParts.join(' · ')}',
                  style: textTheme.bodySmall?.copyWith(
                    color: k.inkSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
