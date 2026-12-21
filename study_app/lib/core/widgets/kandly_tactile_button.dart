import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/kandly_theme.dart';

/// Chunky, tactile stationery button with a subtle bottom depth ledge that
/// presses down smoothly on tap (inspired by Duolingo × Kilonotes).
class KandlyTactileButton extends StatefulWidget {
  const KandlyTactileButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.trailingIcon,
    this.backgroundColor,
    this.depthColor,
    this.foregroundColor,
    this.borderColor,
    this.radius = 18,
    this.depth = 3.5,
    this.minHeight = 48,
    this.compact = false,
    this.padding,
    this.expanded = false,
  }) : isTonal = false;

  const KandlyTactileButton.tonal({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.trailingIcon,
    this.backgroundColor,
    this.depthColor,
    this.foregroundColor,
    this.borderColor,
    this.radius = 16,
    this.depth = 2.5,
    this.minHeight = 44,
    this.compact = false,
    this.padding,
    this.expanded = false,
  }) : isTonal = true;

  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final Color? backgroundColor;
  final Color? depthColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final double radius;
  final double depth;
  final double minHeight;
  final bool compact;
  final EdgeInsetsGeometry? padding;
  final bool expanded;
  final bool isTonal;

  @override
  State<KandlyTactileButton> createState() => _KandlyTactileButtonState();
}

class _KandlyTactileButtonState extends State<KandlyTactileButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final enabled = widget.onPressed != null;

    final Color bg;
    final Color ledge;
    final Color fg;
    final Color? border;

    if (!enabled) {
      bg = k.surfaceSunken;
      ledge = k.borderStrong;
      fg = k.inkMuted;
      border = k.borderSubtle;
    } else if (widget.isTonal) {
      bg = widget.backgroundColor ?? k.surfaceRaised;
      fg = widget.foregroundColor ?? k.inkPrimary;
      ledge = widget.depthColor ??
          Color.lerp(bg, k.isDark ? Colors.black : const Color(0xFF8A5D46), 0.16)!;
      border = widget.borderColor ?? k.borderStrong;
    } else {
      bg = widget.backgroundColor ?? k.accentCta;
      fg = widget.foregroundColor ?? k.onAccent;
      ledge = widget.depthColor ?? k.ctaDepth;
      border = widget.borderColor;
    }

    final activeDepth = (_pressed && enabled) ? 0.5 : widget.depth;
    final topOffset = (_pressed && enabled) ? (widget.depth - 0.5) : 0.0;
    final effPadding = widget.padding ??
        EdgeInsets.symmetric(
          horizontal: widget.compact ? 14 : 20,
          vertical: widget.compact ? 9 : 12,
        );

    final content = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 90),
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.only(top: topOffset, bottom: activeDepth),
      constraints: BoxConstraints(minHeight: widget.minHeight),
      padding: effPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.radius),
        border: border != null ? Border.all(color: border, width: 1.2) : null,
        boxShadow: [
          BoxShadow(
            color: ledge,
            offset: Offset(0, activeDepth),
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: widget.compact ? 15 : 17, color: fg),
            SizedBox(width: widget.compact ? 6 : 8),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.fontDisplay,
                fontSize: widget.compact ? 13.5 : 15.5,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
          if (widget.trailingIcon != null) ...[
            SizedBox(width: widget.compact ? 5 : 7),
            Icon(
              widget.trailingIcon,
              size: widget.compact ? 14 : 16,
              color: fg,
            ),
          ],
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  widget.onPressed?.call();
                }
              : null,
          child: content,
        ),
      ),
    );
  }
}
