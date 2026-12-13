import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'scratch_models.dart';

/// Paints notebook paper grain grid and smoothed Apple Pencil / mouse strokes.
class StrokePainter extends CustomPainter {
  StrokePainter({
    required this.strokes,
    required this.revision,
    required this.paperColor,
    required this.gridColor,
  });

  final List<ScratchStroke> strokes;
  final int revision;
  final Color paperColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paperColor);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.75;
    const step = 28.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    for (final stroke in strokes) {
      _drawSmoothedStroke(canvas, stroke);
    }
  }

  void _drawSmoothedStroke(Canvas canvas, ScratchStroke stroke) {
    final pts = stroke.points;
    if (pts.isEmpty) return;

    final paint = Paint()
      ..color = stroke.color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (pts.length == 1) {
      final p = pts.first;
      canvas.drawCircle(
        Offset(p.x, p.y),
        (stroke.baseWidth * p.pressure) * 0.5,
        paint..style = PaintingStyle.fill,
      );
      return;
    }

    if (pts.length == 2) {
      paint.strokeWidth =
          stroke.baseWidth * ((pts[0].pressure + pts[1].pressure) * 0.5);
      canvas.drawLine(Offset(pts[0].x, pts[0].y), Offset(pts[1].x, pts[1].y), paint);
      return;
    }

    // Catmull-Rom spline converted segment-by-segment to cubic Bezier curves
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[0] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[pts.length - 1];

      final c1x = p1.x + (p2.x - p0.x) / 6.0;
      final c1y = p1.y + (p2.y - p0.y) / 6.0;
      final c2x = p2.x - (p3.x - p1.x) / 6.0;
      final c2y = p2.y - (p3.y - p1.y) / 6.0;

      final segPath = Path()
        ..moveTo(p1.x, p1.y)
        ..cubicTo(c1x, c1y, c2x, c2y, p2.x, p2.y);

      paint.strokeWidth =
          stroke.baseWidth * ((p1.pressure + p2.pressure) * 0.5);
      canvas.drawPath(segPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant StrokePainter oldDelegate) {
    return oldDelegate.revision != revision ||
        oldDelegate.paperColor != paperColor ||
        oldDelegate.gridColor != gridColor;
  }
}

double extractPointerPressure(PointerEvent e) {
  if (e.kind == PointerDeviceKind.stylus && e.pressureMax > 0) {
    return (e.pressure / e.pressureMax).clamp(0.4, 1.8);
  }
  return 1.0;
}

bool shouldAcceptPointer(PointerEvent e, {required bool stylusOnly}) {
  if (!stylusOnly) return true;
  return e.kind == PointerDeviceKind.stylus ||
      e.kind == PointerDeviceKind.invertedStylus ||
      e.kind == PointerDeviceKind.mouse;
}
