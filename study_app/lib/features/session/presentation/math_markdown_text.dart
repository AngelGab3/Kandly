import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../../core/theme/kandly_theme.dart';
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
    final k = context.kandly;
    final baseStyle = textStyle ??
        theme.textTheme.bodyLarge ??
        TextStyle(fontSize: 17, color: k.inkPrimary);
    final effectiveMathColor = mathColor ?? baseStyle.color ?? k.inkPrimary;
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
                color: k.surfaceSunken,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: k.borderSubtle),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _buildTexWidget(
                  seg.content,
                  baseStyle.copyWith(
                    fontSize: (baseStyle.fontSize ?? 17) + 1.5,
                    color: k.inkPrimary,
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

final RegExp _synthesisSupportSplitRe = RegExp(
  r'\n{2,}(?:>\s*)?(?:\*\*\s*)?(nota de apoyo|support note)\s*(?:\([^)]*\))?\s*:?\s*(?:\*\*\s*)?',
  caseSensitive: false,
);

/// Splits a card's synthesis text into core source-grounded content and optional support note.
({String core, String? supportNote, bool isEnglish})
splitSynthesisAndSupportNote(String raw) {
  final match = _synthesisSupportSplitRe.firstMatch(raw);
  if (match == null) {
    return (core: raw.trim(), supportNote: null, isEnglish: false);
  }
  final label = (match.group(1) ?? '').toLowerCase();
  final core = raw.substring(0, match.start).trim();
  final note = raw.substring(match.end).replaceAll('**', '').trim();
  if (note.isEmpty) {
    return (core: core, supportNote: null, isEnglish: label.startsWith('sup'));
  }
  return (
    core: core,
    supportNote: note,
    isEnglish: label.startsWith('sup'),
  );
}

/// Renders core synthesis text and, when present, a soft distinct optional support note block.
/// When no support note is present, renders identically to [MathMarkdownText].
class SynthesisWithSupportNote extends StatelessWidget {
  const SynthesisWithSupportNote(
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
    final parts = splitSynthesisAndSupportNote(source);
    if (parts.supportNote == null) {
      return MathMarkdownText(
        parts.core,
        textStyle: textStyle,
        mathColor: mathColor,
      );
    }
    final k = context.kandly;
    final theme = Theme.of(context);
    final label = parts.isEnglish
        ? 'Support note (optional)'
        : 'Nota de apoyo (opcional)';
    final noteStyle = (textStyle ?? theme.textTheme.bodyMedium)?.copyWith(
      color: k.inkSecondary,
      height: 1.4,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (parts.core.isNotEmpty) ...[
          MathMarkdownText(
            parts.core,
            textStyle: textStyle,
            mathColor: mathColor,
          ),
          const SizedBox(height: 12),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: k.surfaceSunken,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: k.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.lightbulb, size: 14, color: k.inkMuted),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: k.inkSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              MathMarkdownText(
                parts.supportNote!,
                textStyle: noteStyle,
                mathColor: k.inkSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
