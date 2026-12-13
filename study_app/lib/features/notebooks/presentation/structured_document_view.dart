import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
/// Renders headings, Definición/Teorema/Ejemplo callouts, `flutter_math_fork` LaTeX,
/// and inline SVG vector diagrams — editable in-app and exportable to PDF, Markdown, or LaTeX
/// without ever modifying or deleting the user's original handwritten strokes.
class StructuredDocumentView extends StatefulWidget {
  const StructuredDocumentView({
    super.key,
    required this.notebook,
    required this.markdown,
    required this.busy,
    required this.onConvertActivePage,
    required this.onConvertFullNotebook,
    required this.onSaveEditedMarkdown,
  });

  final StudioNotebook notebook;
  final String markdown;
  final bool busy;
  final VoidCallback onConvertActivePage;
  final VoidCallback onConvertFullNotebook;
  final ValueChanged<String> onSaveEditedMarkdown;

  @override
  State<StructuredDocumentView> createState() => _StructuredDocumentViewState();
}

class _StructuredDocumentViewState extends State<StructuredDocumentView> {
  bool _editing = false;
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
      bytes = NotebookExporter.toEditorialPdfBytes(
        widget.notebook,
        overrideMarkdown: md,
      );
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
                    onPressed: hasContent ? () => _exportFile('pdf') : null,
                    icon: const Icon(CupertinoIcons.doc_fill, size: 15),
                    label: const Text('PDF'),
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
                    icon: const Icon(CupertinoIcons.chevron_left_slash_chevron_right, size: 15),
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
                                content: Text('Documento LaTeX copiado al portapapeles.'),
                              ),
                            );
                          }
                        : null,
                    icon: Icon(CupertinoIcons.doc_on_clipboard, color: k.inkSecondary),
                  ),
                ],
              ),
            ),
          ),

          if (widget.busy)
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
                                '# Título\n\n> **Definición:** ...\n\n\$\$\\int_a^b f(x)\\,dx\$\$',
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
                              'Transforma tus apuntes manuscritos en un documento limpio con tipografía editorial, definiciones, teoremas, ecuaciones LaTeX renderizadas y diagramas vectoriales — sin borrar tu manuscrito original.',
                              style: textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: widget.busy
                                  ? null
                                  : widget.onConvertActivePage,
                              icon: const Icon(CupertinoIcons.sparkles, size: 16),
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
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: k.surfaceRaised,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: k.borderSubtle),
                            boxShadow: k.elevationCard,
                          ),
                          child: _EditorialMarkdownRenderer(
                            markdown: widget.markdown,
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

class _EditorialMarkdownRenderer extends StatelessWidget {
  const _EditorialMarkdownRenderer({required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final blocks = _parseBlocks(markdown);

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
    _DocBlock block,
    KandlyTheme k,
    TextTheme textTheme,
  ) {
    switch (block.kind) {
      case _DocBlockKind.h1:
        return Text(block.content, style: textTheme.headlineLarge);
      case _DocBlockKind.h2:
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            block.content,
            style: textTheme.headlineMedium?.copyWith(
              fontFamily: AppTheme.fontDisplay,
            ),
          ),
        );
      case _DocBlockKind.h3:
        return Text(block.content, style: textTheme.titleLarge);
      case _DocBlockKind.divider:
        return Divider(color: k.borderSubtle, height: 24);
      case _DocBlockKind.displayMath:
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
      case _DocBlockKind.svg:
        final validSvg = block.content.contains('<svg') &&
            block.content.contains('</svg>');
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: k.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: k.borderSubtle),
          ),
          child: SizedBox(
            height: 200,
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
      case _DocBlockKind.callout:
        final lower = block.content.toLowerCase();
        final isTheorem =
            lower.contains('teorema') || lower.contains('theorem') || lower.contains('proposici');
        final isDef = lower.contains('definici') || lower.contains('definition');
        final bg = isTheorem
            ? k.accentSoft
            : (isDef ? k.sageSurface : k.butterSurface);
        final border = isTheorem
            ? k.accent
            : (isDef ? k.success : k.warning);
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg.withValues(alpha: k.isDark ? 0.55 : 0.7),
            borderRadius: BorderRadius.circular(12),
            border: Border(
              left: BorderSide(color: border, width: 3.5),
            ),
          ),
          child: MathMarkdownText(
            block.content,
            textStyle: textTheme.bodyLarge?.copyWith(fontSize: 16),
          ),
        );
      case _DocBlockKind.paragraph:
        return MathMarkdownText(
          block.content,
          textStyle: textTheme.bodyLarge?.copyWith(fontSize: 16),
        );
    }
  }

  List<_DocBlock> _parseBlocks(String raw) {
    final blocks = <_DocBlock>[];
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

    while (i < lines.length) {
      final line = lines[i].trim();
      if (line.isEmpty) {
        i++;
        continue;
      }
      if (line == '---' || line == '***') {
        blocks.add(const _DocBlock(_DocBlockKind.divider, ''));
        i++;
        continue;
      }
      if (line.startsWith('<svg')) {
        final buf = StringBuffer(line);
        while (!buf.toString().contains('</svg>') && i + 1 < lines.length) {
          i++;
          buf.writeln();
          buf.write(lines[i]);
        }
        blocks.add(_DocBlock(_DocBlockKind.svg, buf.toString()));
        i++;
        continue;
      }
      if (line.startsWith(r'$$')) {
        if (line.length > 4 && line.endsWith(r'$$')) {
          blocks.add(
            _DocBlock(
              _DocBlockKind.displayMath,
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
        blocks.add(_DocBlock(_DocBlockKind.displayMath, buf.toString().trim()));
        continue;
      }
      if (line.startsWith('# ')) {
        blocks.add(_DocBlock(_DocBlockKind.h1, line.substring(2).trim()));
        i++;
        continue;
      }
      if (line.startsWith('## ')) {
        blocks.add(_DocBlock(_DocBlockKind.h2, line.substring(3).trim()));
        i++;
        continue;
      }
      if (line.startsWith('### ')) {
        blocks.add(_DocBlock(_DocBlockKind.h3, line.substring(4).trim()));
        i++;
        continue;
      }
      if (line.startsWith('> ')) {
        final buf = StringBuffer(line.substring(2).trim());
        while (i + 1 < lines.length && lines[i + 1].trim().startsWith('> ')) {
          i++;
          buf.write('\n${lines[i].trim().substring(2).trim()}');
        }
        blocks.add(_DocBlock(_DocBlockKind.callout, buf.toString()));
        i++;
        continue;
      }
      final para = StringBuffer(line);
      while (i + 1 < lines.length) {
        final next = lines[i + 1].trim();
        if (next.isEmpty ||
            next.startsWith('#') ||
            next.startsWith('>') ||
            next.startsWith(r'$$') ||
            next.startsWith('<svg') ||
            next == '---') {
          break;
        }
        i++;
        para.write(' $next');
      }
      blocks.add(_DocBlock(_DocBlockKind.paragraph, para.toString()));
      i++;
    }
    return blocks;
  }
}

enum _DocBlockKind { h1, h2, h3, paragraph, displayMath, callout, svg, divider }

class _DocBlock {
  const _DocBlock(this.kind, this.content);
  final _DocBlockKind kind;
  final String content;
}
