import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/animated_hand_underline.dart';
import '../../../core/widgets/editorial_svg_accent.dart';

class HypercorrectionBanner extends StatefulWidget {
  const HypercorrectionBanner({
    super.key,
    required this.detectedErrors,
  });

  final List<String> detectedErrors;

  @override
  State<HypercorrectionBanner> createState() => _HypercorrectionBannerState();
}

class _HypercorrectionBannerState extends State<HypercorrectionBanner> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      SemanticsService.sendAnnouncement(
        View.of(context),
        'Efecto hipercorrección activado. Se generará contraejemplo visual.',
        TextDirection.ltr,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      label: 'Efecto hipercorrección activado. Se generará contraejemplo visual.',
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: k.dangerSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: k.accent.withValues(alpha: 0.65), width: 1.4),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: 0,
              top: 0,
              child: EditorialSvgAccent(
                assetPath: 'assets/illustrations/concentric_rings.svg',
                width: 44,
                height: 44,
                opacity: 0.35,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const EditorialSvgAccent(
                      assetPath: 'assets/illustrations/starburst_4pt.svg',
                      width: 18,
                      height: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'HIPERCORRECCIÓN ACTIVADA (CONFIANZA ALTA)',
                        style: AppTheme.labelMeta(context, color: k.danger)
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'El sistema compilará una tarjeta contraejemplo enfocada en el caso límite que rompió la hipótesis.',
                  style: textTheme.bodyMedium?.copyWith(color: k.inkPrimary),
                ),
                if (widget.detectedErrors.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    widget.detectedErrors.first,
                    style: textTheme.titleSmall?.copyWith(color: k.inkPrimary),
                  ),
                  const SizedBox(height: 4),
                  const AnimatedHandUnderline(width: 190, height: 12),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
