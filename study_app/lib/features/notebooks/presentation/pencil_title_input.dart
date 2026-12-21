import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/platform/apple_vision_ocr.dart';
import '../../../core/theme/kandly_theme.dart';
import 'page_canvas_view.dart';

/// Side-by-side Apple Pencil handwriting pad and compiled text field.
/// Ink stays on the writing pad on the left while recognized text appears
/// in the editable field on the right (never overlapping the writing area).
class PencilSideBySideTitleInput extends StatefulWidget {
  const PencilSideBySideTitleInput({
    super.key,
    required this.controller,
    required this.labelText,
    this.hintText = '',
    this.onSubmitted,
    this.autofocus = false,
    this.recognizerOverride,
  });

  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final VoidCallback? onSubmitted;
  final bool autofocus;
  final Future<String?> Function(Uint8List pngBytes)? recognizerOverride;

  @override
  State<PencilSideBySideTitleInput> createState() =>
      _PencilSideBySideTitleInputState();
}

class _PencilSideBySideTitleInputState
    extends State<PencilSideBySideTitleInput> {
  final AppleVisionOcrService _visionOcr = AppleVisionOcrService();
  final List<List<Offset>> _strokes = <List<Offset>>[];
  List<Offset>? _activeStroke;
  Size _padSize = const Size(260, 104);
  Timer? _debounce;
  bool _recognizing = false;
  bool _isDrawing = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant PencilSideBySideTitleInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _onPointerDown(PointerDownEvent event) {
    setState(() {
      _isDrawing = true;
      _activeStroke = <Offset>[event.localPosition];
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    final active = _activeStroke;
    if (active == null) return;
    final pos = event.localPosition;
    if (active.isEmpty || (pos - active.last).distance >= 1.2) {
      setState(() {
        active.add(pos);
      });
    }
  }

  void _onPointerUp(PointerEvent event) {
    final active = _activeStroke;
    if (active == null) return;
    setState(() {
      if (active.isNotEmpty) {
        _strokes.add(active);
      }
      _activeStroke = null;
      _isDrawing = false;
    });
    _scheduleRecognition();
  }

  void _undoStroke() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
    });
    if (_strokes.isEmpty) {
      _debounce?.cancel();
      _requestId++;
      if (_recognizing) setState(() => _recognizing = false);
    } else {
      _scheduleRecognition();
    }
  }

  void _clearPad() {
    _debounce?.cancel();
    _requestId++;
    setState(() {
      _strokes.clear();
      _activeStroke = null;
      _isDrawing = false;
      _recognizing = false;
    });
  }

  void _scheduleRecognition() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 550), _recognizePad);
  }

  Future<Uint8List?> _renderPadToPng() async {
    if (_strokes.isEmpty) return null;
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    for (final stroke in _strokes) {
      for (final p in stroke) {
        minX = math.min(minX, p.dx);
        minY = math.min(minY, p.dy);
        maxX = math.max(maxX, p.dx);
        maxY = math.max(maxY, p.dy);
      }
    }
    if (!minX.isFinite || !minY.isFinite) return null;

    const margin = 16.0;
    const scale = 2.0;
    final logicalW = math.max(_padSize.width * 0.6, (maxX - minX) + margin * 2);
    final logicalH = math.max(72.0, (maxY - minY) + margin * 2);
    final imgW = (logicalW * scale).ceil();
    final imgH = (logicalH * scale).ceil();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(scale, scale);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, logicalW, logicalH),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    final offsetX = (logicalW - (maxX - minX)) * 0.5 - minX;
    final offsetY = (logicalH - (maxY - minY)) * 0.5 - minY;
    final inkPaint = Paint()
      ..color = const Color(0xFF111111)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final stroke in _strokes) {
      if (stroke.length == 1) {
        canvas.drawCircle(
          stroke.first + Offset(offsetX, offsetY),
          1.8,
          Paint()..color = const Color(0xFF111111),
        );
        continue;
      }
      final path = Path()
        ..moveTo(stroke.first.dx + offsetX, stroke.first.dy + offsetY);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx + offsetX, stroke[i].dy + offsetY);
      }
      canvas.drawPath(path, inkPaint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(imgW, imgH);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return bytes?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _recognizePad() async {
    if (_strokes.isEmpty) return;
    final reqId = ++_requestId;
    if (mounted) setState(() => _recognizing = true);
    try {
      final png = await _renderPadToPng();
      if (png == null || !mounted || reqId != _requestId) return;
      String? rawText;
      if (widget.recognizerOverride != null) {
        rawText = await widget.recognizerOverride!(png);
      } else {
        final res = await _visionOcr.recognizePngBytes(
          png,
          languages: const ['es-ES', 'en-US'],
        );
        rawText = res?.text;
      }
      if (!mounted || reqId != _requestId) return;
      final cleaned = (rawText ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (cleaned.isNotEmpty) {
        widget.controller.value = TextEditingValue(
          text: cleaned,
          selection: TextSelection.collapsed(offset: cleaned.length),
        );
      }
    } finally {
      if (mounted && reqId == _requestId) {
        setState(() => _recognizing = false);
      }
    }
  }

  Widget _buildWritingPad(KandlyTheme k, TextTheme textTheme) {
    final hasInk = _strokes.isNotEmpty || (_activeStroke?.isNotEmpty ?? false);
    final padBg = k.isDark ? k.surfaceSunken : const Color(0xFFFFFCF5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(CupertinoIcons.pencil, size: 12.5, color: k.accentInk),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'Escribir con Pencil',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: k.inkSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (_recognizing)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.8),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 104,
          child: LayoutBuilder(
            builder: (context, c) {
              _padSize = Size(c.maxWidth, c.maxHeight);
              return Container(
                decoration: BoxDecoration(
                  color: padBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isDrawing ? k.accent : k.borderStrong.withValues(alpha: 0.45),
                    width: _isDrawing ? 1.8 : 1.0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Stack(
                    children: [
                      RawGestureDetector(
                        behavior: HitTestBehavior.opaque,
                        gestures: <Type, GestureRecognizerFactory>{
                          CanvasDrawingArenaRecognizer:
                              GestureRecognizerFactoryWithHandlers<
                                CanvasDrawingArenaRecognizer
                              >(
                                () => CanvasDrawingArenaRecognizer(
                                  shouldClaimPointer: (_) => true,
                                ),
                                (instance) {
                                  instance.shouldClaimPointer = (_) => true;
                                },
                              ),
                        },
                        child: Listener(
                          key: const ValueKey('pencil-title-pad'),
                          behavior: HitTestBehavior.opaque,
                          onPointerDown: _onPointerDown,
                          onPointerMove: _onPointerMove,
                          onPointerUp: _onPointerUp,
                          onPointerCancel: _onPointerUp,
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _PencilPadPainter(
                              strokes: _strokes,
                              activeStroke: _activeStroke,
                              inkColor: k.isDark
                                  ? const Color(0xFFF5EFE6)
                                  : const Color(0xFF221D1A),
                              guideColor: k.borderStrong.withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                      ),
                      if (!hasInk)
                        Positioned(
                          left: 12,
                          right: 12,
                          top: 0,
                          bottom: 18,
                          child: IgnorePointer(
                            child: Center(
                              child: Text(
                                'Escribe aquí con Pencil…',
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: k.inkMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (_strokes.isNotEmpty)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                key: const ValueKey('pencil-title-undo'),
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.all(4),
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                tooltip: 'Deshacer trazo',
                                onPressed: _undoStroke,
                                icon: Icon(
                                  CupertinoIcons.arrow_uturn_left,
                                  size: 13,
                                  color: k.inkSecondary,
                                ),
                              ),
                              IconButton(
                                key: const ValueKey('pencil-title-clear'),
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.all(4),
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                tooltip: 'Limpiar trazo',
                                onPressed: _clearPad,
                                icon: Icon(
                                  CupertinoIcons.trash,
                                  size: 13,
                                  color: k.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDetectedField(KandlyTheme k, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Texto detectado',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: k.inkSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          height: 104,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: k.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: k.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextField(
                controller: widget.controller,
                autofocus: widget.autofocus,
                stylusHandwritingEnabled: false,
                style: textTheme.titleSmall?.copyWith(color: k.inkPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  labelText: widget.labelText,
                  hintText: widget.hintText,
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  suffixIcon: widget.controller.text.isEmpty
                      ? null
                      : IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 26,
                            minHeight: 26,
                          ),
                          tooltip: 'Limpiar texto',
                          onPressed: () => widget.controller.clear(),
                          icon: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 16,
                            color: k.inkMuted,
                          ),
                        ),
                ),
                onSubmitted: (_) => widget.onSubmitted?.call(),
              ),
              const SizedBox(height: 6),
              Text(
                'Texto compilado · editable con teclado',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: k.inkMuted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 380) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 11, child: _buildWritingPad(k, textTheme)),
              Padding(
                padding: const EdgeInsets.only(top: 58, left: 6, right: 6),
                child: Icon(
                  CupertinoIcons.arrow_right,
                  size: 14,
                  color: k.inkMuted,
                ),
              ),
              Expanded(flex: 10, child: _buildDetectedField(k, textTheme)),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildWritingPad(k, textTheme),
            const SizedBox(height: 10),
            _buildDetectedField(k, textTheme),
          ],
        );
      },
    );
  }
}

class _PencilPadPainter extends CustomPainter {
  const _PencilPadPainter({
    required this.strokes,
    required this.activeStroke,
    required this.inkColor,
    required this.guideColor,
  });

  final List<List<Offset>> strokes;
  final List<Offset>? activeStroke;
  final Color inkColor;
  final Color guideColor;

  @override
  void paint(Canvas canvas, Size size) {
    final baselineY = size.height * 0.72;
    canvas.drawLine(
      Offset(12, baselineY),
      Offset(size.width - 12, baselineY),
      Paint()
        ..color = guideColor
        ..strokeWidth = 1.0,
    );

    final paint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void drawStroke(List<Offset> pts) {
      if (pts.isEmpty) return;
      if (pts.length == 1) {
        canvas.drawCircle(pts.first, 1.5, Paint()..color = inkColor);
        return;
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    for (final s in strokes) {
      drawStroke(s);
    }
    if (activeStroke != null) {
      drawStroke(activeStroke!);
    }
  }

  @override
  bool shouldRepaint(covariant _PencilPadPainter oldDelegate) => true;
}
