import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../notebooks/presentation/page_canvas_view.dart';
import 'scratch_models.dart';
import 'stroke_painter.dart';

class ScratchpadCanvasBox extends StatelessWidget {
  const ScratchpadCanvasBox({
    super.key,
    required this.boundaryKey,
    required this.strokes,
    required this.revision,
    required this.stylusOnly,
    this.paperPattern = ScratchPaperPattern.grid,
    this.expanded = false,
    this.activeTool = ScratchTool.pen,
    this.eraserCursor,
    this.eraserRadius = 18.0,
    required this.onPointerDown,
    required this.onPointerMove,
    required this.onPointerEnd,
  });

  final GlobalKey boundaryKey;
  final List<ScratchStroke> strokes;
  final int revision;
  final bool stylusOnly;
  final ScratchPaperPattern paperPattern;
  final bool expanded;
  final ScratchTool activeTool;
  final Offset? eraserCursor;
  final double eraserRadius;
  final PointerDownEventListener onPointerDown;
  final PointerMoveEventListener onPointerMove;
  final ValueChanged<PointerEvent> onPointerEnd;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final compact = MediaQuery.sizeOf(context).width < 680;
    final height = compact ? (expanded ? 300.0 : 210.0) : (expanded ? 390.0 : 276.0);

    final hintText = switch (activeTool) {
      ScratchTool.eraser => 'Desliza el borrador sobre cualquier trazo para quitarlo',
      ScratchTool.highlighter => 'Resalta términos o pasos clave sobre el pizarrón',
      ScratchTool.pen => stylusOnly
          ? 'Solo Apple Pencil activo: escribe ecuaciones o diagramas...'
          : 'Escribe ecuaciones, matrices o notación de Dirac...',
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        height: height,
        decoration: BoxDecoration(
          border: Border.all(
            color: activeTool == ScratchTool.eraser
                ? k.accent.withValues(alpha: 0.45)
                : k.borderSubtle,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: <Type, GestureRecognizerFactory>{
            CanvasDrawingArenaRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  CanvasDrawingArenaRecognizer
                >(
                  () => CanvasDrawingArenaRecognizer(
                    shouldClaimPointer: (e) =>
                        shouldAcceptPointer(e, stylusOnly: stylusOnly),
                  ),
                  (instance) {
                    instance.shouldClaimPointer = (e) =>
                        shouldAcceptPointer(e, stylusOnly: stylusOnly);
                  },
                ),
          },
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
                  paperPattern: paperPattern,
                  eraserCursor: eraserCursor,
                  eraserRadius: eraserRadius,
                ),
                child: strokes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            hintText,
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
