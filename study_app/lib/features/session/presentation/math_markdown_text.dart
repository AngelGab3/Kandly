import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/latex_macros.dart';

final RegExp _inlineMarkdownRe = RegExp(
  r'\*\*([^*]+?)\*\*|__([^_]+?)__|`([^`]+?)`|(?<!\w)\*(?!\s)([^*\n]+?)(?<!\s)\*(?!\w)',
);
final RegExp _closingPunctRe = RegExp(r'^[.,;:?!)\]}\u00BB]');

List<InlineSpan> _buildInlineMarkdownSpans(String text, TextStyle baseStyle) {
  if (!text.contains('*') && !text.contains('_') && !text.contains('`')) {
    return [TextSpan(text: text)];
  }
  final spans = <InlineSpan>[];
  var cursor = 0;
  for (final match in _inlineMarkdownRe.allMatches(text)) {
    if (match.start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, match.start)));
    }
    final boldDoubleStar = match.group(1);
    final boldDoubleUnder = match.group(2);
    final inlineCode = match.group(3);
    final italicStar = match.group(4);
    if (boldDoubleStar != null || boldDoubleUnder != null) {
      spans.add(
        TextSpan(
          text: boldDoubleStar ?? boldDoubleUnder,
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
      );
    } else if (inlineCode != null) {
      spans.add(
        TextSpan(
          text: inlineCode,
          style: baseStyle.copyWith(fontFamily: AppTheme.fontMono),
        ),
      );
    } else if (italicStar != null) {
      spans.add(
        TextSpan(
          text: italicStar,
          style: baseStyle.copyWith(fontStyle: FontStyle.italic),
        ),
      );
    }
    cursor = match.end;
  }
  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor)));
  }
  return spans;
}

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
    MathSegmentKind? prevKind;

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
          final textContent =
              prevKind == MathSegmentKind.inlineMath &&
                  _closingPunctRe.hasMatch(seg.content)
              ? '\u2060${seg.content}'
              : seg.content;
          inlineSpans.addAll(_buildInlineMarkdownSpans(textContent, baseStyle));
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
      prevKind = seg.kind;
    }
    flushInline();

    if (children.length == 1) {
      return children.first;
    }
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
    final expanded = normalizeTexForRender(rawTex);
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
