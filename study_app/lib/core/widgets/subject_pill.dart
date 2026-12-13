import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/kandly_theme.dart';
import '../utils/discipline_labels.dart';

class SubjectPill extends StatelessWidget {
  const SubjectPill({
    super.key,
    required this.subjectArea,
    this.compact = false,
  });

  final String subjectArea;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final tone = k.subject.forArea(subjectArea);
    final label = humanSubjectLabel(subjectArea).toUpperCase();

    return Semantics(
      label: 'Materia: ${humanSubjectLabel(subjectArea)}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: tone.bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: tone.dot.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: tone.dot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: (compact
                      ? AppTheme.microMeta(context, color: tone.fg)
                      : AppTheme.labelMeta(context, color: tone.fg))
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
