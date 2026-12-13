import 'package:flutter/material.dart';

import '../theme/kandly_theme.dart';
import '../utils/discipline_labels.dart';

/// Minimal 8 pt colored dot + plain Spanish subject label (no tinted surfaces).
class SubjectDot extends StatelessWidget {
  const SubjectDot({
    super.key,
    required this.subjectArea,
    this.dotSize = 8,
    this.textStyle,
    this.showLabel = true,
  });

  final String subjectArea;
  final double dotSize;
  final TextStyle? textStyle;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final tone = k.subject.forArea(subjectArea);
    final label = humanSubjectLabel(subjectArea);
    final effectiveStyle =
        textStyle ??
        Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: k.inkSecondary,
          fontWeight: FontWeight.w500,
        );

    final dot = Container(
      width: dotSize,
      height: dotSize,
      decoration: BoxDecoration(
        color: tone.dot,
        shape: BoxShape.circle,
      ),
    );
    if (!showLabel) {
      return Semantics(label: 'Materia: $label', child: dot);
    }

    return Semantics(
      label: 'Materia: $label',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          dot,
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: effectiveStyle,
            ),
          ),
        ],
      ),
    );
  }
}
