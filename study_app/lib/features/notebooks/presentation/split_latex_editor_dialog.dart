import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/apple_vision_ocr.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/latex_macros.dart';
import '../domain/geometry_engine.dart';

Future<String?> showSplitLatexEditorDialog(
  BuildContext context, {
  String initialLatex = '',
  String contextHint = '',
  bool isEditing = false,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SplitLatexEditorDialog(
      initialLatex: initialLatex,
      contextHint: contextHint,
      isEditing: isEditing,
    ),
  );
}

class _SplitLatexEditorDialog extends ConsumerStatefulWidget {
  const _SplitLatexEditorDialog({
    required this.initialLatex,
    required this.contextHint,
    required this.isEditing,
  });

  final String initialLatex;
  final String contextHint;
  final bool isEditing;

  @override
  ConsumerState<_SplitLatexEditorDialog> createState() =>
      _SplitLatexEditorDialogState();
}

class _SplitLatexEditorDialogState
    extends ConsumerState<_SplitLatexEditorDialog> {
  final List<List<Offset>> _strokes = <List<Offset>>[];
  List<Offset> _activeStroke = <Offset>[];
  late final TextEditingController _latexCtrl;

  bool _eraserMode = false;
  bool _recognizing = false;
  String? _statusHint;
  Timer? _autoRecognizeTimer;
  Size _padSize = const Size(340, 260);

  @override
  void initState() {
    super.initState();
    _latexCtrl = TextEditingController(text: widget.initialLatex);
    _latexCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _autoRecognizeTimer?.cancel();
    _latexCtrl.dispose();
    super.dispose();
  }

  void _scheduleAutoRecognize() {
    _autoRecognizeTimer?.cancel();
    if (_strokes.isEmpty) return;
    _autoRecognizeTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted && _strokes.isNotEmpty) {
        _recognizeStrokes(autoTriggered: true);
      }
    });
  }

  void _eraseStrokeAt(Offset pos) {
    const hitRadius = 16.0;
    var removed = false;
    for (var i = _strokes.length - 1; i >= 0; i--) {
      final st = _strokes[i];
      var hit = false;
      if (st.length == 1) {
        hit = (st.first - pos).distance <= hitRadius;
      } else {
        for (var j = 0; j < st.length - 1; j++) {
          if (distancePointToSegment(pos, st[j], st[j + 1]) <= hitRadius) {
            hit = true;
            break;
          }
        }
      }
      if (hit) {
        _strokes.removeAt(i);
        removed = true;
      }
    }
    if (removed) {
      HapticFeedback.selectionClick();
      setState(() {});
      _scheduleAutoRecognize();
    }
  }

  Future<Uint8List> _rasterizePadPng() async {
    const scale = 2.0;
    final w = math.max(120, (_padSize.width * scale).round());
    final h = math.max(100, (_padSize.height * scale).round());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = const Color(0xFFFFFDF9),
    );
    canvas.scale(scale, scale);

    final strokePaint = Paint()
      ..color = const Color(0xFF1A1816)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final st in _strokes) {
      if (st.isEmpty) continue;
      if (st.length == 1) {
        canvas.drawCircle(
          st.first,
          1.6,
          Paint()
            ..color = const Color(0xFF1A1816)
            ..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()..moveTo(st.first.dx, st.first.dy);
      for (var i = 1; i < st.length; i++) {
        path.lineTo(st[i].dx, st[i].dy);
      }
      canvas.drawPath(path, strokePaint);
    }

    final pic = recorder.endRecording();
    final img = await pic.toImage(w, h);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    pic.dispose();
    img.dispose();
    return bytes!.buffer.asUint8List();
  }

  Future<void> _recognizeStrokes({bool autoTriggered = false}) async {
    if (_strokes.isEmpty) {
      if (!autoTriggered && mounted) {
        setState(
          () => _statusHint = 'Escribe una ecuación a la izquierda primero.',
        );
      }
      return;
    }
    if (_recognizing) return;

    setState(() {
      _recognizing = true;
      _statusHint = null;
    });
    try {
      final png = await _rasterizePadPng();
      final forceLocal = ref.read(localOnlyNoAiProvider);
      if (forceLocal) {
        final localOcr = await AppleVisionOcrService().recognizePngBytes(png);
        if (!mounted) return;
        final text = localOcr?.text.trim() ?? '';
        if (text.isNotEmpty) {
          _latexCtrl.text = text;
          setState(() => _statusHint = 'Reconocido en local (Apple Vision, sin IA).');
        } else {
          setState(
            () => _statusHint =
                'Modo sin IA: escribe o ajusta el código LaTeX en el panel derecho.',
          );
        }
        return;
      }

      String recognizedLatex = '';
      try {
        final res = await ref
            .read(backendRepositoryProvider)
            .recognizePencil(pngBytes: png, contextHint: widget.contextHint);
        recognizedLatex = res.latex.trim();
      } catch (_) {
        final localOcr = await AppleVisionOcrService().recognizePngBytes(png);
        recognizedLatex = localOcr?.text.trim() ?? '';
      }

      if (!mounted) return;
      if (recognizedLatex.isNotEmpty) {
        _latexCtrl.text = recognizedLatex;
        setState(() => _statusHint = null);
      } else {
        setState(
          () => _statusHint =
              'No se detectó LaTeX; puedes escribirlo o ajustarlo abajo.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _statusHint =
            'Sin conexión o clave de IA para OCR automático; edita el LaTeX abajo.',
      );
    } finally {
      if (mounted) setState(() => _recognizing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final media = MediaQuery.sizeOf(context);
    final isWide = media.width >= 680;
    final currentLatex = _latexCtrl.text.trim();

    final leftPad = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            Text(
              'Escribe tu ecuación',
              style: textTheme.labelLarge?.copyWith(color: k.inkPrimary),
            ),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(CupertinoIcons.pencil, size: 14),
                  label: Text('Pluma', style: TextStyle(fontSize: 12)),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(CupertinoIcons.clear, size: 14),
                  label: Text('Borrador', style: TextStyle(fontSize: 12)),
                ),
              ],
              selected: {_eraserMode},
              onSelectionChanged: (sel) {
                HapticFeedback.selectionClick();
                setState(() => _eraserMode = sel.first);
              },
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Deshacer trazo',
                  onPressed: _strokes.isEmpty
                      ? null
                      : () {
                          setState(() => _strokes.removeLast());
                          _scheduleAutoRecognize();
                        },
                  icon: const Icon(CupertinoIcons.arrow_uturn_left, size: 17),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Limpiar recuadro',
                  onPressed: _strokes.isEmpty
                      ? null
                      : () {
                          _autoRecognizeTimer?.cancel();
                          setState(() => _strokes.clear());
                        },
                  icon: const Icon(CupertinoIcons.trash, size: 17),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              _padSize = Size(box.maxWidth, box.maxHeight);
              return Container(
                decoration: BoxDecoration(
                  color: k.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _eraserMode ? k.danger.withValues(alpha: 0.45) : k.borderStrong,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) {
                      _autoRecognizeTimer?.cancel();
                      if (_eraserMode) {
                        _eraseStrokeAt(e.localPosition);
                      } else {
                        setState(() {
                          _activeStroke = <Offset>[e.localPosition];
                        });
                      }
                    },
                    onPointerMove: (e) {
                      if (_eraserMode) {
                        _eraseStrokeAt(e.localPosition);
                      } else if (_activeStroke.isNotEmpty) {
                        if ((_activeStroke.last - e.localPosition).distance >=
                            1.5) {
                          setState(() {
                            _activeStroke.add(e.localPosition);
                          });
                        }
                      }
                    },
                    onPointerUp: (_) {
                      if (!_eraserMode && _activeStroke.isNotEmpty) {
                        setState(() {
                          _strokes.add(List<Offset>.from(_activeStroke));
                          _activeStroke = <Offset>[];
                        });
                        _scheduleAutoRecognize();
                      }
                    },
                    onPointerCancel: (_) {
                      if (_activeStroke.isNotEmpty) {
                        setState(() => _activeStroke = <Offset>[]);
                      }
                    },
                    child: CustomPaint(
                      size: _padSize,
                      painter: _SplitLatexPadPainter(
                        strokes: _strokes,
                        activeStroke: _activeStroke,
                        inkColor: k.inkPrimary,
                        dotColor: k.borderSubtle,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    final rightPreview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Text(
              'Vista previa en vivo',
              style: textTheme.labelLarge?.copyWith(color: k.inkPrimary),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_recognizing)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: k.accent,
                      ),
                    ),
                  ),
                FilledButton.tonalIcon(
                  onPressed: _recognizing ? null : () => _recognizeStrokes(),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.sparkles, size: 14),
                  label: const Text('Reconocer', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: k.surfaceSecondary,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: k.borderSubtle),
            ),
            alignment: Alignment.center,
            child: currentLatex.isEmpty
                ? Text(
                    'Tu ecuación renderizada aparecerá aquí…',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(color: k.inkMuted),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Math.tex(
                      expandStudyMacros(currentLatex),
                      mathStyle: MathStyle.display,
                      textStyle: TextStyle(
                        fontSize: 22,
                        color: k.inkPrimary,
                      ),
                      onErrorFallback: (_) => Text(
                        currentLatex,
                        style: AppTheme.monoData(context, color: k.danger),
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _latexCtrl,
          maxLines: 2,
          style: AppTheme.monoData(context, color: k.inkPrimary, fontSize: 13),
          decoration: const InputDecoration(
            labelText: 'Código LaTeX (editable)',
            hintText: r'\int_{\partial \Omega} \omega = \int_\Omega d\omega',
          ),
        ),
        if (_statusHint != null) ...[
          const SizedBox(height: 6),
          Text(
            _statusHint!,
            style: textTheme.labelSmall?.copyWith(color: k.inkMuted),
          ),
        ],
      ],
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      backgroundColor: k.surfaceRaised,
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: BorderSide(color: k.borderSubtle),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 860,
          maxHeight: isWide ? 520 : 660,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: k.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      CupertinoIcons.function,
                      size: 17,
                      color: k.accentInk,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.isEditing
                          ? 'Editar ecuación LaTeX'
                          : 'Insertar ecuación LaTeX',
                      style: textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(CupertinoIcons.xmark, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: isWide
                    ? Row(
                        children: [
                          Expanded(child: leftPad),
                          const SizedBox(width: 16),
                          Expanded(child: rightPreview),
                        ],
                      )
                    : Column(
                        children: [
                          Expanded(flex: 5, child: leftPad),
                          const SizedBox(height: 12),
                          Expanded(flex: 5, child: rightPreview),
                        ],
                      ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: currentLatex.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(currentLatex),
                    icon: const Icon(CupertinoIcons.checkmark, size: 16),
                    label: Text(
                      widget.isEditing ? 'Guardar cambios' : 'Insertar ecuación',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplitLatexPadPainter extends CustomPainter {
  const _SplitLatexPadPainter({
    required this.strokes,
    required this.activeStroke,
    required this.inkColor,
    required this.dotColor,
  });

  final List<List<Offset>> strokes;
  final List<Offset> activeStroke;
  final Color inkColor;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 20.0;
    final dotPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;
    for (double y = step; y < size.height; y += step) {
      for (double x = step; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    final strokePaint = Paint()
      ..color = inkColor
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    void drawList(List<Offset> pts) {
      if (pts.isEmpty) return;
      if (pts.length == 1) {
        canvas.drawCircle(
          pts.first,
          1.6,
          Paint()
            ..color = inkColor
            ..style = PaintingStyle.fill,
        );
        return;
      }
      final p = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        p.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(p, strokePaint);
    }

    for (final st in strokes) {
      drawList(st);
    }
    drawList(activeStroke);
  }

  @override
  bool shouldRepaint(covariant _SplitLatexPadPainter oldDelegate) => true;
}
