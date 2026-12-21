import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_surface_card.dart';

/// Strategic editorial animation showing a Kandly pencil sketching a flowing ink
/// line while waiting for the evaluator model to review the student's answer.
class WritingPencilLoader extends StatefulWidget {
  const WritingPencilLoader({
    super.key,
    this.width = 180,
    this.height = 56,
    this.inkColor,
    this.accentColor,
  });

  final double width;
  final double height;
  final Color? inkColor;
  final Color? accentColor;

  @override
  State<WritingPencilLoader> createState() => _WritingPencilLoaderState();
}

class _WritingPencilLoaderState extends State<WritingPencilLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.65;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final ink = widget.inkColor ?? k.inkPrimary;
    final accent = widget.accentColor ?? k.accent;

    return Semantics(
      label: 'Lápiz escribiendo mientras se revisa tu respuesta',
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, _) => CustomPaint(
            painter: _WritingPencilPainter(
              progress: _controller.value,
              inkColor: ink,
              accentColor: accent,
              ruleColor: k.borderStrong,
            ),
          ),
        ),
      ),
    );
  }
}

class _WritingPencilPainter extends CustomPainter {
  _WritingPencilPainter({
    required this.progress,
    required this.inkColor,
    required this.accentColor,
    required this.ruleColor,
  });

  final double progress;
  final Color inkColor;
  final Color accentColor;
  final Color ruleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final leftPad = 14.0;
    final rightPad = 24.0;
    final spanX = math.max(10.0, size.width - leftPad - rightPad);
    final baseY = size.height * 0.78;

    // Subtle ruled notebook baseline
    canvas.drawLine(
      Offset(leftPad - 4, baseY + 4),
      Offset(size.width - rightPad + 10, baseY + 4),
      Paint()
        ..color = ruleColor.withValues(alpha: 0.45)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    final isWriting = progress <= 0.78;
    final writeT = isWriting
        ? Curves.easeInOutCubic.transform(progress / 0.78)
        : 1.0;
    final liftT = isWriting
        ? 0.0
        : Curves.easeInOut.transform((progress - 0.78) / 0.22);
    final trailAlpha = isWriting ? 1.0 : (1.0 - liftT).clamp(0.0, 1.0);

    Offset pointAt(double t) {
      final x = leftPad + spanX * t;
      final wave = math.sin(t * math.pi * 4.5) * 4.2 +
          math.sin(t * math.pi * 9.0) * 1.4;
      return Offset(x, baseY - 2.0 + wave);
    }

    // Draw flowing cursive ink trail
    if (writeT > 0.01 && trailAlpha > 0.01) {
      final path = Path();
      const steps = 48;
      final maxStep = math.max(1, (steps * writeT).round());
      for (var i = 0; i <= maxStep; i++) {
        final pt = pointAt(i / steps);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = inkColor.withValues(alpha: 0.85 * trailAlpha)
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Pencil tip travels along wave while writing, then gently lifts back to start
    final tip = isWriting
        ? pointAt(writeT)
        : Offset.lerp(pointAt(1.0), pointAt(0.0), liftT)! -
            Offset(0, math.sin(liftT * math.pi) * 10.0);
    final tilt = -0.68 + (isWriting ? math.sin(progress * 18.0) * 0.07 : 0.08);

    _drawPencil(canvas, tip, tilt);
  }

  void _drawPencil(Canvas canvas, Offset tip, double angle) {
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(angle);

    // Tip points right at (0, 0), body extends along +x / -y rotated up-right
    final woodCone = Path()
      ..moveTo(0, 0)
      ..lineTo(9, -3.8)
      ..lineTo(9, 3.8)
      ..close();
    canvas.drawPath(
      woodCone,
      Paint()..color = const Color(0xFFF2D4B0),
    );

    final graphite = Path()
      ..moveTo(0, 0)
      ..lineTo(3.3, -1.4)
      ..lineTo(3.3, 1.4)
      ..close();
    canvas.drawPath(
      graphite,
      Paint()..color = inkColor,
    );

    // Painted wooden shaft
    final bodyRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(8.5, -3.8, 22.0, 7.6),
      const Radius.circular(1.0),
    );
    canvas.drawRRect(bodyRect, Paint()..color = accentColor);

    // Subtle ridge highlight along barrel
    canvas.drawLine(
      const Offset(9.5, -1.5),
      const Offset(29.5, -1.5),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    // Metallic ferrule
    canvas.drawRect(
      const Rect.fromLTWH(30.5, -3.9, 4.2, 7.8),
      Paint()..color = const Color(0xFFC6C1B8),
    );

    // Soft rounded eraser cap
    final eraser = RRect.fromRectAndCorners(
      const Rect.fromLTWH(34.7, -3.6, 5.2, 7.2),
      topRight: const Radius.circular(3.0),
      bottomRight: const Radius.circular(3.0),
    );
    canvas.drawRRect(eraser, Paint()..color = const Color(0xFFE4A39B));

    // Crisp outline around wood cone + body
    final outline = Paint()
      ..color = inkColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(woodCone, outline);
    canvas.drawRRect(bodyRect, outline);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WritingPencilPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.inkColor != inkColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.ruleColor != ruleColor;
  }
}

/// Prominent editorial loading card shown while the evaluator model reviews an answer.
class EvaluatingAnswerCard extends StatelessWidget {
  const EvaluatingAnswerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return KandlySurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      backgroundColor: k.accentSoft,
      borderColor: k.accent.withValues(alpha: 0.28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WritingPencilLoader(
            width: 190,
            height: 54,
            inkColor: k.inkPrimary,
            accentColor: k.accent,
          ),
          const SizedBox(height: 8),
          Text(
            'Revisando tu respuesta...',
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(color: k.accentInk),
          ),
          const SizedBox(height: 4),
          Text(
            'Contrastando tus ideas con la rúbrica de tu nota',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: k.inkSecondary),
          ),
        ],
      ),
    );
  }
}
