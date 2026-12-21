import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Custom organic stationery vector glyphs matching Kandly's botanical notebook logo.
enum KandlyGlyph {
  today,
  notebooks,
  session,
  library,
  guide,
  settings,
  fountainPen,
  technicalPen,
  brushPen,
  graphitePencil,
  highlighter,
  eraser,
  lasso,
  ruler,
  textBox,
  latex,
  imageInsert,
  laser,
}

class KandlyGlyphIcon extends StatelessWidget {
  const KandlyGlyphIcon({
    super.key,
    required this.glyph,
    this.size = 20,
    this.color,
    this.accentColor,
    this.filled = false,
  });

  final KandlyGlyph glyph;
  final double size;
  final Color? color;
  final Color? accentColor;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? IconTheme.of(context).color ?? const Color(0xFF26384B);
    final accent = accentColor ?? fg;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _KandlyGlyphPainter(
          glyph: glyph,
          color: fg,
          accent: accent,
          filled: filled,
        ),
      ),
    );
  }
}

class _KandlyGlyphPainter extends CustomPainter {
  const _KandlyGlyphPainter({
    required this.glyph,
    required this.color,
    required this.accent,
    required this.filled,
  });

  final KandlyGlyph glyph;
  final Color color;
  final Color accent;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.save();
    canvas.scale(s / 24.0, size.height / 24.0);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thinStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillSoft = Paint()
      ..color = (filled ? color : accent).withValues(alpha: filled ? 0.16 : 0.14)
      ..style = PaintingStyle.fill;

    final solidAccent = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;

    switch (glyph) {
      case KandlyGlyph.today:
        _drawToday(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.notebooks:
        _drawNotebooks(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.session:
        _drawSession(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.library:
        _drawLibrary(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.guide:
        _drawGuide(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.settings:
        _drawSettings(canvas, stroke, fillSoft, solidAccent);
      case KandlyGlyph.fountainPen:
        _drawFountainPen(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.technicalPen:
        _drawTechnicalPen(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.brushPen:
        _drawBrushPen(canvas, stroke, fillSoft, solidAccent);
      case KandlyGlyph.graphitePencil:
        _drawGraphitePencil(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.highlighter:
        _drawHighlighter(canvas, stroke, fillSoft, solidAccent);
      case KandlyGlyph.eraser:
        _drawEraser(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.lasso:
        _drawLasso(canvas, stroke, solidAccent);
      case KandlyGlyph.ruler:
        _drawRuler(canvas, stroke, thinStroke, fillSoft);
      case KandlyGlyph.textBox:
        _drawTextBox(canvas, stroke, thinStroke, fillSoft);
      case KandlyGlyph.latex:
        _drawLatex(canvas, stroke, fillSoft);
      case KandlyGlyph.imageInsert:
        _drawImageInsert(canvas, stroke, thinStroke, fillSoft, solidAccent);
      case KandlyGlyph.laser:
        _drawLaser(canvas, stroke, thinStroke, solidAccent);
    }

    canvas.restore();
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Paint paint) {
    final i = r * 0.28;
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + i, c.dy - i, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + i, c.dy + i, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - i, c.dy + i, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - i, c.dy - i, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, paint);
  }

  void _drawToday(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    // Open journal book + subtle sparkle
    final leftPage = Path()
      ..moveTo(12, 8)
      ..quadraticBezierTo(8.5, 6.2, 3.2, 7.2)
      ..lineTo(3.2, 18.2)
      ..quadraticBezierTo(8.5, 17.2, 12, 19.2)
      ..close();
    final rightPage = Path()
      ..moveTo(12, 8)
      ..quadraticBezierTo(15.5, 6.2, 20.8, 7.2)
      ..lineTo(20.8, 18.2)
      ..quadraticBezierTo(15.5, 17.2, 12, 19.2)
      ..close();
    if (filled) {
      canvas.drawPath(leftPage, fillSoft);
      canvas.drawPath(rightPage, fillSoft);
    }
    canvas.drawPath(leftPage, stroke);
    canvas.drawPath(rightPage, stroke);
    canvas.drawLine(const Offset(5.6, 11.2), const Offset(9.5, 11.0), thin);
    canvas.drawLine(const Offset(5.6, 14.0), const Offset(9.2, 13.8), thin);
    canvas.drawLine(const Offset(14.5, 11.0), const Offset(18.4, 11.2), thin);
    _drawSparkle(canvas, const Offset(18.8, 4.4), 2.5, solidAccent);
  }

  void _drawNotebooks(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    // Spiral notebook with subtle bookmark ribbon
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(6.2, 3.6, 13.4, 16.8),
      const Radius.circular(2.6),
    );
    if (filled) canvas.drawRRect(body, fillSoft);
    canvas.drawRRect(body, stroke);

    // Spiral rings on left
    for (final y in [7.2, 10.6, 14.0, 17.4]) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(5.6, y), width: 3.6, height: 2.1),
        math.pi * 0.4,
        math.pi * 1.2,
        false,
        stroke,
      );
    }
    // Ribbon bookmark
    final ribbon = Path()
      ..moveTo(15.2, 3.8)
      ..lineTo(15.2, 9.2)
      ..lineTo(16.6, 7.9)
      ..lineTo(18.0, 9.2)
      ..lineTo(18.0, 3.8);
    if (filled) canvas.drawPath(ribbon, Paint()..color = accent.withValues(alpha: 0.45));
    canvas.drawPath(ribbon, thin);
    // Cover ruled lines
    canvas.drawLine(const Offset(9.4, 12.6), const Offset(15.6, 12.6), thin);
    canvas.drawLine(const Offset(9.4, 15.6), const Offset(14.0, 15.6), thin);
    canvas.drawCircle(const Offset(10.0, 8.6), 0.7, solidAccent);
  }

  void _drawSession(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    // Back rotated flashcard
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(-0.14);
    final back = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-7.8, -6.2, 14.2, 11.2),
      const Radius.circular(2.4),
    );
    canvas.drawRRect(back, thin);
    canvas.restore();

    // Front crisp flashcard
    final front = RRect.fromRectAndRadius(
      const Rect.fromLTWH(5.6, 7.6, 14.6, 11.4),
      const Radius.circular(2.6),
    );
    canvas.drawRRect(front, Paint()..color = filled ? color.withValues(alpha: 0.14) : Colors.transparent);
    canvas.drawRRect(front, stroke);
    canvas.drawLine(const Offset(8.6, 12.0), const Offset(16.6, 12.0), thin);
    canvas.drawLine(const Offset(8.6, 15.0), const Offset(14.0, 15.0), thin);
    _drawSparkle(canvas, const Offset(18.8, 5.4), 2.7, solidAccent);
  }

  void _drawLibrary(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    // Three stacked books on a shelf
    final b1 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4.0, 6.2, 4.6, 13.4),
      const Radius.circular(1.3),
    );
    final b2 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(9.6, 4.4, 4.8, 15.2),
      const Radius.circular(1.3),
    );
    if (filled) {
      canvas.drawRRect(b1, fillSoft);
      canvas.drawRRect(b2, fillSoft);
    }
    canvas.drawRRect(b1, stroke);
    canvas.drawRRect(b2, stroke);
    canvas.drawLine(const Offset(4.2, 9.6), const Offset(8.4, 9.6), thin);
    canvas.drawLine(const Offset(9.8, 8.2), const Offset(14.2, 8.2), thin);
    canvas.drawLine(const Offset(9.8, 16.0), const Offset(14.2, 16.0), thin);

    // Leaning third book
    canvas.save();
    canvas.translate(16.2, 19.4);
    canvas.rotate(-0.18);
    final b3 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-1.0, -12.8, 4.4, 12.8),
      const Radius.circular(1.2),
    );
    canvas.drawRRect(b3, stroke);
    canvas.drawCircle(const Offset(1.2, -9.8), 0.75, solidAccent);
    canvas.restore();

    canvas.drawLine(const Offset(2.8, 19.9), const Offset(21.2, 19.9), stroke);
  }

  void _drawGuide(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    if (filled) canvas.drawCircle(const Offset(12, 12), 8.2, fillSoft);
    canvas.drawCircle(const Offset(12, 12), 8.2, stroke);
    final needle = Path()
      ..moveTo(15.6, 8.4)
      ..lineTo(13.2, 13.2)
      ..lineTo(8.4, 15.6)
      ..lineTo(10.8, 10.8)
      ..close();
    canvas.drawPath(needle, thin);
    canvas.drawCircle(const Offset(12, 12), 1.0, solidAccent);
  }

  void _drawSettings(
    Canvas canvas,
    Paint stroke,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    for (final row in [
      (7.0, 9.2),
      (12.0, 15.2),
      (17.0, 10.6),
    ]) {
      final y = row.$1;
      final cx = row.$2;
      canvas.drawLine(Offset(4.0, y), Offset(cx - 2.3, y), stroke);
      canvas.drawLine(Offset(cx + 2.3, y), Offset(20.0, y), stroke);
      canvas.drawCircle(Offset(cx, y), 2.2, filled ? fillSoft : (Paint()..color = Colors.transparent));
      canvas.drawCircle(Offset(cx, y), 2.2, stroke);
      if (filled && y == 12.0) {
        canvas.drawCircle(Offset(cx, y), 0.9, solidAccent);
      }
    }
  }

  void _drawFountainPen(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(math.pi * 0.25);
    // Angled fountain nib
    final nib = Path()
      ..moveTo(0, 9.6)
      ..quadraticBezierTo(-3.4, 3.6, -2.6, 0.2)
      ..lineTo(2.6, 0.2)
      ..quadraticBezierTo(3.4, 3.6, 0, 9.6)
      ..close();
    canvas.drawPath(nib, fillSoft);
    canvas.drawPath(nib, stroke);
    // Barrel
    final barrel = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-2.9, -9.4, 5.8, 9.6),
      const Radius.circular(1.4),
    );
    canvas.drawRRect(barrel, stroke);
    // Center ink slit + breather hole
    canvas.drawLine(const Offset(0, 9.2), const Offset(0, 3.8), thin);
    canvas.drawCircle(const Offset(0, 3.6), 1.0, solidAccent);
    // Collar ring
    canvas.drawLine(const Offset(-2.9, -2.8), const Offset(2.9, -2.8), thin);
    canvas.restore();
  }

  void _drawTechnicalPen(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(math.pi * 0.25);
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-2.3, -9.6, 4.6, 12.2),
      const Radius.circular(1.0),
    );
    canvas.drawRRect(body, fillSoft);
    canvas.drawRRect(body, stroke);
    // Stepped ferrule + fine needle tip
    canvas.drawLine(const Offset(-1.5, 2.6), const Offset(1.5, 2.6), thin);
    final tip = Path()
      ..moveTo(-1.3, 2.6)
      ..lineTo(-0.5, 6.2)
      ..lineTo(0.5, 6.2)
      ..lineTo(1.3, 2.6);
    canvas.drawPath(tip, stroke);
    canvas.drawLine(const Offset(0, 6.2), const Offset(0, 9.8), stroke..color = accent);
    canvas.drawCircle(const Offset(0, -6.2), 0.9, solidAccent);
    canvas.restore();
  }

  void _drawBrushPen(
    Canvas canvas,
    Paint stroke,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(math.pi * 0.25);
    final handle = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-2.2, -9.8, 4.4, 10.6),
      const Radius.circular(2.0),
    );
    canvas.drawRRect(handle, stroke);
    // Flexible brush tuft
    final tuft = Path()
      ..moveTo(-2.4, 0.8)
      ..quadraticBezierTo(-3.2, 5.2, 0, 9.6)
      ..quadraticBezierTo(3.2, 5.2, 2.4, 0.8)
      ..close();
    canvas.drawPath(tuft, Paint()..color = accent.withValues(alpha: 0.35));
    canvas.drawPath(tuft, stroke);
    canvas.drawCircle(const Offset(0, 8.6), 0.7, solidAccent);
    canvas.restore();
  }

  void _drawGraphitePencil(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(math.pi * 0.25);
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-2.6, -9.4, 5.2, 12.6),
      const Radius.circular(0.8),
    );
    canvas.drawRRect(body, fillSoft);
    canvas.drawRRect(body, stroke);
    canvas.drawLine(const Offset(-0.9, -6.4), const Offset(-0.9, 3.2), thin);
    canvas.drawLine(const Offset(0.9, -6.4), const Offset(0.9, 3.2), thin);
    canvas.drawLine(const Offset(-2.6, -6.6), const Offset(2.6, -6.6), thin);
    // Sharpened wood cone
    final cone = Path()
      ..moveTo(-2.6, 3.2)
      ..lineTo(0, 9.6)
      ..lineTo(2.6, 3.2)
      ..close();
    canvas.drawPath(cone, stroke);
    // Graphite lead point
    final lead = Path()
      ..moveTo(-1.0, 7.2)
      ..lineTo(0, 9.6)
      ..lineTo(1.0, 7.2)
      ..close();
    canvas.drawPath(lead, solidAccent);
    canvas.restore();
  }

  void _drawHighlighter(
    Canvas canvas,
    Paint stroke,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(math.pi * 0.25);
    // Thick barrel
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-3.6, -9.2, 7.2, 12.4),
      const Radius.circular(1.8),
    );
    canvas.drawRRect(body, fillSoft);
    canvas.drawRRect(body, stroke);
    // Chisel nib with live highlighter accent fill
    final chisel = Path()
      ..moveTo(-2.6, 3.2)
      ..lineTo(2.6, 3.2)
      ..lineTo(1.6, 8.8)
      ..lineTo(-2.6, 6.8)
      ..close();
    canvas.drawPath(chisel, solidAccent);
    canvas.drawPath(chisel, stroke);
    // Tiny underline stroke below nib
    canvas.drawLine(
      const Offset(-3.8, 10.2),
      const Offset(3.4, 10.2),
      Paint()
        ..color = accent.withValues(alpha: 0.65)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _drawEraser(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(-math.pi * 0.2);
    // Two-tone eraser in paper sleeve
    final whole = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-6.4, -4.0, 12.8, 8.0),
      const Radius.circular(2.0),
    );
    canvas.drawRRect(whole, fillSoft);
    final sleeve = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-0.8, -4.0, 7.2, 8.0),
      const Radius.circular(1.8),
    );
    canvas.drawRRect(sleeve, Paint()..color = color.withValues(alpha: 0.14));
    canvas.drawRRect(whole, stroke);
    canvas.drawLine(const Offset(-0.8, -4.0), const Offset(-0.8, 4.0), thin);
    canvas.restore();
    // Little wipe line
    canvas.drawLine(const Offset(4.4, 18.6), const Offset(13.6, 18.6), thin);
    canvas.drawCircle(const Offset(16.2, 18.6), 0.8, solidAccent);
  }

  void _drawLasso(Canvas canvas, Paint stroke, Paint solidAccent) {
    final loop = Path()
      ..addOval(const Rect.fromLTWH(4.0, 4.4, 15.2, 12.4));
    for (final metric in loop.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        final end = math.min(d + 2.6, metric.length);
        canvas.drawPath(metric.extractPath(d, end), stroke);
        d += 4.8;
      }
    }
    canvas.drawCircle(const Offset(18.0, 15.6), 1.7, solidAccent);
    canvas.drawPath(
      Path()
        ..moveTo(18.0, 17.2)
        ..quadraticBezierTo(18.4, 19.6, 15.6, 20.0),
      stroke,
    );
  }

  void _drawRuler(Canvas canvas, Paint stroke, Paint thin, Paint fillSoft) {
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(-math.pi * 0.25);
    final r = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-10.0, -3.6, 20.0, 7.2),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(r, fillSoft);
    canvas.drawRRect(r, stroke);
    for (double x = -7.0; x <= 7.0; x += 2.8) {
      final h = (x.abs() % 5.6 < 0.5) ? 3.2 : 2.0;
      canvas.drawLine(Offset(x, -3.5), Offset(x, -3.5 + h), thin);
    }
    canvas.restore();
  }

  void _drawTextBox(Canvas canvas, Paint stroke, Paint thin, Paint fillSoft) {
    final frame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4.0, 4.0, 16.0, 16.0),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(frame, fillSoft);
    canvas.drawRRect(frame, thin);
    canvas.drawLine(const Offset(7.8, 8.2), const Offset(16.2, 8.2), stroke);
    canvas.drawLine(const Offset(12.0, 8.2), const Offset(12.0, 16.4), stroke);
    canvas.drawLine(const Offset(9.8, 16.4), const Offset(14.2, 16.4), stroke);
  }

  void _drawLatex(Canvas canvas, Paint stroke, Paint fillSoft) {
    final frame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3.8, 3.8, 16.4, 16.4),
      const Radius.circular(3.2),
    );
    canvas.drawRRect(frame, fillSoft);
    final sigma = Path()
      ..moveTo(16.6, 7.2)
      ..lineTo(7.8, 7.2)
      ..lineTo(13.0, 12.0)
      ..lineTo(7.8, 16.8)
      ..lineTo(16.6, 16.8);
    canvas.drawPath(sigma, stroke);
  }

  void _drawImageInsert(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint fillSoft,
    Paint solidAccent,
  ) {
    final frame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3.8, 4.8, 16.4, 14.4),
      const Radius.circular(2.6),
    );
    canvas.drawRRect(frame, fillSoft);
    canvas.drawRRect(frame, stroke);
    canvas.drawCircle(const Offset(8.6, 9.2), 1.5, solidAccent);
    final hills = Path()
      ..moveTo(4.6, 17.6)
      ..lineTo(9.8, 12.4)
      ..lineTo(13.2, 15.6)
      ..lineTo(15.6, 13.4)
      ..lineTo(19.6, 17.6);
    canvas.drawPath(hills, thin);
  }

  void _drawLaser(
    Canvas canvas,
    Paint stroke,
    Paint thin,
    Paint solidAccent,
  ) {
    canvas.drawCircle(const Offset(12, 12), 2.8, solidAccent);
    canvas.drawCircle(const Offset(12, 12), 5.6, thin..color = accent.withValues(alpha: 0.7));
    for (var i = 0; i < 6; i++) {
      final a = i * (math.pi / 3.0);
      canvas.drawLine(
        Offset(12 + math.cos(a) * 6.8, 12 + math.sin(a) * 6.8),
        Offset(12 + math.cos(a) * 9.6, 12 + math.sin(a) * 9.6),
        stroke..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KandlyGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.accent != accent ||
      oldDelegate.filled != filled;
}
