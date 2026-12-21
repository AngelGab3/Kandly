import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/appearance_prefs.dart';
import '../theme/kandly_theme.dart';

/// Translucent Liquid Glass surface used sparingly for pinned bars.
/// Falls back automatically to a solid surface when Reduce Transparency or
/// system high-contrast is enabled.
class KandlyGlassBar extends ConsumerWidget {
  const KandlyGlassBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    this.topBorder = true,
    this.bottomBorder = false,
    this.borderRadius = BorderRadius.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool topBorder;
  final bool bottomBorder;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.kandly;
    final reduceTransparency =
        ref.watch(reduceTransparencyProvider) ||
        MediaQuery.highContrastOf(context);

    final hasRadius = borderRadius != BorderRadius.zero;
    final decoration = BoxDecoration(
      color: reduceTransparency ? k.surfaceRaised : k.surfaceGlass,
      borderRadius: borderRadius,
      border: hasRadius
          ? Border.all(
              color: reduceTransparency ? k.borderSubtle : k.borderStrong.withValues(alpha: 0.45),
              width: 1.0,
            )
          : Border(
              top: topBorder
                  ? BorderSide(
                      color: reduceTransparency ? k.borderSubtle : k.glassBorder,
                    )
                  : BorderSide.none,
              bottom: bottomBorder
                  ? BorderSide(color: k.borderSubtle)
                  : BorderSide.none,
            ),
    );

    final inner = Container(
      decoration: decoration,
      padding: padding,
      child: child,
    );

    if (reduceTransparency) {
      return inner;
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: inner,
      ),
    );
  }
}
