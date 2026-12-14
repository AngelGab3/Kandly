import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/appearance_prefs.dart';
import '../theme/kandly_theme.dart';

enum PopoverDirection { below, right, above }

/// Displays a CollaNote × Atelier Editorial anchored popover with a directional arrow
/// pointing directly to [anchorKey]. Automatically clamps inside viewport safe bounds.
Future<T?> showKandlyAnchoredPopover<T>({
  required BuildContext context,
  required GlobalKey? anchorKey,
  required WidgetBuilder builder,
  PopoverDirection direction = PopoverDirection.below,
  double maxWidth = 340,
  double maxHeight = 480,
  Color? arrowColor,
  double gap = 8.0,
}) {
  Rect? anchorRect;
  final anchorCtx = anchorKey?.currentContext;
  if (anchorCtx != null) {
    final box = anchorCtx.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final topLeft = box.localToGlobal(Offset.zero);
      anchorRect = topLeft & box.size;
    }
  }

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar menú',
    barrierColor: Colors.black.withValues(alpha: 0.08),
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (dialogCtx, _, _) {
      return _AnchoredPopoverLayout(
        anchorRect: anchorRect,
        direction: direction,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        arrowColor: arrowColor,
        gap: gap,
        child: builder(dialogCtx),
      );
    },
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          alignment: switch (direction) {
            PopoverDirection.below => Alignment.topCenter,
            PopoverDirection.right => Alignment.centerLeft,
            PopoverDirection.above => Alignment.bottomCenter,
          },
          child: child,
        ),
      );
    },
  );
}

class _AnchoredPopoverLayout extends ConsumerWidget {
  const _AnchoredPopoverLayout({
    required this.anchorRect,
    required this.direction,
    required this.maxWidth,
    required this.maxHeight,
    required this.arrowColor,
    required this.gap,
    required this.child,
  });

  final Rect? anchorRect;
  final PopoverDirection direction;
  final double maxWidth;
  final double maxHeight;
  final Color? arrowColor;
  final double gap;
  final Widget child;

  static const double _arrowSize = 10.0;
  static const double _screenMargin = 12.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.kandly;
    final reduceTransparency = ref.watch(reduceTransparencyProvider);
    final mq = MediaQuery.of(context);
    final screen = mq.size;
    final pad = mq.padding;

    final safeLeft = pad.left + _screenMargin;
    final safeTop = pad.top + _screenMargin;
    final safeRight = screen.width - pad.right - _screenMargin;
    final safeBottom = screen.height - pad.bottom - _screenMargin;
    final availW = math.max(200.0, safeRight - safeLeft);
    final availH = math.max(180.0, safeBottom - safeTop);

    final popW = math.min(maxWidth, availW);
    final popMaxH = math.min(maxHeight, availH);

    // Compute anchor fallback (center-top) if no anchorRect available
    final rect = anchorRect ??
        Rect.fromCenter(
          center: Offset(screen.width * 0.5, safeTop + 36),
          width: 40,
          height: 40,
        );

    double left;
    double top;
    double arrowOffset = popW * 0.5;

    switch (direction) {
      case PopoverDirection.below:
        left = (rect.center.dx - popW * 0.5).clamp(safeLeft, safeRight - popW);
        top = (rect.bottom + gap).clamp(
          safeTop,
          math.max(safeTop, safeBottom - 160),
        );
        arrowOffset = (rect.center.dx - left).clamp(22.0, popW - 22.0);
      case PopoverDirection.right:
        left = (rect.right + gap).clamp(safeLeft, safeRight - popW);
        top = (rect.center.dy - math.min(popMaxH, 340) * 0.45).clamp(
          safeTop,
          math.max(safeTop, safeBottom - math.min(popMaxH, 360)),
        );
        arrowOffset = (rect.center.dy - top).clamp(26.0, popMaxH - 26.0);
      case PopoverDirection.above:
        left = (rect.center.dx - popW * 0.5).clamp(safeLeft, safeRight - popW);
        top = (rect.top - gap - math.min(popMaxH, 260)).clamp(
          safeTop,
          math.max(safeTop, safeBottom - 160),
        );
        arrowOffset = (rect.center.dx - left).clamp(22.0, popW - 22.0);
    }

    final effectiveMaxH = math.max(140.0, math.min(popMaxH, safeBottom - top));
    final fillColor = reduceTransparency
        ? k.surfaceRaised
        : k.surfaceRaised.withValues(alpha: k.isDark ? 0.94 : 0.95);
    final resolvedArrowColor = arrowColor ?? fillColor;

    final bodyCard = Container(
      width: popW,
      constraints: BoxConstraints(maxHeight: effectiveMaxH),
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: k.borderStrong.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: k.shadowTint.withValues(alpha: k.isDark ? 0.6 : 0.18),
            blurRadius: 28,
            offset: const Offset(0, 12),
            spreadRadius: -4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: reduceTransparency
            ? Material(color: Colors.transparent, child: child)
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Material(color: Colors.transparent, child: child),
              ),
      ),
    );

    return Stack(
      children: [
        Positioned(
          left: direction == PopoverDirection.right ? left : left,
          top: direction == PopoverDirection.below ? top : top,
          child: direction == PopoverDirection.right
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                        top: math.max(16.0, arrowOffset - _arrowSize),
                      ),
                      child: CustomPaint(
                        size: const Size(_arrowSize, _arrowSize * 2),
                        painter: _PopoverArrowPainter(
                          direction: direction,
                          fillColor: resolvedArrowColor,
                          borderColor: k.borderStrong.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    bodyCard,
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (direction == PopoverDirection.below)
                      Padding(
                        padding: EdgeInsets.only(
                          left: math.max(16.0, arrowOffset - _arrowSize),
                        ),
                        child: CustomPaint(
                          size: const Size(_arrowSize * 2, _arrowSize),
                          painter: _PopoverArrowPainter(
                            direction: direction,
                            fillColor: resolvedArrowColor,
                            borderColor: k.borderStrong.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    bodyCard,
                    if (direction == PopoverDirection.above)
                      Padding(
                        padding: EdgeInsets.only(
                          left: math.max(16.0, arrowOffset - _arrowSize),
                        ),
                        child: CustomPaint(
                          size: const Size(_arrowSize * 2, _arrowSize),
                          painter: _PopoverArrowPainter(
                            direction: direction,
                            fillColor: resolvedArrowColor,
                            borderColor: k.borderStrong.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _PopoverArrowPainter extends CustomPainter {
  const _PopoverArrowPainter({
    required this.direction,
    required this.fillColor,
    required this.borderColor,
  });

  final PopoverDirection direction;
  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final borderPath = Path();
    switch (direction) {
      case PopoverDirection.below:
        path
          ..moveTo(0, size.height)
          ..lineTo(size.width * 0.5, 0)
          ..lineTo(size.width, size.height)
          ..close();
        borderPath
          ..moveTo(0, size.height)
          ..lineTo(size.width * 0.5, 0)
          ..lineTo(size.width, size.height);
      case PopoverDirection.right:
        path
          ..moveTo(size.width, 0)
          ..lineTo(0, size.height * 0.5)
          ..lineTo(size.width, size.height)
          ..close();
        borderPath
          ..moveTo(size.width, 0)
          ..lineTo(0, size.height * 0.5)
          ..lineTo(size.width, size.height);
      case PopoverDirection.above:
        path
          ..moveTo(0, 0)
          ..lineTo(size.width * 0.5, size.height)
          ..lineTo(size.width, 0)
          ..close();
        borderPath
          ..moveTo(0, 0)
          ..lineTo(size.width * 0.5, size.height)
          ..lineTo(size.width, 0);
    }
    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      borderPath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _PopoverArrowPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.direction != direction;
}
