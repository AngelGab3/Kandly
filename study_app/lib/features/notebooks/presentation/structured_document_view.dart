import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/platform/file_picker_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/latex_macros.dart';
import '../../session/presentation/math_markdown_text.dart';
import '../data/notebook_exporter.dart';
import '../domain/notebook_models.dart';

/// Editorial Structured Document View ("Documento Editorial") paired with the handwritten canvas.
/// Renders headings, unified Definición/Teorema/Nota de apoyo callouts, nested branching lists,
/// real `flutter_math_fork` LaTeX, and inline SVG vector diagrams — editable in-app and exportable
/// to true visually-rendered PDF (Fraunces + rendered LaTeX + real SVG), Markdown, or LaTeX.
class StructuredDocumentView extends StatefulWidget {
  const StructuredDocumentView({
    super.key,
    required this.notebook,
    required this.markdown,
    required this.busy,
    this.mode = EditorialDocumentMode.faithfulClean,
    this.onModeChanged,
    required this.onConvertActivePage,
    required this.onConvertFullNotebook,
    required this.onSaveEditedMarkdown,
  });

  final StudioNotebook notebook;
  final String markdown;
  final bool busy;
  final EditorialDocumentMode mode;
  final ValueChanged<EditorialDocumentMode>? onModeChanged;
  final VoidCallback onConvertActivePage;
  final VoidCallback onConvertFullNotebook;
  final ValueChanged<String> onSaveEditedMarkdown;

  @override
  State<StructuredDocumentView> createState() => _StructuredDocumentViewState();
}

class _StructuredDocumentViewState extends State<StructuredDocumentView> {
  final GlobalKey _renderBoundaryKey = GlobalKey();
  bool _editing = false;
  bool _exportingPdf = false;
  late TextEditingController _editorCtrl;

  @override
  void initState() {
    super.initState();
    _editorCtrl = TextEditingController(text: widget.markdown);
  }

  @override
  void didUpdateWidget(covariant StructuredDocumentView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markdown != widget.markdown && !_editing) {
      _editorCtrl.text = widget.markdown;
    }
  }

  @override
  void dispose() {
    _editorCtrl.dispose();
    super.dispose();
  }

  /// Captures the actual rendered Flutter editorial layout (Fraunces, Inter, `Math.tex`, `SvgPicture`,
  /// unified callouts, nested lists) and slices it into crisp US Letter pages embedded in PDF 1.4.
  Future<Uint8List?> _captureRenderedEditorialPdfBytes() async {
    if (_editing) return null;
    final ctx = _renderBoundaryKey.currentContext;
    if (ctx == null) return null;
    final renderObj = ctx.findRenderObject();
    if (renderObj is! RenderRepaintBoundary) return null;

    try {
      const pixelRatio = 1.85;
      final image = await renderObj.toImage(pixelRatio: pixelRatio);
      try {
        final rawRgba = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        if (rawRgba == null) return null;
        final w = image.width;
        final h = image.height;
        if (w <= 0 || h <= 0) return null;

        final rgbaBytes = rawRgba.buffer.asUint8List();
        // Match US Letter printable ratio (540 x 714 pt) cleanly
        final sliceH = math.max(120, (w * (714.0 / 540.0)).round());
        final slices = <({Uint8List rgbBytes, int width, int height})>[];

        var yStart = 0;
        while (yStart < h) {
          final curH = math.min(sliceH, h - yStart);
          final rgb = Uint8List(w * curH * 3);
          var outIdx = 0;
          for (var y = yStart; y < yStart + curH; y++) {
            final rowStart = y * w * 4;
            for (var x = 0; x < w; x++) {
              final p = rowStart + x * 4;
              rgb[outIdx++] = rgbaBytes[p];
              rgb[outIdx++] = rgbaBytes[p + 1];
              rgb[outIdx++] = rgbaBytes[p + 2];
            }
          }
          slices.add((rgbBytes: rgb, width: w, height: curH));
          yStart += curH;
        }

        return NotebookExporter.fromRgbPageSlicesToPdfBytes(
          title: widget.notebook.title,
          pages: slices,
        );
      } finally {
        image.dispose();
      }
    } catch (_) {
      return null;
    }
  }

  Future<void> _exportFile(String ext) async {
    final md = _editing ? _editorCtrl.text : widget.markdown;
    late Uint8List bytes;
    late String mime;
    if (ext == 'md') {
      bytes = Uint8List.fromList(utf8.encode(md));
      mime = 'text/markdown';
    } else if (ext == 'tex') {
      final tex = NotebookExporter.toLatex(widget.notebook, overrideMarkdown: md);
      bytes = Uint8List.fromList(utf8.encode(tex));
      mime = 'application/x-tex';
    } else {
      setState(() => _exportingPdf = true);
      try {
        // Prefer true visual rendered PDF (real LaTeX, real SVG, real Fraunces/Inter!)
        final rendered = await _captureRenderedEditorialPdfBytes();
        bytes = rendered ??
            NotebookExporter.toEditorialPdfBytes(
              widget.notebook,
              overrideMarkdown: md,
            );
      } finally {
        if (mounted) setState(() => _exportingPdf = false);
      }
      mime = 'application/pdf';
    }
    final filename = NotebookExporter.safeFilename(widget.notebook.title, ext);
    final ok = await saveExportFileBytes(
      filename: filename,
      bytes: bytes,
      mimeType: mime,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Exportado: $filename'
              : 'No se pudo abrir el diálogo de exportación en este dispositivo.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final hasContent = widget.markdown.trim().isNotEmpty;

    return Container(
      color: k.surface,
      child: Column(
        children: [
          // Editorial action bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: k.surfaceRaised,
              border: Border(bottom: BorderSide(color: k.borderSubtle)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (widget.onModeChanged != null) ...[
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: k.surfaceSunken,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: k.borderSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final m in EditorialDocumentMode.values)
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onModeChanged!(m);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 130),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: widget.mode == m
                                      ? k.surfaceRaised
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  m.label,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: widget.mode == m
                                        ? k.accentInk
                                        : k.inkSecondary,
                                    fontWeight: widget.mode == m
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  FilledButton.icon(
                    onPressed: widget.busy ? null : widget.onConvertActivePage,
                    icon: const Icon(CupertinoIcons.sparkles, size: 15),
                    label: const Text('Convertir esta página'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: widget.busy ? null : widget.onConvertFullNotebook,
                    icon: const Icon(CupertinoIcons.doc_text_search, size: 15),
                    label: const Text('Todo el cuaderno'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      if (_editing) {
                        widget.onSaveEditedMarkdown(_editorCtrl.text);
                        setState(() => _editing = false);
                      } else {
                        _editorCtrl.text = widget.markdown;
                        setState(() => _editing = true);
                      }
                    },
                    icon: Icon(
                      _editing
                          ? CupertinoIcons.checkmark
                          : CupertinoIcons.pencil,
                      size: 15,
                    ),
                    label: Text(_editing ? 'Guardar cambios' : 'Editar'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: (hasContent && !_exportingPdf)
                        ? () => _exportFile('pdf')
                        : null,
                    icon: const Icon(CupertinoIcons.doc_fill, size: 15),
                    label: Text(_exportingPdf ? 'Generando…' : 'PDF'),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: hasContent ? () => _exportFile('md') : null,
                    icon: const Icon(CupertinoIcons.doc_plaintext, size: 15),
                    label: const Text('.md'),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: hasContent ? () => _exportFile('tex') : null,
                    icon: const Icon(
                      CupertinoIcons.chevron_left_slash_chevron_right,
                      size: 15,
                    ),
                    label: const Text('.tex'),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Copiar LaTeX al portapapeles',
                    onPressed: hasContent
                        ? () {
                            final tex = NotebookExporter.toLatex(
                              widget.notebook,
                              overrideMarkdown: widget.markdown,
                            );
                            Clipboard.setData(ClipboardData(text: tex));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Documento LaTeX copiado al portapapeles.',
                                ),
                              ),
                            );
                          }
                        : null,
                    icon: Icon(
                      CupertinoIcons.doc_on_clipboard,
                      color: k.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (widget.busy || _exportingPdf)
            LinearProgressIndicator(color: k.accent),

          Expanded(
            child: _editing
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 820),
                        child: TextField(
                          controller: _editorCtrl,
                          maxLines: null,
                          expands: true,
                          textAlignVertical: TextAlignVertical.top,
                          style: AppTheme.monoData(context, fontSize: 14),
                          decoration: const InputDecoration(
                            hintText:
                                '# Título\n\n- Tipos\n  - Supervisado\n\n> **Nota de apoyo:** ...\n\n\$\$\\hat{y} = mx + b\$\$',
                          ),
                        ),
                      ),
                    ),
                  )
                : !hasContent
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: k.accentSoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                CupertinoIcons.doc_richtext,
                                size: 28,
                                color: k.accentInk,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Documento Editorial con LaTeX',
                              style: textTheme.headlineMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Modo "${widget.mode.label}": ${widget.mode.description}',
                              style: textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: widget.busy
                                  ? null
                                  : widget.onConvertActivePage,
                              icon: const Icon(
                                CupertinoIcons.sparkles,
                                size: 16,
                              ),
                              label: const Text('Transformar página actual'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 60),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: Container(
                          decoration: BoxDecoration(
                            color: k.surfaceRaised,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: k.borderSubtle),
                            boxShadow: k.elevationCard,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(17),
                            child: RepaintBoundary(
                              key: _renderBoundaryKey,
                              child: Container(
                                color: k.surfaceRaised,
                                padding: const EdgeInsets.all(30),
                                child: EditorialMarkdownRenderer(
                                  markdown: widget.markdown,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Public renderer for Structured Editorial Markdown with unified `>` callouts,
/// nested hierarchical bullet trees, display & inline LaTeX, and inline SVG diagrams.
class EditorialMarkdownRenderer extends StatelessWidget {
  const EditorialMarkdownRenderer({super.key, required this.markdown});

  final String markdown;

  /// Exposed parser for unit tests to verify callout unification and nested list hierarchy.
  static List<EditorialDocBlock> parseBlocks(String raw) {
    final blocks = <EditorialDocBlock>[];
    final lines = raw.split('\n');
    var i = 0;

    // Skip optional YAML frontmatter
    if (lines.isNotEmpty && lines.first.trim() == '---') {
      i = 1;
      while (i < lines.length && lines[i].trim() != '---') {
        i++;
      }
      if (i < lines.length) i++;
    }

    final bulletRe = RegExp(r'^(\s*)([-*]|\d+\.)\s+(.*)$');

    while (i < lines.length) {
      final rawLine = lines[i];
      final line = rawLine.trim();
      if (line.isEmpty) {
        i++;
        continue;
      }
      if (line == '---' || line == '***') {
        blocks.add(const EditorialDocBlock(EditorialBlockKind.divider, ''));
        i++;
        continue;
      }
      if (line.startsWith('<svg')) {
        final buf = StringBuffer(rawLine);
        while (!buf.toString().contains('</svg>') && i + 1 < lines.length) {
          i++;
          buf.writeln();
          buf.write(lines[i]);
        }
        blocks.add(EditorialDocBlock(EditorialBlockKind.svg, buf.toString()));
        i++;
        continue;
      }
      if (line.startsWith(r'$$')) {
        if (line.length > 4 && line.endsWith(r'$$')) {
          blocks.add(
            EditorialDocBlock(
              EditorialBlockKind.displayMath,
              line.substring(2, line.length - 2).trim(),
            ),
          );
          i++;
          continue;
        }
        final buf = StringBuffer();
        final restFirst = line.substring(2).trim();
        if (restFirst.isNotEmpty) buf.writeln(restFirst);
        i++;
        while (i < lines.length && !lines[i].trim().endsWith(r'$$')) {
          buf.writeln(lines[i]);
          i++;
        }
        if (i < lines.length) {
          final last = lines[i].trim();
          final beforeClose = last.substring(0, last.length - 2).trim();
          if (beforeClose.isNotEmpty) buf.writeln(beforeClose);
          i++;
        }
        blocks.add(
          EditorialDocBlock(
            EditorialBlockKind.displayMath,
            buf.toString().trim(),
          ),
        );
        continue;
      }
      if (line.startsWith('# ')) {
        blocks.add(
          EditorialDocBlock(EditorialBlockKind.h1, line.substring(2).trim()),
        );
        i++;
        continue;
      }
      if (line.startsWith('## ')) {
        blocks.add(
          EditorialDocBlock(EditorialBlockKind.h2, line.substring(3).trim()),
        );
        i++;
        continue;
      }
      if (line.startsWith('### ')) {
        blocks.add(
          EditorialDocBlock(EditorialBlockKind.h3, line.substring(4).trim()),
        );
        i++;
        continue;
      }

      // Unified blockquote callout: consumes consecutive lines starting with `>` (including bare `>`)
      if (line.startsWith('>')) {
        final calloutParts = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          var content = lines[i].trim().substring(1);
          if (content.startsWith(' ')) content = content.substring(1);
          calloutParts.add(content.trimRight());
          i++;
        }
        final joined = calloutParts
            .join('\n')
            .replaceAll(RegExp(r'\n{3,}'), '\n\n')
            .trim();
        if (joined.isNotEmpty) {
          blocks.add(EditorialDocBlock(EditorialBlockKind.callout, joined));
        }
        continue;
      }

      // Nested bullet / ordered list block preserving exact indentation hierarchy
      if (bulletRe.hasMatch(rawLine)) {
        final items = <EditorialListItem>[];
        while (i < lines.length) {
          final m = bulletRe.firstMatch(lines[i]);
          if (m == null) break;
          final spaces = (m.group(1) ?? '').replaceAll('\t', '  ').length;
          final marker = m.group(2) ?? '-';
          final text = (m.group(3) ?? '').trim();
          items.add(
            EditorialListItem(
              level: (spaces ~/ 2).clamp(0, 5),
              ordered: marker != '-' && marker != '*',
              marker: marker,
              text: text,
            ),
          );
          i++;
        }
        blocks.add(
          EditorialDocBlock(
            EditorialBlockKind.bulletList,
            '',
            listItems: items,
          ),
        );
        continue;
      }

      final para = StringBuffer(line);
      while (i + 1 < lines.length) {
        final nextRaw = lines[i + 1];
        final next = nextRaw.trim();
        if (next.isEmpty ||
            next.startsWith('#') ||
            next.startsWith('>') ||
            next.startsWith(r'$$') ||
            next.startsWith('<svg') ||
            next == '---' ||
            bulletRe.hasMatch(nextRaw)) {
          break;
        }
        i++;
        para.write(' $next');
      }
      blocks.add(
        EditorialDocBlock(EditorialBlockKind.paragraph, para.toString()),
      );
      i++;
    }
    return blocks;
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final blocks = parseBlocks(markdown);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final block in blocks) ...[
          _buildBlock(context, block, k, textTheme),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildBlock(
    BuildContext context,
    EditorialDocBlock block,
    KandlyTheme k,
    TextTheme textTheme,
  ) {
    switch (block.kind) {
      case EditorialBlockKind.h1:
        return Text(block.content, style: textTheme.headlineLarge);
      case EditorialBlockKind.h2:
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            block.content,
            style: textTheme.headlineMedium?.copyWith(
              fontFamily: AppTheme.fontDisplay,
            ),
          ),
        );
      case EditorialBlockKind.h3:
        return Text(block.content, style: textTheme.titleLarge);
      case EditorialBlockKind.divider:
        return Divider(color: k.borderSubtle, height: 24);
      case EditorialBlockKind.displayMath:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: k.surfaceSecondary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: k.borderSubtle),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Math.tex(
              expandStudyMacros(block.content),
              mathStyle: MathStyle.display,
              textStyle: textTheme.bodyLarge?.copyWith(
                fontSize: 18,
                color: k.inkPrimary,
              ),
              onErrorFallback: (_) => Text(
                block.content,
                style: AppTheme.monoData(context),
              ),
            ),
          ),
        );
      case EditorialBlockKind.svg:
        final validSvg =
            block.content.contains('<svg') && block.content.contains('</svg>');
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: k.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: k.borderSubtle),
          ),
          child: SizedBox(
            height: 220,
            child: validSvg
                ? SvgPicture.string(
                    block.content,
                    fit: BoxFit.contain,
                    placeholderBuilder: (_) => Center(
                      child: Icon(
                        CupertinoIcons.graph_square,
                        color: k.inkMuted,
                        size: 28,
                      ),
                    ),
                  )
                : Center(
                    child: Text(
                      'Diagrama vectorial no disponible',
                      style: textTheme.bodySmall?.copyWith(color: k.inkMuted),
                    ),
                  ),
          ),
        );
      case EditorialBlockKind.callout:
        final lower = block.content.toLowerCase();
        final isSupportNote = lower.contains('nota de apoyo');
        final isTheorem =
            lower.contains('teorema') ||
            lower.contains('theorem') ||
            lower.contains('proposici');
        final isDef =
            lower.contains('definici') || lower.contains('definition');
        final bg = isSupportNote
            ? k.lavenderSurface
            : (isTheorem
                  ? k.accentSoft
                  : (isDef ? k.sageSurface : k.butterSurface));
        final border = isSupportNote
            ? k.secondary
            : (isTheorem ? k.accent : (isDef ? k.success : k.warning));
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg.withValues(alpha: k.isDark ? 0.55 : 0.72),
            borderRadius: BorderRadius.circular(12),
            border: Border(left: BorderSide(color: border, width: 3.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isSupportNote)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.lightbulb,
                        size: 13,
                        color: k.secondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'APOYO DE ESTUDIO',
                        style: textTheme.labelSmall?.copyWith(
                          color: k.secondary,
                          fontSize: 10.5,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              MathMarkdownText(
                block.content,
                textStyle: textTheme.bodyLarge?.copyWith(fontSize: 15.5),
              ),
            ],
          ),
        );
      case EditorialBlockKind.bulletList:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in block.listItems)
              Padding(
                padding: EdgeInsets.only(
                  left: item.level * 20.0,
                  bottom: 6.0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.level > 0)
                      Container(
                        width: 10,
                        height: 16,
                        margin: const EdgeInsets.only(right: 4, top: 4),
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(color: k.borderStrong, width: 1.1),
                            bottom: BorderSide(
                              color: k.borderStrong,
                              width: 1.1,
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 8),
                      child: item.ordered
                          ? Text(
                              item.marker,
                              style: textTheme.labelMedium?.copyWith(
                                color: k.accentInk,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : Container(
                              width: item.level == 0 ? 6 : 5,
                              height: item.level == 0 ? 6 : 5,
                              decoration: BoxDecoration(
                                color: item.level == 0
                                    ? k.accent
                                    : Colors.transparent,
                                border: Border.all(
                                  color: item.level == 0
                                      ? k.accent
                                      : k.inkSecondary,
                                  width: 1.3,
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                    ),
                    Expanded(
                      child: MathMarkdownText(
                        item.text,
                        textStyle: textTheme.bodyLarge?.copyWith(
                          fontSize: item.level == 0 ? 16 : 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case EditorialBlockKind.paragraph:
        return MathMarkdownText(
          block.content,
          textStyle: textTheme.bodyLarge?.copyWith(fontSize: 16),
        );
    }
  }
}

enum EditorialBlockKind {
  h1,
  h2,
  h3,
  paragraph,
  displayMath,
  callout,
  bulletList,
  svg,
  divider,
}

class EditorialListItem {
  const EditorialListItem({
    required this.level,
    required this.ordered,
    required this.marker,
    required this.text,
  });

  final int level;
  final bool ordered;
  final String marker;
  final String text;
}

class EditorialDocBlock {
  const EditorialDocBlock(
    this.kind,
    this.content, {
    this.listItems = const [],
  });

  final EditorialBlockKind kind;
  final String content;
  final List<EditorialListItem> listItems;
}
