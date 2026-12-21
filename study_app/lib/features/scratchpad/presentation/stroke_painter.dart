import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'scratch_models.dart';

/// Paints notebook paper background patterns, smoothed Apple Pencil / mouse strokes,
/// and an optional eraser reticle cursor.
class StrokePainter extends CustomPainter {
  StrokePainter({
    required this.strokes,
    required this.revision,
    required this.paperColor,
    required this.gridColor,
    this.paperPattern = ScratchPaperPattern.grid,
    this.eraserCursor,
    this.eraserRadius = 18.0,
  });

  final List<ScratchStroke> strokes;
  final int revision;
  final Color paperColor;
  final Color gridColor;
  final ScratchPaperPattern paperPattern;
  final Offset? eraserCursor;
  final double eraserRadius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paperColor);
    _paintPaperPattern(canvas, size);

    // Draw highlighter strokes first so ink strokes remain crisp on top.
    for (final stroke in strokes) {
      if (stroke.isHighlighter) {
        _drawSmoothedStroke(canvas, stroke);
      }
    }
    for (final stroke in strokes) {
      if (!stroke.isHighlighter) {
        _drawSmoothedStroke(canvas, stroke);
      }
    }

    if (eraserCursor != null) {
      _drawEraserCursor(canvas, eraserCursor!, eraserRadius);
    }
  }

  void _paintPaperPattern(Canvas canvas, Size size) {
    switch (paperPattern) {
      case ScratchPaperPattern.grid:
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
      case ScratchPaperPattern.dots:
        final dotPaint = Paint()
          ..color = gridColor.withValues(alpha: 0.9)
          ..style = PaintingStyle.fill;
        const step = 24.0;
        for (double x = step; x < size.width; x += step) {
          for (double y = step; y < size.height; y += step) {
            canvas.drawCircle(Offset(x, y), 1.15, dotPaint);
          }
        }
      case ScratchPaperPattern.ruled:
        final rulePaint = Paint()
          ..color = gridColor
          ..strokeWidth = 0.8;
        const step = 30.0;
        for (double y = step; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), rulePaint);
        }
      case ScratchPaperPattern.blank:
        break;
    }
  }

  void _drawSmoothedStroke(Canvas canvas, ScratchStroke stroke) {
    final pts = stroke.points;
    if (pts.isEmpty) return;

    final effectiveColor = stroke.opacity >= 1.0
        ? stroke.color
        : stroke.color.withValues(alpha: stroke.opacity.clamp(0.05, 1.0));

    final paint = Paint()
      ..color = effectiveColor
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
      paint.strokeWidth = stroke.isHighlighter
          ? stroke.baseWidth
          : stroke.baseWidth * ((pts[0].pressure + pts[1].pressure) * 0.5);
      canvas.drawLine(
        Offset(pts[0].x, pts[0].y),
        Offset(pts[1].x, pts[1].y),
        paint,
      );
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

      paint.strokeWidth = stroke.isHighlighter
          ? stroke.baseWidth
          : stroke.baseWidth * ((p1.pressure + p2.pressure) * 0.5);
      canvas.drawPath(segPath, paint);
    }
  }

  void _drawEraserCursor(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.fill,
    );
    final ringPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    const segments = 12;
    const sweep = (2 * math.pi) / segments;
    for (var i = 0; i < segments; i++) {
      final startAngle = i * sweep;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep * 0.55,
        false,
        ringPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StrokePainter oldDelegate) {
    return oldDelegate.revision != revision ||
        oldDelegate.paperColor != paperColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.paperPattern != paperPattern ||
        oldDelegate.eraserCursor != eraserCursor ||
        oldDelegate.eraserRadius != eraserRadius;
  }
}

double _distancePointToSegment(Offset p, Offset a, Offset b) {
  final dx = b.dx - a.dx;
  final dy = b.dy - a.dy;
  final lenSq = dx * dx + dy * dy;
  if (lenSq <= 1e-6) {
    return (p - a).distance;
  }
  final t = (((p.dx - a.dx) * dx) + ((p.dy - a.dy) * dy)) / lenSq;
  final clamped = t.clamp(0.0, 1.0);
  final proj = Offset(a.dx + clamped * dx, a.dy + clamped * dy);
  return (p - proj).distance;
}

/// Returns true when [point] within [radius] touches any segment of [stroke].
bool strokeIntersectsPoint(ScratchStroke stroke, Offset point, double radius) {
  final pts = stroke.points;
  if (pts.isEmpty) return false;
  final threshold = radius + stroke.baseWidth * 0.5;
  if (pts.length == 1) {
    return (point - Offset(pts.first.x, pts.first.y)).distance <= threshold;
  }
  for (var i = 0; i < pts.length - 1; i++) {
    final a = Offset(pts[i].x, pts[i].y);
    final b = Offset(pts[i + 1].x, pts[i + 1].y);
    if (_distancePointToSegment(point, a, b) <= threshold) {
      return true;
    }
  }
  return false;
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
