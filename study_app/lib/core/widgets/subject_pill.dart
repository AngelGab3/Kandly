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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 2.5,
            height: compact ? 10 : 12,
            decoration: BoxDecoration(
              color: tone.dot,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: (compact
                    ? AppTheme.microMeta(context, color: tone.fg)
                    : AppTheme.labelMeta(context, color: tone.fg))
                .copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
