import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/sync/pencil_bridge_client.dart';
import '../../../core/theme/kandly_theme.dart';
import '../domain/geometry_engine.dart';

typedef MacCaptureSubmitCallback = Future<void> Function(
  String format,
  Uint8List pngBytes,
  List<Map<String, dynamic>> strokes,
  Size canvasSize,
);

Future<void> showMacCaptureSheet(
  BuildContext context, {
  required PencilCaptureRequest request,
  required MacCaptureSubmitCallback onSubmit,
  required Future<void> Function() onCancel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => MacCaptureSheet(
      request: request,
      onSubmit: onSubmit,
      onCancel: onCancel,
    ),
  );
}

class MacCaptureSheet extends StatefulWidget {
  const MacCaptureSheet({
    super.key,
    required this.request,
    required this.onSubmit,
    required this.onCancel,
  });

  final PencilCaptureRequest request;
  final MacCaptureSubmitCallback onSubmit;
  final Future<void> Function() onCancel;

  @override
  State<MacCaptureSheet> createState() => _MacCaptureSheetState();
}

class _MacCaptureSheetState extends State<MacCaptureSheet> {
  final List<List<Offset>> _strokes = <List<Offset>>[];
  List<Offset> _activeStroke = <Offset>[];
  late String _format;
  bool _eraserMode = false;
  bool _submitting = false;
  Size _canvasSize = const Size(520, 280);

  @override
  void initState() {
    super.initState();
    _format = widget.request.format;
  }

  void _eraseAt(Offset pos) {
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
    }
  }

  Future<Uint8List> _rasterizePng() async {
    const scale = 2.0;
    final w = math.max(160, (_canvasSize.width * scale).round());
    final h = math.max(120, (_canvasSize.height * scale).round());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = const Color(0xFFFFFDF9),
    );
    canvas.scale(scale, scale);

    final paint = Paint()
      ..color = const Color(0xFF1A1816)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final st in _strokes) {
      if (st.isEmpty) continue;
      if (st.length == 1) {
        canvas.drawCircle(
          st.first,
          1.8,
          Paint()..color = const Color(0xFF1A1816),
        );
        continue;
      }
      final path = Path()..moveTo(st.first.dx, st.first.dy);
      for (var i = 1; i < st.length - 1; i++) {
        final mid = Offset(
          (st[i].dx + st[i + 1].dx) * 0.5,
          (st[i].dy + st[i + 1].dy) * 0.5,
        );
        path.quadraticBezierTo(st[i].dx, st[i].dy, mid.dx, mid.dy);
      }
      path.lineTo(st.last.dx, st.last.dy);
      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(w, h);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return byteData!.buffer.asUint8List();
  }

  List<Map<String, dynamic>> _serializeStrokes() {
    return [
      for (final st in _strokes)
        if (st.isNotEmpty)
          {
            'width': 2.5,
            'color': '#1a1816',
            'points': [
              for (final pt in st) {'x': pt.dx, 'y': pt.dy, 'p': 1.0},
            ],
          },
    ];
  }

  Future<void> _handleSend() async {
    if (_submitting || _strokes.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final png = _format == 'latex' ? await _rasterizePng() : Uint8List(0);
      await widget.onSubmit(_format, png, _serializeStrokes(), _canvasSize);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleCancel() async {
    if (_submitting) return;
    await widget.onCancel();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 24, 16, 16 + bottomInset),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Material(
            color: k.surface,
            borderRadius: BorderRadius.circular(24),
            elevation: 16,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.pencil_outline,
                            color: k.accentInk,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Captura para Mac',
                                  style: textTheme.titleMedium,
                                ),
                                if (widget.request.hint.isNotEmpty)
                                  Text(
                                    widget.request.hint,
                                    style: textTheme.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'latex', label: Text('LaTeX')),
                          ButtonSegment(value: 'tikz', label: Text('TikZ')),
                          ButtonSegment(value: 'svg', label: Text('SVG')),
                        ],
                        selected: {_format},
                        onSelectionChanged: (sel) {
                          if (sel.isNotEmpty) {
                            setState(() => _format = sel.first);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 280,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        _canvasSize = Size(
                          math.max(120, constraints.maxWidth),
                          math.max(120, constraints.maxHeight),
                        );
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: k.surfaceSunken,
                              border: Border.all(color: k.borderSubtle),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: GestureDetector(
                              key: const Key('mac_capture_canvas'),
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (details) {
                                if (_eraserMode) {
                                  _eraseAt(details.localPosition);
                                  return;
                                }
                                setState(() {
                                  _activeStroke = <Offset>[details.localPosition];
                                });
                              },
                              onPanUpdate: (details) {
                                if (_eraserMode) {
                                  _eraseAt(details.localPosition);
                                  return;
                                }
                                setState(() {
                                  _activeStroke = [
                                    ..._activeStroke,
                                    details.localPosition,
                                  ];
                                });
                              },
                              onPanEnd: (_) {
                                if (_eraserMode) return;
                                if (_activeStroke.isNotEmpty) {
                                  setState(() {
                                    _strokes.add(_activeStroke);
                                    _activeStroke = <Offset>[];
                                  });
                                }
                              },
                              child: CustomPaint(
                                painter: _MacCapturePainter(
                                  strokes: _strokes,
                                  activeStroke: _activeStroke,
                                  inkColor: k.inkPrimary,
                                  gridColor: k.borderSubtle.withValues(alpha: 0.45),
                                ),
                                size: Size.infinite,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.outlined(
                            tooltip:
                                _eraserMode ? 'Volver a pluma' : 'Borrador',
                            isSelected: _eraserMode,
                            onPressed: () =>
                                setState(() => _eraserMode = !_eraserMode),
                            icon: Icon(
                              _eraserMode
                                  ? CupertinoIcons.pencil
                                  : CupertinoIcons.bandage,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: _strokes.isEmpty
                                ? null
                                : () => setState(() => _strokes.clear()),
                            icon: const Icon(CupertinoIcons.trash, size: 16),
                            label: const Text('Limpiar'),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton(
                            onPressed: _submitting ? null : _handleCancel,
                            child: const Text('Cancelar'),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            onPressed: (_submitting || _strokes.isEmpty)
                                ? null
                                : _handleSend,
                            icon: _submitting
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    CupertinoIcons.paperplane_fill,
                                    size: 15,
                                  ),
                            label: const Text('Enviar al Mac'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MacCapturePainter extends CustomPainter {
  const _MacCapturePainter({
    required this.strokes,
    required this.activeStroke,
    required this.inkColor,
    required this.gridColor,
  });

  final List<List<Offset>> strokes;
  final List<Offset> activeStroke;
  final Color inkColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()..color = gridColor;
    for (double y = 24; y < size.height; y += 24) {
      for (double x = 24; x < size.width; x += 24) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    final paint = Paint()
      ..color = inkColor
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    void drawList(List<Offset> pts) {
      if (pts.isEmpty) return;
      if (pts.length == 1) {
        canvas.drawCircle(pts.first, 1.8, Paint()..color = inkColor);
        return;
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length - 1; i++) {
        final mid = Offset(
          (pts[i].dx + pts[i + 1].dx) * 0.5,
          (pts[i].dy + pts[i + 1].dy) * 0.5,
        );
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      path.lineTo(pts.last.dx, pts.last.dy);
      canvas.drawPath(path, paint);
    }

    for (final st in strokes) {
      drawList(st);
    }
    drawList(activeStroke);
  }

  @override
  bool shouldRepaint(covariant _MacCapturePainter oldDelegate) =>
      oldDelegate.strokes != strokes ||
      oldDelegate.activeStroke != activeStroke ||
      oldDelegate.inkColor != inkColor;
}
