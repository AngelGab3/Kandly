import 'package:flutter/material.dart';

import '../theme/kandly_theme.dart';

class PaperGrainOverlay extends StatelessWidget {
  const PaperGrainOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return ColoredBox(
      color: k.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: k.grainOpacity,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage('assets/textures/paper_grain_128.png'),
                        repeat: ImageRepeat.repeat,
                        filterQuality: FilterQuality.low,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
