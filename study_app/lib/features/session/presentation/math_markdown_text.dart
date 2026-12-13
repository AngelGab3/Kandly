import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../../core/utils/latex_macros.dart';

/// Renders mixed Markdown/prose and LaTeX (`$...$`, `$$...$$`) using flutter_math_fork
/// with StudyMacros expansion and readable fallback on unsupported expressions.
class MathMarkdownText extends StatelessWidget {
  const MathMarkdownText(
    this.source, {
    super.key,
    this.textStyle,
    this.mathColor,
  });

  final String source;
  final TextStyle? textStyle;
  final Color? mathColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseStyle = textStyle ??
        theme.textTheme.bodyLarge ??
        TextStyle(fontSize: 16, color: theme.colorScheme.onSurface);
    final effectiveMathColor = mathColor ?? theme.colorScheme.secondary;
    final segments = splitMathSegments(source);

    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }

    final children = <Widget>[];
    final inlineSpans = <InlineSpan>[];

    void flushInline() {
      if (inlineSpans.isEmpty) return;
      children.add(
        Text.rich(
          TextSpan(
            style: baseStyle,
            children: List<InlineSpan>.from(inlineSpans),
          ),
        ),
      );
      inlineSpans.clear();
    }

    for (final seg in segments) {
      switch (seg.kind) {
        case MathSegmentKind.text:
          inlineSpans.add(TextSpan(text: seg.content));
        case MathSegmentKind.inlineMath:
          inlineSpans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: _buildTexWidget(
                seg.content,
                baseStyle.copyWith(color: effectiveMathColor),
                displayMode: false,
              ),
            ),
          );
        case MathSegmentKind.displayMath:
          flushInline();
          children.add(
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _buildTexWidget(
                  seg.content,
                  baseStyle.copyWith(
                    fontSize: (baseStyle.fontSize ?? 16) + 1.5,
                    color: theme.colorScheme.onSurface,
                  ),
                  displayMode: true,
                ),
              ),
            ),
          );
      }
    }
    flushInline();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  Widget _buildTexWidget(
    String rawTex,
    TextStyle style, {
    required bool displayMode,
  }) {
    final expanded = expandStudyMacros(rawTex);
    return Math.tex(
      expanded,
      mathStyle: displayMode ? MathStyle.display : MathStyle.text,
      textStyle: style,
      onErrorFallback: (_) => Text(
        formatLatexSymbols(rawTex),
        style: style.copyWith(fontStyle: FontStyle.italic),
      ),
    );
  }
}
