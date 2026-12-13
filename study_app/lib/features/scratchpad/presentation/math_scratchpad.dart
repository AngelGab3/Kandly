import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../session/presentation/math_markdown_text.dart';
import 'scratch_models.dart';
import 'stroke_painter.dart';

class MathScratchpad extends ConsumerStatefulWidget {
  const MathScratchpad({
    super.key,
    required this.latexController,
    this.cardId,
    this.contextHint = '',
    this.initialStylusOnly = false,
    this.onLatexRecognized,
  });

  final TextEditingController latexController;
  final String? cardId;
  final String contextHint;
  final bool initialStylusOnly;
  final ValueChanged<String>? onLatexRecognized;

  @override
  ConsumerState<MathScratchpad> createState() => MathScratchpadState();
}

class MathScratchpadState extends ConsumerState<MathScratchpad> {
  final GlobalKey _canvasBoundaryKey = GlobalKey();
  final List<ScratchStroke> _strokes = [];
  ScratchStroke? _activeStroke;
  int _revision = 0;
  int _selectedColorIndex = 0;
  bool _autoConvert = true;
  late bool _stylusOnly = widget.initialStylusOnly;
  bool _recognizing = false;
  double? _lastConfidence;
  String? _errorMsg;
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void clear() {
    _debounceTimer?.cancel();
    setState(() {
      _strokes.clear();
      _activeStroke = null;
      _revision++;
      _lastConfidence = null;
      _errorMsg = null;
    });
    widget.latexController.clear();
    widget.onLatexRecognized?.call('');
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    _debounceTimer?.cancel();
    setState(() {
      _strokes.removeLast();
      _revision++;
    });
    if (_autoConvert && _strokes.isNotEmpty) {
      _scheduleAutoConvert();
    }
  }

  void _scheduleAutoConvert() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted && _strokes.isNotEmpty && !_recognizing) {
        convertToLatex();
      }
    });
  }

  void _onDown(PointerDownEvent e, List<Color> palette) {
    if (!shouldAcceptPointer(e, stylusOnly: _stylusOnly)) return;
    _debounceTimer?.cancel();
    final stroke = ScratchStroke(
      color: palette[_selectedColorIndex % palette.length],
      baseWidth: 2.6,
      points: [
        ScratchPoint(
          x: e.localPosition.dx,
          y: e.localPosition.dy,
          pressure: extractPointerPressure(e),
        ),
      ],
    );
    setState(() {
      _activeStroke = stroke;
      _strokes.add(stroke);
      _revision++;
      _errorMsg = null;
    });
  }

  void _onMove(PointerMoveEvent e) {
    final active = _activeStroke;
    if (active == null) return;
    setState(() {
      active.points.add(
        ScratchPoint(
          x: e.localPosition.dx,
          y: e.localPosition.dy,
          pressure: extractPointerPressure(e),
        ),
      );
      _revision++;
    });
  }

  void _onUp(PointerEvent _) {
    if (_activeStroke == null) return;
    _activeStroke = null;
    if (_autoConvert && _strokes.isNotEmpty) {
      _scheduleAutoConvert();
    }
  }

  Future<void> convertToLatex() async {
    if (_strokes.isEmpty || _recognizing) return;
    setState(() {
      _recognizing = true;
      _errorMsg = null;
    });
    try {
      final ctx = _canvasBoundaryKey.currentContext;
      final boundary = ctx?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('El lienzo aún no está listo para exportar.');
      }
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('No se pudo codificar el trazo en PNG.');
      }
      final result = await ref.read(backendRepositoryProvider).recognizePencil(
            pngBytes: byteData.buffer.asUint8List(),
            contextHint: widget.contextHint,
            cardId: widget.cardId,
            strokesJson: _strokes.map((s) => s.toJson()).toList(),
          );
      if (!mounted) return;
      widget.latexController.text = result.latex;
      widget.onLatexRecognized?.call(result.latex);
      setState(() {
        _lastConfidence = result.confidence;
        _recognizing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _recognizing = false;
        _errorMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = [
      theme.colorScheme.onSurface,
      theme.colorScheme.secondary,
      theme.colorScheme.primary,
    ];
    final currentLatex = widget.latexController.text.trim();

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.draw_outlined, size: 18, color: theme.colorScheme.secondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pizarrón Matemático',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (var i = 0; i < palette.length; i++)
                Semantics(
                  button: true,
                  selected: _selectedColorIndex == i,
                  label: 'Tinta ${i + 1}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => setState(() => _selectedColorIndex = i),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: palette[i],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _selectedColorIndex == i
                                  ? theme.colorScheme.primary
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'Deshacer trazo',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: const Icon(Icons.undo, size: 19),
                onPressed: _strokes.isEmpty ? null : _undo,
              ),
              IconButton(
                tooltip: 'Limpiar pizarrón',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: const Icon(Icons.delete_outline, size: 19),
                onPressed: _strokes.isEmpty ? null : clear,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 208,
              decoration: BoxDecoration(
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.35),
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: GestureDetector(
                onPanStart: (_) {},
                onPanUpdate: (_) {},
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) => _onDown(e, palette),
                  onPointerMove: _onMove,
                  onPointerUp: _onUp,
                  onPointerCancel: _onUp,
                  child: RepaintBoundary(
                    key: _canvasBoundaryKey,
                    child: CustomPaint(
                      painter: StrokePainter(
                        strokes: _strokes,
                        revision: _revision,
                        paperColor: theme.colorScheme.surface,
                        gridColor: theme.dividerColor.withValues(alpha: 0.45),
                      ),
                      child: Stack(
                        children: [
                          if (_strokes.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  _stylusOnly
                                      ? 'Solo Apple Pencil activo: escribe ecuaciones o notación de Dirac...'
                                      : 'Escribe aquí ecuaciones, matrices o notación de Dirac...',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch.adaptive(
                    value: _autoConvert,
                    onChanged: (v) => setState(() => _autoConvert = v),
                  ),
                  const Text('Auto-LaTeX', style: TextStyle(fontSize: 12.5)),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Solo Pencil'),
                    selected: _stylusOnly,
                    onSelected: (v) => setState(() => _stylusOnly = v),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: _strokes.isEmpty || _recognizing ? null : convertToLatex,
                icon: _recognizing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_fix_high, size: 16),
                label: Text(_recognizing ? 'Convirtiendo...' : 'Convertir a LaTeX'),
              ),
            ],
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 6),
            Text(
              _errorMsg!,
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
            ),
          ],
          const SizedBox(height: 8),
          TextField(
            controller: widget.latexController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'LaTeX reconocido (editable)',
              isDense: true,
              suffixText: _lastConfidence != null
                  ? '${(_lastConfidence! * 100).round()}%'
                  : null,
            ),
          ),
          if (currentLatex.isNotEmpty) ...[
            const SizedBox(height: 8),
            MathMarkdownText('\$\$$currentLatex\$\$'),
          ],
        ],
      ),
    );
  }
}
