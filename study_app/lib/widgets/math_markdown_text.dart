import 'package:flutter/material.dart';

import '../theme/editorial_theme.dart';
import '../utils/latex_macros.dart';

/// Renders mixed Markdown-like prose and LaTeX math ($...$, $$...$$) cleanly offline.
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
    final baseStyle = textStyle ??
        Theme.of(context).textTheme.bodyLarge ??
        const TextStyle(fontSize: 15.5, color: EditorialColors.blackMain);
    final effectiveMathColor = mathColor ?? EditorialColors.navyAcc;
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
          TextSpan(style: baseStyle, children: List<InlineSpan>.from(inlineSpans)),
        ),
      );
      inlineSpans.clear();
    }

    for (final seg in segments) {
      switch (seg.kind) {
        case MathSegmentKind.text:
          inlineSpans.add(TextSpan(text: seg.content));
        case MathSegmentKind.inlineMath:
          inlineSpans.addAll(
            _buildMathSpans(
              seg.content,
              baseStyle.copyWith(
                fontFamily: 'Georgia',
                fontStyle: FontStyle.italic,
                color: effectiveMathColor,
              ),
              isDisplay: false,
            ),
          );
        case MathSegmentKind.displayMath:
          flushInline();
          children.add(
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: EditorialColors.orangeBg.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: EditorialColors.orangeAcc.withValues(alpha: 0.35),
                ),
              ),
              child: Center(
                child: Text.rich(
                  TextSpan(
                    children: _buildMathSpans(
                      seg.content,
                      baseStyle.copyWith(
                        fontFamily: 'Georgia',
                        fontSize: (baseStyle.fontSize ?? 15.5) + 1.2,
                        fontStyle: FontStyle.italic,
                        color: EditorialColors.blackMain,
                      ),
                      isDisplay: true,
                    ),
                  ),
                  textAlign: TextAlign.center,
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

  List<InlineSpan> _buildMathSpans(
    String rawTex,
    TextStyle style, {
    required bool isDisplay,
  }) {
    final s = formatLatexSymbols(rawTex);
    return _parseMathExprSpans(s, style, isDisplay: isDisplay);
  }

  List<InlineSpan> _parseMathExprSpans(
    String s,
    TextStyle style, {
    required bool isDisplay,
  }) {
    final spans = <InlineSpan>[];
    final buf = StringBuffer();
    var i = 0;

    void flushBuf() {
      if (buf.isNotEmpty) {
        spans.add(TextSpan(text: buf.toString(), style: style));
        buf.clear();
      }
    }

    while (i < s.length) {
      // Stacked fraction \frac{num}{den}
      if (s.startsWith(r'\frac', i)) {
        final g1 = readLatexBraceGroup(s, i + 5);
        final g2 = g1 != null ? readLatexBraceGroup(s, g1.nextIndex) : null;
        if (g1 != null && g2 != null) {
          flushBuf();
          final smallStyle = style.copyWith(
            fontSize: (style.fontSize ?? 15) * (isDisplay ? 0.84 : 0.78),
          );
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: _parseMathExprSpans(
                            g1.content,
                            smallStyle,
                            isDisplay: false,
                          ),
                        ),
                      ),
                      Container(
                        height: 1.1,
                        margin: const EdgeInsets.symmetric(vertical: 1.5),
                        color: style.color ?? EditorialColors.blackMain,
                      ),
                      Text.rich(
                        TextSpan(
                          children: _parseMathExprSpans(
                            g2.content,
                            smallStyle,
                            isDisplay: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          i = g2.nextIndex;
          continue;
        }
      }

      // Superscripts ^ and subscripts _
      if ((s[i] == '^' || s[i] == '_') && i + 1 < s.length) {
        final isSuper = s[i] == '^';
        String scriptText;
        int nextIdx;
        if (s[i + 1] == '{') {
          final grp = readLatexBraceGroup(s, i + 1);
          if (grp != null) {
            scriptText = grp.content;
            nextIdx = grp.nextIndex;
          } else {
            scriptText = s[i + 1];
            nextIdx = i + 2;
          }
        } else {
          scriptText = s[i + 1];
          nextIdx = i + 2;
        }

        flushBuf();
        final scriptStyle = style.copyWith(
          fontSize: (style.fontSize ?? 15) * 0.72,
        );
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Transform.translate(
              offset: Offset(0, isSuper ? -4.5 : 3.5),
              child: Text.rich(
                TextSpan(
                  children: _parseMathExprSpans(
                    scriptText,
                    scriptStyle,
                    isDisplay: false,
                  ),
                ),
              ),
            ),
          ),
        );
        i = nextIdx;
        continue;
      }

      // Strip redundant braces inside already formatted expressions
      if (s[i] == '{' || s[i] == '}') {
        i++;
        continue;
      }

      buf.write(s[i]);
      i++;
    }

    flushBuf();
    return spans;
  }
}
