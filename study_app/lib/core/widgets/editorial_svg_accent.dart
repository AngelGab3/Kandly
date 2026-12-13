import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class EditorialSvgAccent extends StatelessWidget {
  const EditorialSvgAccent({
    super.key,
    required this.assetPath,
    this.width,
    this.height,
    this.opacity = 1.0,
    this.tint,
    this.fit = BoxFit.contain,
  });

  final String assetPath;
  final double? width;
  final double? height;
  final double opacity;
  final Color? tint;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Opacity(
          opacity: opacity,
          child: SvgPicture.asset(
            assetPath,
            width: width,
            height: height,
            fit: fit,
            colorFilter: tint != null
                ? ColorFilter.mode(tint!, BlendMode.srcIn)
                : null,
          ),
        ),
      ),
    );
  }
}
