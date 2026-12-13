import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import 'scratch_models.dart';
import 'stroke_painter.dart';

class ScratchpadCanvasBox extends StatelessWidget {
  const ScratchpadCanvasBox({
    super.key,
    required this.boundaryKey,
    required this.strokes,
    required this.revision,
    required this.stylusOnly,
    required this.onPointerDown,
    required this.onPointerMove,
    required this.onPointerEnd,
  });

  final GlobalKey boundaryKey;
  final List<ScratchStroke> strokes;
  final int revision;
  final bool stylusOnly;
  final PointerDownEventListener onPointerDown;
  final PointerMoveEventListener onPointerMove;
  final ValueChanged<PointerEvent> onPointerEnd;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final compact = MediaQuery.sizeOf(context).width < 680;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: compact ? 196 : 228,
        decoration: BoxDecoration(
          border: Border.all(color: k.borderSubtle),
          borderRadius: BorderRadius.circular(16),
        ),
        child: GestureDetector(
          onPanStart: (_) {},
          onPanUpdate: (_) {},
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: onPointerDown,
            onPointerMove: onPointerMove,
            onPointerUp: onPointerEnd,
            onPointerCancel: onPointerEnd,
            child: RepaintBoundary(
              key: boundaryKey,
              child: CustomPaint(
                painter: StrokePainter(
                  strokes: strokes,
                  revision: revision,
                  paperColor: k.surfaceSunken,
                  gridColor: k.borderSubtle,
                ),
                child: strokes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            stylusOnly
                                ? 'Solo Apple Pencil activo: escribe ecuaciones o diagramas...'
                                : 'Escribe ecuaciones, matrices o notación de Dirac...',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: k.inkMuted),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
