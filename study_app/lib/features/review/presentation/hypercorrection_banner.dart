import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/animated_hand_underline.dart';
import '../../../core/widgets/kandly_stationery_decor.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../session/presentation/math_markdown_text.dart';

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
        'Revisión prioritaria activada. Preparamos un contraejemplo para tu próximo repaso.',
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
      label:
          'Revisión prioritaria activada. Preparamos un contraejemplo para tu próximo repaso.',
      child: KandlySurfaceCard(
        padding: const EdgeInsets.all(20),
        backgroundColor: k.dangerSoft,
        borderColor: k.danger.withValues(alpha: 0.28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KandlyPillBadge(
              icon: CupertinoIcons.bookmark_fill,
              label: 'Revisión prioritaria',
              backgroundColor: k.surfaceRaised.withValues(
                alpha: k.isDark ? 0.5 : 0.9,
              ),
              foregroundColor: k.danger,
            ),
            const SizedBox(height: 10),
            Text(
              'Estabas seguro, pero faltó un punto clave. Preparamos un contraejemplo para tu próximo repaso.',
              style: textTheme.bodyMedium?.copyWith(color: k.inkPrimary),
            ),
            if (widget.detectedErrors.isNotEmpty) ...[
              const SizedBox(height: 12),
              MathMarkdownText(
                widget.detectedErrors.first,
                textStyle: textTheme.titleSmall?.copyWith(
                  color: k.inkPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              const AnimatedHandUnderline(width: 190, height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
