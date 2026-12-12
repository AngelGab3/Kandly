import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../services/backend_service.dart';
import '../theme/editorial_theme.dart';
import 'math_markdown_text.dart';

class ScratchPoint {
  const ScratchPoint({
    required this.x,
    required this.y,
    required this.pressure,
  });

  final double x;
  final double y;
  final double pressure;

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'p': pressure};
}

class ScratchStroke {
  ScratchStroke({
    required this.color,
    required this.baseWidth,
    List<ScratchPoint>? points,
  }) : points = points ?? [];

  final Color color;
  final double baseWidth;
  final List<ScratchPoint> points;

  Map<String, dynamic> toJson() => {
    'color': color.toARGB32(),
    'base_width': baseWidth,
    'points': points.map((p) => p.toJson()).toList(),
  };
}

class MathScratchpad extends StatefulWidget {
  const MathScratchpad({
    super.key,
    required this.backend,
    required this.latexController,
    this.cardId,
    this.contextHint = '',
    this.onLatexRecognized,
  });

  final StudyBackend backend;
  final TextEditingController latexController;
  final String? cardId;
  final String contextHint;
  final ValueChanged<String>? onLatexRecognized;

  @override
  State<MathScratchpad> createState() => MathScratchpadState();
}

class MathScratchpadState extends State<MathScratchpad> {
  final GlobalKey _canvasBoundaryKey = GlobalKey();
  final List<ScratchStroke> _strokes = [];
  ScratchStroke? _activeStroke;

  Color _selectedColor = EditorialColors.blackMain;
  bool _autoConvert = true;
  bool _recognizing = false;
  double? _lastConfidence;
  String? _errorMsg;
  Timer? _debounceTimer;

  static const _inkPalette = [
    EditorialColors.blackMain,
    EditorialColors.navyAcc,
    EditorialColors.orangeAcc,
  ];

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

  double _pressureFromEvent(PointerEvent e) {
    if (e.kind == PointerDeviceKind.stylus && e.pressureMax > 0) {
      return (e.pressure / e.pressureMax).clamp(0.35, 1.8);
    }
    return 1.0;
  }

  void _handlePointerDown(PointerDownEvent e) {
    _debounceTimer?.cancel();
    final stroke = ScratchStroke(
      color: _selectedColor,
      baseWidth: 2.6,
      points: [
        ScratchPoint(
          x: e.localPosition.dx,
          y: e.localPosition.dy,
          pressure: _pressureFromEvent(e),
        ),
      ],
    );
    setState(() {
      _activeStroke = stroke;
      _strokes.add(stroke);
      _errorMsg = null;
    });
  }

  void _handlePointerMove(PointerMoveEvent e) {
    final active = _activeStroke;
    if (active == null) return;
    setState(() {
      active.points.add(
        ScratchPoint(
          x: e.localPosition.dx,
          y: e.localPosition.dy,
          pressure: _pressureFromEvent(e),
        ),
      );
    });
  }

  void _handlePointerUp(PointerEvent _) {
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
      final pngBytes = byteData.buffer.asUint8List();

      final result = await widget.backend.recognizePencil(
        pngBytes: pngBytes,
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
    final currentLatex = widget.latexController.text.trim();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: EditorialColors.grayMuted.withValues(alpha: 0.3),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.draw_outlined,
                  size: 18, color: EditorialColors.navyAcc),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Pizarrón Matemático (Apple Pencil / Trazo)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: EditorialColors.navyAcc,
                  ),
                ),
              ),
              for (final color in _inkPalette)
                GestureDetector(
                  onTap: () => setState(() => _selectedColor = color),
                  child: Container(
                    width: 20,
                    height: 20,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _selectedColor == color
                            ? EditorialColors.orangeAcc
                            : Colors.transparent,
                        width: 2.2,
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Deshacer trazo',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.undo, size: 18),
                onPressed: _strokes.isEmpty ? null : _undo,
              ),
              IconButton(
                tooltip: 'Limpiar pizarrón',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: _strokes.isEmpty ? null : clear,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                color: EditorialColors.creamBg,
                border: Border.all(
                  color: EditorialColors.orangeAcc.withValues(alpha: 0.35),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              // Claim pan gestures so drawing on iPad Safari/Mac doesn't scroll the parent page
              child: GestureDetector(
                onPanStart: (_) {},
                onPanUpdate: (_) {},
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _handlePointerDown,
                  onPointerMove: _handlePointerMove,
                  onPointerUp: _handlePointerUp,
                  onPointerCancel: _handlePointerUp,
                  child: RepaintBoundary(
                    key: _canvasBoundaryKey,
                    child: CustomPaint(
                      painter: _ScratchpadPainter(strokes: _strokes),
                      child: Stack(
                        children: [
                          if (_strokes.isEmpty)
                            const Center(
                              child: Text(
                                'Escribe aquí ecuaciones, matrices o notación de Dirac...',
                                style: TextStyle(
                                  color: EditorialColors.grayMuted,
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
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
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: _autoConvert,
                    activeThumbColor: EditorialColors.orangeAcc,
                    onChanged: (v) => setState(() => _autoConvert = v),
                  ),
                  const Text(
                    'Auto-LaTeX al pausar',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: EditorialColors.navyAcc,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                onPressed: _strokes.isEmpty || _recognizing
                    ? null
                    : convertToLatex,
                icon: _recognizing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_fix_high, size: 16),
                label: Text(
                  _recognizing ? 'Convirtiendo...' : 'Convertir a LaTeX',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            ],
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 6),
            Text(
              _errorMsg!,
              style: const TextStyle(
                color: EditorialColors.dangerRed,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 8),
          TextField(
            controller: widget.latexController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: InputDecoration(
              labelText: 'LaTeX reconocido (editable)',
              hintText: r'Ej: U^\dagger U = I,\; \rho = \sum_i p_i \ketbra{\psi_i}{\psi_i}',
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

class _ScratchpadPainter extends CustomPainter {
  _ScratchpadPainter({required this.strokes});

  final List<ScratchStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    // Paper background (included in RepaintBoundary PNG sent to Vision)
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = EditorialColors.creamBg,
    );

    // Subtle editorial notebook grid
    final gridPaint = Paint()
      ..color = EditorialColors.grayMuted.withValues(alpha: 0.13)
      ..strokeWidth = 0.7;
    const step = 28.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        final p = stroke.points.first;
        canvas.drawCircle(
          Offset(p.x, p.y),
          (stroke.baseWidth * p.pressure) * 0.5,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }

      for (var i = 0; i < stroke.points.length - 1; i++) {
        final p0 = stroke.points[i];
        final p1 = stroke.points[i + 1];
        paint.strokeWidth =
            stroke.baseWidth * ((p0.pressure + p1.pressure) * 0.5);
        canvas.drawLine(Offset(p0.x, p0.y), Offset(p1.x, p1.y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ScratchpadPainter oldDelegate) => true;
}
