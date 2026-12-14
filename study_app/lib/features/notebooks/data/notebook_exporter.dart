import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/notebook_models.dart';

/// Pure-Dart, 100% offline notebook exporter supporting:
/// - Markdown (`.md`) with LaTeX math
/// - Standalone compilable LaTeX (`.tex`)
/// - Lossless Kandly portable bundle (`.knote.json`)
/// - Real vector US Letter PDF 1.4 (`.pdf`) rendering ink strokes, templates & text/LaTeX objects.
class NotebookExporter {
  static String safeFilename(String title, String ext) {
    final clean = title
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9áéíóúÁÉÍÓÚñÑ _-]'), '')
        .replaceAll(RegExp(r'\s+'), '_');
    final stem = clean.isEmpty ? 'kandly_notebook' : clean;
    return '$stem.$ext';
  }

  /// Generates clean Markdown combining structured editorial document or page OCR/objects.
  static String toMarkdown(StudioNotebook nb, {String? overrideMarkdown}) {
    if (overrideMarkdown != null && overrideMarkdown.trim().isNotEmpty) {
      return overrideMarkdown.trim();
    }
    if (nb.structuredDocMarkdown.trim().isNotEmpty) {
      return nb.structuredDocMarkdown.trim();
    }
    final buf = StringBuffer()
      ..writeln('---')
      ..writeln('title: "${nb.title.replaceAll('"', r'\"')}"')
      ..writeln('subject_area: ${nb.subjectArea}')
      ..writeln('language: ${nb.language}')
      ..writeln('pages: ${nb.pages.length}')
      ..writeln('---')
      ..writeln()
      ..writeln('# ${nb.title}')
      ..writeln();
    for (final p in nb.pages) {
      buf.writeln('## Página ${p.pageIndex + 1}');
      buf.writeln();
      if (p.structuredDocMarkdown.trim().isNotEmpty) {
        buf.writeln(p.structuredDocMarkdown.trim());
        buf.writeln();
        continue;
      }
      if (p.ocrMarkdown.trim().isNotEmpty) {
        buf.writeln(p.ocrMarkdown.trim());
        buf.writeln();
      }
      for (final ob in p.objects) {
        if (ob.objectType == CanvasObjectType.latex) {
          final eq = ob.data['latex']?.toString().trim() ?? '';
          if (eq.isNotEmpty) {
            buf
              ..writeln(r'$$')
              ..writeln(eq)
              ..writeln(r'$$')
              ..writeln();
          }
        } else if (ob.objectType == CanvasObjectType.text) {
          final txt = ob.data['text']?.toString().trim() ?? '';
          if (txt.isNotEmpty) {
            buf
              ..writeln(txt)
              ..writeln();
          }
        } else if (ob.objectType == CanvasObjectType.socraticNote) {
          final note = ob.data['marginal_note']?.toString().trim() ?? '';
          if (note.isNotEmpty) {
            buf
              ..writeln('> **Nota socrática:** $note')
              ..writeln();
          }
        }
      }
    }
    return '${buf.toString().trimRight()}\n';
  }

  /// Converts Markdown (or notebook content) into a standalone compilable LaTeX `.tex` file.
  static String toLatex(StudioNotebook nb, {String? overrideMarkdown}) {
    final md = toMarkdown(nb, overrideMarkdown: overrideMarkdown);
    final body = StringBuffer();
    var inFrontmatter = false;
    var inDisplayMath = false;
    var inSvg = false;
    var inItemize = false;
    var lineIdx = 0;

    void closeItemize() {
      if (inItemize) {
        body.writeln(r'\end{itemize}');
        inItemize = false;
      }
    }

    for (final rawLine in md.split('\n')) {
      final line = rawLine.trimRight();
      final trimmed = line.trim();
      if (lineIdx == 0 && trimmed == '---') {
        inFrontmatter = true;
        lineIdx++;
        continue;
      }
      if (inFrontmatter) {
        if (trimmed == '---') inFrontmatter = false;
        lineIdx++;
        continue;
      }
      lineIdx++;

      // Strip inline SVG blocks cleanly so pdflatex compiles without errors
      if (inSvg) {
        if (trimmed.contains('</svg>')) inSvg = false;
        continue;
      }
      if (trimmed.startsWith('<svg')) {
        closeItemize();
        body.writeln('% [Diagrama vectorial SVG embebido en Kandly]');
        if (!trimmed.contains('</svg>')) inSvg = true;
        continue;
      }

      // Preserve display math blocks verbatim
      if (trimmed.startsWith(r'$$')) {
        closeItemize();
        if (trimmed.length > 4 && trimmed.endsWith(r'$$')) {
          body.writeln(r'\[');
          body.writeln(trimmed.substring(2, trimmed.length - 2).trim());
          body.writeln(r'\]');
        } else if (!inDisplayMath) {
          inDisplayMath = true;
          body.writeln(r'\[');
          final rest = trimmed.substring(2).trim();
          if (rest.isNotEmpty) body.writeln(rest);
        } else {
          inDisplayMath = false;
          body.writeln(r'\]');
        }
        continue;
      }
      if (inDisplayMath) {
        if (trimmed.endsWith(r'$$')) {
          final before = trimmed.substring(0, trimmed.length - 2).trim();
          if (before.isNotEmpty) body.writeln(before);
          body.writeln(r'\]');
          inDisplayMath = false;
        } else {
          body.writeln(line);
        }
        continue;
      }

      if (trimmed.isEmpty) {
        closeItemize();
        body.writeln();
        continue;
      }
      if (trimmed == '---' || trimmed == '***') {
        closeItemize();
        body.writeln(r'\medskip\hrule\medskip');
        continue;
      }
      if (trimmed.startsWith('# ')) {
        closeItemize();
        body.writeln(
          '\\section*{${_markdownInlineToTex(trimmed.substring(2).trim())}}',
        );
      } else if (trimmed.startsWith('## ')) {
        closeItemize();
        body.writeln(
          '\\subsection*{${_markdownInlineToTex(trimmed.substring(3).trim())}}',
        );
      } else if (trimmed.startsWith('### ')) {
        closeItemize();
        body.writeln(
          '\\subsubsection*{${_markdownInlineToTex(trimmed.substring(4).trim())}}',
        );
      } else if (trimmed.startsWith('> ')) {
        closeItemize();
        body.writeln(r'\begin{quote}');
        body.writeln(_markdownInlineToTex(trimmed.substring(2).trim()));
        body.writeln(r'\end{quote}');
      } else if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        if (!inItemize) {
          body.writeln(r'\begin{itemize}');
          inItemize = true;
        }
        body.writeln(
          '  \\item ${_markdownInlineToTex(trimmed.substring(2).trim())}',
        );
      } else {
        closeItemize();
        body.writeln(_markdownInlineToTex(trimmed));
      }
    }
    closeItemize();
    if (inDisplayMath) {
      body.writeln(r'\]');
    }

    return '''\\documentclass[11pt,letterpaper]{article}
\\usepackage[utf8]{inputenc}
\\usepackage[T1]{fontenc}
\\usepackage{lmodern}
\\usepackage{amsmath,amssymb,amsthm,mathtools}
\\usepackage{geometry}
\\geometry{margin=1in}
\\title{${_escapeTexText(nb.title)}}
\\date{}

\\begin{document}
\\maketitle

${body.toString().trim()}

\\end{document}
''';
  }

  /// Converts inline Markdown (preserving `$...$` math spans untouched) to compilable LaTeX.
  static String _markdownInlineToTex(String input) {
    final parts = input.split(r'$');
    final sb = StringBuffer();
    for (var i = 0; i < parts.length; i++) {
      if (i.isOdd && i < parts.length - 1) {
        // Inside inline $...$ math span — preserve verbatim
        sb.write('\$${parts[i]}\$');
      } else {
        var text = _escapeTexText(parts[i]);
        text = text.replaceAllMapped(
          RegExp(r'\*\*(.+?)\*\*'),
          (m) => '\\textbf{${m.group(1)}}',
        );
        text = text.replaceAllMapped(
          RegExp(r'\*(.+?)\*'),
          (m) => '\\textit{${m.group(1)}}',
        );
        text = text.replaceAllMapped(
          RegExp(r'`([^`]+)`'),
          (m) => '\\texttt{${m.group(1)}}',
        );
        sb.write(text);
      }
    }
    return sb.toString();
  }

  /// Lossless portable `.knote.json` bundle shareable with friends.
  static Uint8List toKnoteJsonBytes(StudioNotebook nb) {
    final pretty = const JsonEncoder.withIndent('  ').convert(nb.toJson());
    return Uint8List.fromList(utf8.encode(pretty));
  }

  /// Pure-Dart editorial PDF 1.4 generator for the Structured Editorial Document (US Letter, paginated).
  /// Unifies multi-line `>` callouts (including bare `>` separators), preserves nested list hierarchy,
  /// formats inline/display LaTeX cleanly without raw `$`/`$$` markers, and renders inline `<svg>`
  /// primitives directly as PDF vector graphics.
  static Uint8List toEditorialPdfBytes(
    StudioNotebook nb, {
    String? overrideMarkdown,
  }) {
    final md = toMarkdown(nb, overrideMarkdown: overrideMarkdown);
    final objects = <String>[];
    int addObj(String body) {
      objects.add(body);
      return objects.length;
    }

    final fontRegId = addObj(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
    );
    final fontBoldId = addObj(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>',
    );
    final fontMonoId = addObj(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>',
    );
    final fontItalicId = addObj(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Oblique /Encoding /WinAnsiEncoding >>',
    );
    final pagesObjId = addObj('');
    final pageIds = <int>[];

    const pdfW = 612.0;
    const marginX = 56.0;
    const topY = 736.0;
    const minY = 58.0;

    final pageStreams = <StringBuffer>[];
    late StringBuffer curStream;
    var cursorY = topY;

    void startNewPage() {
      curStream = StringBuffer()
        ..writeln('0.988 0.976 0.949 rg 0 0 612 792 re f');
      pageStreams.add(curStream);
      cursorY = topY;
    }

    void ensureSpace(double needed) {
      if (cursorY - needed < minY) {
        startNewPage();
      }
    }

    List<String> wrapLine(String text, int maxChars) {
      final words = text.split(RegExp(r'\s+'));
      final lines = <String>[];
      var cur = StringBuffer();
      for (final w in words) {
        if (w.isEmpty) continue;
        if (cur.isEmpty) {
          cur.write(w);
        } else if (cur.length + 1 + w.length <= maxChars) {
          cur.write(' $w');
        } else {
          lines.add(cur.toString());
          cur = StringBuffer(w);
        }
      }
      if (cur.isNotEmpty) lines.add(cur.toString());
      return lines.isEmpty ? [''] : lines;
    }

    startNewPage();
    final lines = md.split('\n');
    var i = 0;

    // Skip optional YAML frontmatter
    if (lines.isNotEmpty && lines.first.trim() == '---') {
      i = 1;
      while (i < lines.length && lines[i].trim() != '---') {
        i++;
      }
      if (i < lines.length) i++;
    }

    while (i < lines.length) {
      final rawLine = lines[i];
      final trimmed = rawLine.trim();

      if (trimmed.isEmpty) {
        cursorY -= 8;
        i++;
        continue;
      }

      if (trimmed == '---' || trimmed == '***') {
        ensureSpace(16);
        curStream.writeln(
          '0.82 0.78 0.72 RG 0.8 w $marginX ${cursorY.toStringAsFixed(1)} m ${(pdfW - marginX).toStringAsFixed(1)} ${cursorY.toStringAsFixed(1)} l S',
        );
        cursorY -= 14;
        i++;
        continue;
      }

      // Skip markdown code fence markers (e.g. ```svg / ```) so raw fence tags never print in PDF
      if (trimmed.startsWith('```')) {
        i++;
        continue;
      }

      // Inline <svg> block -> render real PDF vector graphics!
      if (trimmed.startsWith('<svg')) {
        final svgBuf = StringBuffer(rawLine);
        while (!svgBuf.toString().contains('</svg>') && i + 1 < lines.length) {
          i++;
          svgBuf.writeln();
          svgBuf.write(lines[i]);
        }
        i++;
        const boxH = 168.0;
        const boxW = pdfW - marginX * 2;
        ensureSpace(boxH + 14);
        final boxBottom = cursorY - boxH;
        _renderSvgPrimitivesToPdfStream(
          curStream,
          svgBuf.toString(),
          left: marginX,
          bottom: boxBottom,
          width: boxW,
          height: boxH,
        );
        cursorY = boxBottom - 12;
        continue;
      }

      // Display math $$...$$ (single or multi-line) -> shaded equation box with clean math text
      if (trimmed.startsWith(r'$$')) {
        final eqBuf = StringBuffer();
        if (trimmed.length > 4 && trimmed.endsWith(r'$$')) {
          eqBuf.write(trimmed.substring(2, trimmed.length - 2).trim());
          i++;
        } else {
          final firstRest = trimmed.substring(2).trim();
          if (firstRest.isNotEmpty) eqBuf.writeln(firstRest);
          i++;
          while (i < lines.length && !lines[i].trim().endsWith(r'$$')) {
            eqBuf.writeln(lines[i].trim());
            i++;
          }
          if (i < lines.length) {
            final last = lines[i].trim();
            final before = last.substring(0, last.length - 2).trim();
            if (before.isNotEmpty) eqBuf.writeln(before);
            i++;
          }
        }
        final prettyEq = _formatLatexForPdf(eqBuf.toString().trim());
        if (prettyEq.isNotEmpty) {
          final wrapped = wrapLine(prettyEq, 66);
          final boxH = wrapped.length * 16.0 + 14.0;
          ensureSpace(boxH + 8);
          final boxBottom = cursorY - boxH + 10;
          curStream.writeln(
            '0.953 0.937 0.902 rg $marginX ${boxBottom.toStringAsFixed(1)} ${(pdfW - marginX * 2).toStringAsFixed(1)} ${boxH.toStringAsFixed(1)} re f',
          );
          curStream.writeln(
            '0.84 0.80 0.74 RG 0.6 w $marginX ${boxBottom.toStringAsFixed(1)} ${(pdfW - marginX * 2).toStringAsFixed(1)} ${boxH.toStringAsFixed(1)} re S',
          );
          cursorY -= 5;
          for (final wl in wrapped) {
            curStream.writeln(
              'BT /F4 11.5 Tf 0.11 0.21 0.36 rg ${(marginX + 16).toStringAsFixed(1)} ${cursorY.toStringAsFixed(1)} Td (${_escapePdfString(wl)}) Tj ET',
            );
            cursorY -= 16.0;
          }
          cursorY -= 10;
        }
        continue;
      }

      if (trimmed.startsWith('# ')) {
        final txt = _cleanInlineMarkdownForPdf(trimmed.substring(2).trim());
        for (final wl in wrapLine(txt, 46)) {
          ensureSpace(26);
          curStream.writeln(
            'BT /F2 18 Tf 0.10 0.09 0.08 rg $marginX ${cursorY.toStringAsFixed(1)} Td (${_escapePdfString(wl)}) Tj ET',
          );
          cursorY -= 24;
        }
        cursorY -= 6;
        i++;
        continue;
      }

      if (trimmed.startsWith('## ')) {
        final txt = _cleanInlineMarkdownForPdf(trimmed.substring(3).trim());
        cursorY -= 4;
        for (final wl in wrapLine(txt, 56)) {
          ensureSpace(20);
          curStream.writeln(
            'BT /F2 14 Tf 0.12 0.18 0.30 rg $marginX ${cursorY.toStringAsFixed(1)} Td (${_escapePdfString(wl)}) Tj ET',
          );
          cursorY -= 19;
        }
        cursorY -= 3;
        i++;
        continue;
      }

      if (trimmed.startsWith('### ')) {
        final txt = _cleanInlineMarkdownForPdf(trimmed.substring(4).trim());
        for (final wl in wrapLine(txt, 64)) {
          ensureSpace(18);
          curStream.writeln(
            'BT /F2 12 Tf 0.14 0.13 0.12 rg $marginX ${cursorY.toStringAsFixed(1)} Td (${_escapePdfString(wl)}) Tj ET',
          );
          cursorY -= 16;
        }
        i++;
        continue;
      }

      // Unified multi-line callout block (consumes consecutive `>` lines including bare `>`)
      if (trimmed.startsWith('>')) {
        final calloutLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          var content = lines[i].trim().substring(1);
          if (content.startsWith(' ')) content = content.substring(1);
          content = content.trim();
          if (content.isNotEmpty) {
            calloutLines.add(_cleanInlineMarkdownForPdf(content));
          } else if (calloutLines.isNotEmpty) {
            calloutLines.add('');
          }
          i++;
        }
        final wrapped = <String>[];
        for (final cl in calloutLines) {
          if (cl.isEmpty) {
            wrapped.add('');
          } else {
            wrapped.addAll(wrapLine(cl, 70));
          }
        }
        if (wrapped.isNotEmpty) {
          final isSupport = calloutLines.isNotEmpty &&
              calloutLines.first.toLowerCase().contains('nota de apoyo');
          final boxH = wrapped.length * 14.5 + 14.0;
          ensureSpace(boxH + 8);
          final boxBottom = cursorY - boxH + 10;
          if (isSupport) {
            curStream.writeln(
              '0.92 0.93 0.97 rg $marginX ${boxBottom.toStringAsFixed(1)} ${(pdfW - marginX * 2).toStringAsFixed(1)} ${boxH.toStringAsFixed(1)} re f',
            );
            curStream.writeln(
              '0.29 0.38 0.62 rg $marginX ${boxBottom.toStringAsFixed(1)} 3.0 ${boxH.toStringAsFixed(1)} re f',
            );
          } else {
            curStream.writeln(
              '0.95 0.92 0.87 rg $marginX ${boxBottom.toStringAsFixed(1)} ${(pdfW - marginX * 2).toStringAsFixed(1)} ${boxH.toStringAsFixed(1)} re f',
            );
            curStream.writeln(
              '0.90 0.36 0.00 rg $marginX ${boxBottom.toStringAsFixed(1)} 3.0 ${boxH.toStringAsFixed(1)} re f',
            );
          }
          cursorY -= 4;
          for (final wl in wrapped) {
            if (wl.isNotEmpty) {
              curStream.writeln(
                'BT /F1 10.5 Tf 0.14 0.12 0.11 rg ${(marginX + 12).toStringAsFixed(1)} ${cursorY.toStringAsFixed(1)} Td (${_escapePdfString(wl)}) Tj ET',
              );
            }
            cursorY -= 14.5;
          }
          cursorY -= 10;
        }
        continue;
      }

      // Nested bullet / ordered lists preserving hierarchy indentation
      final bulletMatch = RegExp(r'^(\s*)([-*]|\d+\.)\s+(.*)$').firstMatch(rawLine);
      if (bulletMatch != null) {
        final leadingSpaces = bulletMatch.group(1)?.length ?? 0;
        final level = (leadingSpaces ~/ 2).clamp(0, 5);
        final marker = bulletMatch.group(2) ?? '-';
        final body = _cleanInlineMarkdownForPdf(bulletMatch.group(3)?.trim() ?? '');
        final indent = marginX + 10.0 + level * 14.0;
        final bulletSymbol = marker == '-' || marker == '*'
            ? (level == 0 ? '\u00B7' : '>')
            : marker;
        final maxChars = math.max(36, 74 - level * 4);
        final wrapped = wrapLine('$bulletSymbol $body', maxChars);
        for (var wi = 0; wi < wrapped.length; wi++) {
          ensureSpace(16);
          final xPos = wi == 0 ? indent : indent + 10.0;
          curStream.writeln(
            'BT /F1 10.5 Tf 0.12 0.11 0.10 rg ${xPos.toStringAsFixed(1)} ${cursorY.toStringAsFixed(1)} Td (${_escapePdfString(wrapped[wi])}) Tj ET',
          );
          cursorY -= 14.5;
        }
        i++;
        continue;
      }

      final clean = _cleanInlineMarkdownForPdf(trimmed);
      for (final wl in wrapLine(clean, 78)) {
        ensureSpace(16);
        curStream.writeln(
          'BT /F1 10.5 Tf 0.12 0.11 0.10 rg ${marginX.toStringAsFixed(1)} ${cursorY.toStringAsFixed(1)} Td (${_escapePdfString(wl)}) Tj ET',
        );
        cursorY -= 14.5;
      }
      i++;
    }

    for (var pIdx = 0; pIdx < pageStreams.length; pIdx++) {
      final st = pageStreams[pIdx];
      st.writeln(
        'BT /F1 8.5 Tf 0.45 0.43 0.40 rg ${(pdfW - 160).toStringAsFixed(1)} 22 Td (${_escapePdfString("${nb.title} - p.${pIdx + 1}/${pageStreams.length}")}) Tj ET',
      );
      final contentBytes = latin1.encode(st.toString());
      final contentObjId = addObj(
        '<< /Length ${contentBytes.length} >>\nstream\n${st}endstream',
      );
      final pageObjId = addObj(
        '<< /Type /Page /Parent $pagesObjId 0 R '
        '/MediaBox [0 0 612 792] '
        '/Resources << /Font << /F1 $fontRegId 0 R /F2 $fontBoldId 0 R /F3 $fontMonoId 0 R /F4 $fontItalicId 0 R >> >> '
        '/Contents $contentObjId 0 R >>',
      );
      pageIds.add(pageObjId);
    }

    objects[pagesObjId - 1] =
        '<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] /Count ${pageIds.length} >>';
    final catalogObjId = addObj('<< /Type /Catalog /Pages $pagesObjId 0 R >>');
    return _assemblePdf(objects, catalogObjId);
  }

  /// Embeds high-resolution rendered RGB page slices (from Flutter's real Fraunces + LaTeX + SVG view)
  /// into a crisp paginated US Letter PDF 1.4 using pure-Dart RunLengthDecode compression (works on iOS, macOS & Web).
  static Uint8List fromRgbPageSlicesToPdfBytes({
    required String title,
    required List<({Uint8List rgbBytes, int width, int height})> pages,
  }) {
    if (pages.isEmpty) {
      return toEditorialPdfBytes(
        StudioNotebook(id: 'empty', title: title, subjectArea: 'mathematics'),
      );
    }

    final binaryObjects = <Uint8List>[];
    int addStrObj(String body) {
      binaryObjects.add(Uint8List.fromList(latin1.encode(body)));
      return binaryObjects.length;
    }

    int addStreamObj(String dictBody, Uint8List streamBytes) {
      final b = BytesBuilder()
        ..add(latin1.encode('$dictBody\nstream\n'))
        ..add(streamBytes)
        ..add(latin1.encode('\nendstream'));
      binaryObjects.add(b.toBytes());
      return binaryObjects.length;
    }

    final fontId = addStrObj(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
    );
    final pagesObjId = addStrObj('');
    final pageIds = <int>[];

    const pdfW = 612.0;
    const pdfH = 792.0;
    const marginX = 36.0;
    const marginTop = 36.0;
    const marginBottom = 42.0;
    const maxDrawW = pdfW - marginX * 2;
    const maxDrawH = pdfH - marginTop - marginBottom;

    for (var i = 0; i < pages.length; i++) {
      final pg = pages[i];
      final compressed = _packBitsEncode(pg.rgbBytes);
      final imgObjId = addStreamObj(
        '<< /Type /XObject /Subtype /Image /Width ${pg.width} /Height ${pg.height} '
        '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /RunLengthDecode /Length ${compressed.length} >>',
        compressed,
      );

      final scale = math.min(maxDrawW / pg.width, maxDrawH / pg.height);
      final drawW = pg.width * scale;
      final drawH = pg.height * scale;
      final drawX = (pdfW - drawW) * 0.5;
      final drawY = pdfH - marginTop - drawH;

      final stream = StringBuffer()
        ..writeln('0.988 0.976 0.949 rg 0 0 612 792 re f')
        ..writeln(
          'q ${drawW.toStringAsFixed(2)} 0 0 ${drawH.toStringAsFixed(2)} '
          '${drawX.toStringAsFixed(2)} ${drawY.toStringAsFixed(2)} cm /Im0 Do Q',
        )
        ..writeln(
          'BT /F1 8.5 Tf 0.45 0.43 0.40 rg ${(pdfW - 170).toStringAsFixed(1)} 20 Td '
          '(${_escapePdfString("$title - p.${i + 1}/${pages.length}")}) Tj ET',
        );
      final streamBytes = Uint8List.fromList(latin1.encode(stream.toString()));
      final contentId = addStreamObj(
        '<< /Length ${streamBytes.length} >>',
        streamBytes,
      );

      final pageId = addStrObj(
        '<< /Type /Page /Parent $pagesObjId 0 R /MediaBox [0 0 612 792] '
        '/Resources << /Font << /F1 $fontId 0 R >> /XObject << /Im0 $imgObjId 0 R >> >> '
        '/Contents $contentId 0 R >>',
      );
      pageIds.add(pageId);
    }

    binaryObjects[pagesObjId - 1] = Uint8List.fromList(
      latin1.encode(
        '<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] /Count ${pageIds.length} >>',
      ),
    );
    final catalogId = addStrObj(
      '<< /Type /Catalog /Pages $pagesObjId 0 R >>',
    );
    return _assembleBinaryPdf(binaryObjects, catalogId);
  }

  /// Pure-Dart PDF RunLengthDecode (PackBits) encoder — compresses paper margins 10-25x losslessly.
  static Uint8List _packBitsEncode(Uint8List src) {
    final out = BytesBuilder(copy: false);
    final n = src.length;
    var i = 0;
    while (i < n) {
      // Check for a run of >= 3 identical bytes
      var runLen = 1;
      while (i + runLen < n &&
          runLen < 128 &&
          src[i + runLen] == src[i]) {
        runLen++;
      }
      if (runLen >= 3) {
        out.addByte(257 - runLen);
        out.addByte(src[i]);
        i += runLen;
      } else {
        final litStart = i;
        i++;
        while (i < n && (i - litStart) < 128) {
          if (i + 2 < n && src[i] == src[i + 1] && src[i] == src[i + 2]) {
            break;
          }
          i++;
        }
        final litLen = i - litStart;
        out.addByte(litLen - 1);
        out.add(Uint8List.sublistView(src, litStart, i));
      }
    }
    out.addByte(128); // EOD marker required by PDF RunLengthDecode
    return out.toBytes();
  }

  static Uint8List _assembleBinaryPdf(List<Uint8List> objects, int catalogObjId) {
    final out = BytesBuilder(copy: false);
    void writeStr(String s) => out.add(latin1.encode(s));

    writeStr('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n');
    final offsets = <int>[0];
    for (var i = 0; i < objects.length; i++) {
      offsets.add(out.length);
      writeStr('${i + 1} 0 obj\n');
      out.add(objects[i]);
      writeStr('\nendobj\n');
    }
    final xrefOffset = out.length;
    writeStr('xref\n0 ${objects.length + 1}\n');
    writeStr('0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      writeStr('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    writeStr(
      'trailer\n<< /Size ${objects.length + 1} /Root $catalogObjId 0 R >>\n'
      'startxref\n$xrefOffset\n%%EOF\n',
    );
    return out.toBytes();
  }

  static String _cleanInlineMarkdownForPdf(String s) {
    // Convert inline $...$ spans cleanly without printing raw dollar signs
    final replacedMath = s.replaceAllMapped(
      RegExp(r'\$([^\$]+)\$'),
      (m) => _formatLatexForPdf(m.group(1) ?? ''),
    );
    return _stripMdFormatting(replacedMath);
  }

  /// Converts common LaTeX math commands into clean readable WinAnsi notation for fallback text PDFs.
  static String _formatLatexForPdf(String latex) {
    var s = latex.trim();
    if (s.isEmpty) return '';
    // \hat{y} -> y^, \bar{x} -> x_, \vec{v} -> v->
    s = s.replaceAllMapped(RegExp(r'\\hat\{([^}]+)\}'), (m) => '${m.group(1)}^');
    s = s.replaceAllMapped(RegExp(r'\\bar\{([^}]+)\}'), (m) => '${m.group(1)}_bar');
    s = s.replaceAllMapped(RegExp(r'\\vec\{([^}]+)\}'), (m) => '${m.group(1)}');
    s = s.replaceAllMapped(RegExp(r'\\mathbb\{([^}]+)\}'), (m) => '${m.group(1)}');
    s = s.replaceAllMapped(RegExp(r'\\text\{([^}]+)\}'), (m) => '${m.group(1)}');
    s = s.replaceAllMapped(
      RegExp(r'\\frac\{([^{}]+)\}\{([^{}]+)\}'),
      (m) => '(${m.group(1)})/(${m.group(2)})',
    );
    const replacements = <String, String>{
      r'\cdot': ' · ',
      r'\times': ' × ',
      r'\pm': ' ± ',
      r'\to': ' -> ',
      r'\rightarrow': ' -> ',
      r'\Rightarrow': ' => ',
      r'\leq': ' <= ',
      r'\geq': ' >= ',
      r'\neq': ' != ',
      r'\approx': ' ~= ',
      r'\infty': 'inf',
      r'\partial': 'd',
      r'\nabla': 'grad ',
      r'\sum': 'Sum',
      r'\int': 'Int',
      r'\alpha': 'alpha',
      r'\beta': 'beta',
      r'\gamma': 'gamma',
      r'\delta': 'delta',
      r'\epsilon': 'eps',
      r'\varepsilon': 'eps',
      r'\theta': 'theta',
      r'\lambda': 'lambda',
      r'\mu': 'mu',
      r'\pi': 'pi',
      r'\rho': 'rho',
      r'\sigma': 'sigma',
      r'\omega': 'omega',
      r'\,': ' ',
      r'\;': ' ',
      r'\left': '',
      r'\right': '',
    };
    for (final entry in replacements.entries) {
      s = s.replaceAll(entry.key, entry.value);
    }
    s = s.replaceAll('{', '').replaceAll('}', '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  /// Renders basic inline `<svg>` primitives (`line`, `rect`, `circle`, `polyline`, `text`)
  /// directly as real vector paths in the PDF content stream (no `[Diagrama vectorial SVG]` stub!).
  static void _renderSvgPrimitivesToPdfStream(
    StringBuffer stream,
    String svg, {
    required double left,
    required double bottom,
    required double width,
    required double height,
  }) {
    // Draw subtle diagram frame
    stream.writeln(
      '0.996 0.992 0.980 rg ${left.toStringAsFixed(1)} ${bottom.toStringAsFixed(1)} '
      '${width.toStringAsFixed(1)} ${height.toStringAsFixed(1)} re f',
    );
    stream.writeln(
      '0.84 0.80 0.74 RG 0.7 w ${left.toStringAsFixed(1)} ${bottom.toStringAsFixed(1)} '
      '${width.toStringAsFixed(1)} ${height.toStringAsFixed(1)} re S',
    );

    var vbX = 0.0;
    var vbY = 0.0;
    var vbW = 400.0;
    var vbH = 220.0;
    final vbMatch = RegExp(
      r'viewBox\s*=\s*"([^"]+)"',
      caseSensitive: false,
    ).firstMatch(svg);
    if (vbMatch != null) {
      final nums = vbMatch
          .group(1)!
          .trim()
          .split(RegExp(r'[\s,]+'))
          .map(double.tryParse)
          .whereType<double>()
          .toList();
      if (nums.length == 4 && nums[2] > 0 && nums[3] > 0) {
        vbX = nums[0];
        vbY = nums[1];
        vbW = nums[2];
        vbH = nums[3];
      }
    }

    const pad = 10.0;
    final scale = math.min((width - pad * 2) / vbW, (height - pad * 2) / vbH);
    final ox = left + (width - vbW * scale) * 0.5;
    final oy = bottom + (height - vbH * scale) * 0.5;
    double tx(double x) => ox + (x - vbX) * scale;
    double ty(double y) => oy + (vbH - (y - vbY)) * scale;

    double? attrNum(String attrs, String name) {
      final m = RegExp('$name\\s*=\\s*"([^"]+)"').firstMatch(attrs);
      return m == null ? null : double.tryParse(m.group(1)!.replaceAll('px', '').trim());
    }

    stream.writeln('0.14 0.22 0.36 RG 0.14 0.22 0.36 rg 1.0 w');

    // <line x1 y1 x2 y2 />
    for (final m in RegExp(r'<line\b([^>]*)/?>', caseSensitive: false).allMatches(svg)) {
      final a = m.group(1) ?? '';
      final x1 = attrNum(a, 'x1');
      final y1 = attrNum(a, 'y1');
      final x2 = attrNum(a, 'x2');
      final y2 = attrNum(a, 'y2');
      if (x1 != null && y1 != null && x2 != null && y2 != null) {
        stream.writeln(
          '${tx(x1).toStringAsFixed(1)} ${ty(y1).toStringAsFixed(1)} m '
          '${tx(x2).toStringAsFixed(1)} ${ty(y2).toStringAsFixed(1)} l S',
        );
      }
    }

    // <rect x y width height />
    for (final m in RegExp(r'<rect\b([^>]*)/?>', caseSensitive: false).allMatches(svg)) {
      final a = m.group(1) ?? '';
      final x = attrNum(a, 'x') ?? 0;
      final y = attrNum(a, 'y') ?? 0;
      final w = attrNum(a, 'width');
      final h = attrNum(a, 'height');
      if (w != null && h != null && w < vbW * 0.96) {
        stream.writeln(
          '${tx(x).toStringAsFixed(1)} ${ty(y + h).toStringAsFixed(1)} '
          '${(w * scale).toStringAsFixed(1)} ${(h * scale).toStringAsFixed(1)} re S',
        );
      }
    }

    // <circle cx cy r />
    for (final m in RegExp(r'<circle\b([^>]*)/?>', caseSensitive: false).allMatches(svg)) {
      final a = m.group(1) ?? '';
      final cx = attrNum(a, 'cx');
      final cy = attrNum(a, 'cy');
      final r = attrNum(a, 'r');
      if (cx != null && cy != null && r != null && r > 0) {
        final px = tx(cx);
        final py = ty(cy);
        final pr = (r * scale).clamp(1.2, 60.0);
        final k = pr * 0.5523;
        stream.writeln(
          '0.88 0.36 0.00 rg '
          '${(px + pr).toStringAsFixed(1)} ${py.toStringAsFixed(1)} m '
          '${(px + pr).toStringAsFixed(1)} ${(py + k).toStringAsFixed(1)} '
          '${(px + k).toStringAsFixed(1)} ${(py + pr).toStringAsFixed(1)} '
          '${px.toStringAsFixed(1)} ${(py + pr).toStringAsFixed(1)} c '
          '${(px - k).toStringAsFixed(1)} ${(py + pr).toStringAsFixed(1)} '
          '${(px - pr).toStringAsFixed(1)} ${(py + k).toStringAsFixed(1)} '
          '${(px - pr).toStringAsFixed(1)} ${py.toStringAsFixed(1)} c '
          '${(px - pr).toStringAsFixed(1)} ${(py - k).toStringAsFixed(1)} '
          '${(px - k).toStringAsFixed(1)} ${(py - pr).toStringAsFixed(1)} '
          '${px.toStringAsFixed(1)} ${(py - pr).toStringAsFixed(1)} c '
          '${(px + k).toStringAsFixed(1)} ${(py - pr).toStringAsFixed(1)} '
          '${(px + pr).toStringAsFixed(1)} ${(py - k).toStringAsFixed(1)} '
          '${(px + pr).toStringAsFixed(1)} ${py.toStringAsFixed(1)} c f',
        );
      }
    }

    // <polyline / polygon points="..." />
    for (final m in RegExp(
      r'<(polyline|polygon)\b([^>]*)/?>',
      caseSensitive: false,
    ).allMatches(svg)) {
      final tag = m.group(1)?.toLowerCase() ?? 'polyline';
      final a = m.group(2) ?? '';
      final ptsM = RegExp(r'points\s*=\s*"([^"]+)"').firstMatch(a);
      if (ptsM == null) continue;
      final nums = ptsM
          .group(1)!
          .trim()
          .split(RegExp(r'[\s,]+'))
          .map(double.tryParse)
          .whereType<double>()
          .toList();
      if (nums.length >= 4) {
        stream.writeln(
          '0.14 0.22 0.36 RG ${tx(nums[0]).toStringAsFixed(1)} ${ty(nums[1]).toStringAsFixed(1)} m',
        );
        for (var j = 2; j + 1 < nums.length; j += 2) {
          stream.writeln(
            '${tx(nums[j]).toStringAsFixed(1)} ${ty(nums[j + 1]).toStringAsFixed(1)} l',
          );
        }
        stream.writeln(tag == 'polygon' ? 'h S' : 'S');
      }
    }

    // <text x y>...</text>
    for (final m in RegExp(
      r'<text\b([^>]*)>([^<]*)</text>',
      caseSensitive: false,
    ).allMatches(svg)) {
      final a = m.group(1) ?? '';
      final label = (m.group(2) ?? '').trim();
      final x = attrNum(a, 'x');
      final y = attrNum(a, 'y');
      if (label.isNotEmpty && x != null && y != null) {
        stream.writeln(
          'BT /F1 8.5 Tf 0.14 0.13 0.12 rg ${tx(x).toStringAsFixed(1)} ${ty(y).toStringAsFixed(1)} Td (${_escapePdfString(label)}) Tj ET',
        );
      }
    }
  }

  static String _stripMdFormatting(String s) => s
      .replaceAll('**', '')
      .replaceAll('__', '')
      .replaceAll('`', '');

  /// Pure-Dart vector PDF 1.4 generator for US Letter pages (72 dpi points: 612 x 792 pt).
  static Uint8List toVectorPdfBytes(StudioNotebook nb) {
    final objects = <String>[];
    int addObj(String body) {
      objects.add(body);
      return objects.length;
    }

    final fontObjId = addObj(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
    );
    final extGStateObjId = addObj(
      '<< /GS0 << /Type /ExtGState /CA 1.0 /ca 1.0 >> '
      '/GS1 << /Type /ExtGState /CA 0.35 /ca 0.35 >> >>',
    );
    final pagesObjId = addObj(''); // placeholder filled later
    final pageIds = <int>[];

    final pages = nb.pages.isEmpty
        ? [NotebookPage(id: 'empty', notebookId: nb.id, pageIndex: 0)]
        : nb.pages;

    for (final page in pages) {
      final isLandscape = page.orientation == PageOrientation.landscape;
      final pdfW = isLandscape ? 792.0 : 612.0;
      final pdfH = isLandscape ? 612.0 : 792.0;
      final sx = pdfW / page.width;
      final sy = pdfH / page.height;

      final stream = StringBuffer();
      // Cream paper background
      stream.writeln('0.988 0.976 0.949 rg 0 0 ${pdfW.toStringAsFixed(1)} ${pdfH.toStringAsFixed(1)} re f');

      // Subtle paper template grid/lines
      if (page.template == PaperTemplate.gridFine ||
          page.template == PaperTemplate.gridMedium) {
        final step = (page.template == PaperTemplate.gridFine ? 20.0 : 32.0) * sx;
        stream.writeln('0.88 0.86 0.82 RG 0.4 w');
        for (double x = step; x < pdfW; x += step) {
          stream.writeln('${x.toStringAsFixed(1)} 0 m ${x.toStringAsFixed(1)} ${pdfH.toStringAsFixed(1)} l S');
        }
        for (double y = step; y < pdfH; y += step) {
          stream.writeln('0 ${y.toStringAsFixed(1)} m ${pdfW.toStringAsFixed(1)} ${y.toStringAsFixed(1)} l S');
        }
      } else if (page.template == PaperTemplate.ruled) {
        stream.writeln('0.88 0.86 0.82 RG 0.5 w');
        for (double y = 64; y < pdfH - 36; y += 22.5) {
          stream.writeln('32 ${y.toStringAsFixed(1)} m ${(pdfW - 32).toStringAsFixed(1)} ${y.toStringAsFixed(1)} l S');
        }
      }

      // Draw strokes (translucent highlighters first, then opaque pens)
      stream.writeln('1 J 1 j');
      final ordered = [
        ...page.strokes.where((s) => s.isHighlighter),
        ...page.strokes.where((s) => !s.isHighlighter),
      ];
      for (final s in ordered) {
        if (s.points.isEmpty) continue;
        stream.writeln(s.isHighlighter ? '/GS1 gs' : '/GS0 gs');
        final c = s.color;
        final r = ((c.r * 255).round() / 255.0).toStringAsFixed(3);
        final g = ((c.g * 255).round() / 255.0).toStringAsFixed(3);
        final b = ((c.b * 255).round() / 255.0).toStringAsFixed(3);
        final lw = (s.baseWidth * (s.isHighlighter ? 2.8 : 0.85) * sx)
            .clamp(0.5, 24.0)
            .toStringAsFixed(2);
        stream.writeln('$r $g $b RG $lw w');
        final p0 = s.points.first;
        final x0 = (p0.x * sx).toStringAsFixed(2);
        final y0 = (pdfH - p0.y * sy).toStringAsFixed(2);
        stream.writeln('$x0 $y0 m');
        if (s.points.length == 1) {
          stream.writeln('${(p0.x * sx + 0.5).toStringAsFixed(2)} $y0 l S');
        } else {
          for (var i = 1; i < s.points.length; i++) {
            final pt = s.points[i];
            stream.writeln(
              '${(pt.x * sx).toStringAsFixed(2)} ${(pdfH - pt.y * sy).toStringAsFixed(2)} l',
            );
          }
          stream.writeln('S');
        }
      }
      stream.writeln('/GS0 gs');

      // Render text / LaTeX objects cleanly
      for (final ob in page.objects) {
        final rawText = (ob.data['text'] ??
                ob.data['latex'] ??
                ob.data['marginal_note'] ??
                '')
            .toString()
            .trim();
        if (rawText.isEmpty) continue;
        final tx = (ob.x * sx).clamp(24.0, pdfW - 80.0);
        final ty = (pdfH - ob.y * sy - 14.0).clamp(28.0, pdfH - 24.0);
        final escaped = _escapePdfString(rawText.replaceAll('\n', ' '));
        stream.writeln(
          'BT /F1 11 Tf 0.12 0.11 0.10 rg ${tx.toStringAsFixed(1)} ${ty.toStringAsFixed(1)} Td ($escaped) Tj ET',
        );
      }

      // Page footer
      stream.writeln(
        'BT /F1 9 Tf 0.45 0.43 0.40 rg ${(pdfW - 140).toStringAsFixed(1)} 18 Td (${_escapePdfString("${nb.title} - p.${page.pageIndex + 1}")}) Tj ET',
      );

      final contentBytes = latin1.encode(stream.toString());
      final contentObjId = addObj(
        '<< /Length ${contentBytes.length} >>\nstream\n${stream}endstream',
      );
      final pageObjId = addObj(
        '<< /Type /Page /Parent $pagesObjId 0 R '
        '/MediaBox [0 0 ${pdfW.toStringAsFixed(0)} ${pdfH.toStringAsFixed(0)}] '
        '/Resources << /Font << /F1 $fontObjId 0 R >> /ExtGState $extGStateObjId 0 R >> '
        '/Contents $contentObjId 0 R >>',
      );
      pageIds.add(pageObjId);
    }

    objects[pagesObjId - 1] =
        '<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] /Count ${pageIds.length} >>';
    final catalogObjId = addObj('<< /Type /Catalog /Pages $pagesObjId 0 R >>');
    return _assemblePdf(objects, catalogObjId);
  }

  static Uint8List _assemblePdf(List<String> objects, int catalogObjId) {
    final out = BytesBuilder();
    void writeStr(String s) => out.add(latin1.encode(s));

    writeStr('%PDF-1.4\n');
    final offsets = <int>[0];
    for (var i = 0; i < objects.length; i++) {
      offsets.add(out.length);
      writeStr('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
    }
    final xrefOffset = out.length;
    writeStr('xref\n0 ${objects.length + 1}\n');
    writeStr('0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      writeStr('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    writeStr(
      'trailer\n<< /Size ${objects.length + 1} /Root $catalogObjId 0 R >>\n'
      'startxref\n$xrefOffset\n%%EOF\n',
    );
    return out.toBytes();
  }

  static String _escapeTexText(String s) => s
      .replaceAll('&', r'\&')
      .replaceAll('%', r'\%')
      .replaceAll('#', r'\#')
      .replaceAll('_', r'\_');

  /// Escapes strings for PDF WinAnsiEncoding (preserving Latin-1/Spanish accents like áéíóúñ¿¡).
  static String _escapePdfString(String s) {
    final sb = StringBuffer();
    for (final rune in s.runes) {
      if (rune == 0x28 || rune == 0x29 || rune == 0x5C) {
        sb.write('\\${String.fromCharCode(rune)}');
      } else if ((rune >= 32 && rune <= 126) || (rune >= 160 && rune <= 255)) {
        sb.writeCharCode(rune);
      } else {
        // Common typographic / math fallbacks into WinAnsi / ASCII
        switch (rune) {
          case 0x2013 || 0x2014:
            sb.write('-');
          case 0x2018 || 0x2019:
            sb.write("'");
          case 0x201C || 0x201D:
            sb.write('"');
          case 0x2026:
            sb.write('...');
          case 0x2022 || 0x00B7:
            sb.writeCharCode(0xB7);
          case 0x2192:
            sb.write('->');
          case 0x2194:
            sb.write('<->');
          case 0x2202:
            sb.write('d');
          default:
            sb.write(' ');
        }
      }
    }
    return sb.toString();
  }
}
