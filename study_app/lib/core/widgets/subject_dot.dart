import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/appearance_prefs.dart';
import '../theme/kandly_theme.dart';
import '../utils/discipline_labels.dart';

Color _parseTagHex(String hex, Color fallback) {
  final clean = hex.replaceFirst('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

/// Minimal 8 pt colored dot + plain tag label (hides cleanly when untagged).
class SubjectDot extends StatelessWidget {
  const SubjectDot({
    super.key,
    required this.subjectArea,
    this.dotSize = 8,
    this.textStyle,
    this.showLabel = true,
    this.customColor,
  });

  final String subjectArea;
  final double dotSize;
  final TextStyle? textStyle;
  final bool showLabel;
  final Color? customColor;

  @override
  Widget build(BuildContext context) {
    final hasProviderScope =
        context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
        null;
    if (!hasProviderScope) {
      return _buildDot(context, const []);
    }
    return Consumer(
      builder: (context, ref, _) => _buildDot(context, ref.watch(userTagsProvider)),
    );
  }

  Widget _buildDot(BuildContext context, List<UserTag> tags) {
    final k = context.kandly;
    final matchedTag = tags
        .where(
          (t) =>
              t.id == subjectArea ||
              t.name.toLowerCase() == subjectArea.trim().toLowerCase(),
        )
        .firstOrNull;

    final label = matchedTag?.name ?? humanSubjectLabel(subjectArea);
    if (label.isEmpty && customColor == null) {
      return const SizedBox.shrink();
    }

    final dotColor =
        customColor ??
        (matchedTag != null
            ? _parseTagHex(matchedTag.colorHex, k.accent)
            : k.subject.forArea(subjectArea).dot);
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
        color: dotColor,
        shape: BoxShape.circle,
      ),
    );
    if (!showLabel) {
      return Semantics(label: 'Etiqueta: $label', child: dot);
    }

    return Semantics(
      label: 'Etiqueta: $label',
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
