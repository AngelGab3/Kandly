import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/kandly_theme.dart';

/// Decorative semi-transparent washi tape strip for stationery cards and covers.
class WashiTapeStrip extends StatelessWidget {
  const WashiTapeStrip({
    super.key,
    this.color,
    this.width = 64,
    this.height = 18,
    this.angle = -0.1,
    this.striped = true,
  });

  final Color? color;
  final double width;
  final double height;
  final double angle;
  final bool striped;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final tint = color ?? (k.isDark ? k.accent.withValues(alpha: 0.34) : k.butterTint);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Transform.rotate(
          angle: angle,
          child: SizedBox(
            width: width,
            height: height,
            child: CustomPaint(
              painter: _WashiTapePainter(
                color: tint.withValues(alpha: k.isDark ? 0.55 : 0.78),
                striped: striped,
                isDark: k.isDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WashiTapePainter extends CustomPainter {
  const _WashiTapePainter({
    required this.color,
    required this.striped,
    required this.isDark,
  });

  final Color color;
  final bool striped;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    // Torn serrated left and right tape edges
    final path = Path()
      ..moveTo(2.5, 0)
      ..lineTo(size.width - 2.5, 0)
      ..lineTo(size.width, size.height * 0.25)
      ..lineTo(size.width - 2.0, size.height * 0.5)
      ..lineTo(size.width, size.height * 0.78)
      ..lineTo(size.width - 2.5, size.height)
      ..lineTo(2.5, size.height)
      ..lineTo(0, size.height * 0.75)
      ..lineTo(2.0, size.height * 0.5)
      ..lineTo(0, size.height * 0.24)
      ..close();

    canvas.drawPath(path, Paint()..color = color);

    if (striped) {
      canvas.save();
      canvas.clipPath(path);
      final stripePaint = Paint()
        ..color = (isDark ? Colors.white : Colors.white).withValues(alpha: isDark ? 0.14 : 0.42)
        ..strokeWidth = 3.0;
      for (double x = -size.height; x < size.width + size.height; x += 9.5) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height * 0.85, 0),
          stripePaint,
        );
      }
      canvas.restore();
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = (isDark ? Colors.white : const Color(0xFF7D5D48))
            .withValues(alpha: isDark ? 0.14 : 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _WashiTapePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.striped != striped ||
      oldDelegate.isDark != isDark;
}

/// Soft squircle pastel icon container used across bento cards, nav, and settings.
class PastelIconBadge extends StatelessWidget {
  const PastelIconBadge({
    super.key,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    this.size = 38,
    this.iconSize = 19,
    this.radius = 13,
    this.borderColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final double size;
  final double iconSize;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? iconColor.withValues(alpha: 0.18),
          width: 1.0,
        ),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

/// Cozy rounded pill badge with optional icon and Nunito bold label.
class KandlyPillBadge extends StatelessWidget {
  const KandlyPillBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
    this.borderColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.fontSize = 12,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.0)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 1, color: foregroundColor),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.fontDisplay,
                fontSize: fontSize,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtle dashed stationery container outline for "Create new" placeholder tiles.
class DashedStationeryBox extends StatelessWidget {
  const DashedStationeryBox({
    super.key,
    required this.child,
    this.radius = 20,
    this.color,
    this.fillColor,
  });

  final Widget child;
  final double radius;
  final Color? color;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: color ?? k.borderStrong,
        fillColor: fillColor ?? k.surfaceRaised.withValues(alpha: 0.65),
        radius: radius,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.fillColor,
    required this.radius,
  });

  final Color color;
  final Color fillColor;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius));
    canvas.drawRRect(rrect, Paint()..color = fillColor);

    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      const dash = 6.0;
      const gap = 4.5;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.radius != radius;
}
