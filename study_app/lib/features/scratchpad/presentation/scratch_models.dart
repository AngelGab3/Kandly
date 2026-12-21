import 'dart:ui' show Color;

enum ScratchTool { pen, highlighter, eraser }

enum ScratchPaperPattern { grid, dots, ruled, blank }

class ScratchPoint {
  const ScratchPoint({
    required this.x,
    required this.y,
    required this.pressure,
  });

  final double x;
  final double y;
  final double pressure;

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'p': pressure};
}

class ScratchStroke {
  ScratchStroke({
    required this.color,
    required this.baseWidth,
    this.opacity = 1.0,
    this.isHighlighter = false,
    List<ScratchPoint>? points,
  }) : points = points ?? [];

  final Color color;
  final double baseWidth;
  final double opacity;
  final bool isHighlighter;
  final List<ScratchPoint> points;

  ScratchStroke clone() => ScratchStroke(
    color: color,
    baseWidth: baseWidth,
    opacity: opacity,
    isHighlighter: isHighlighter,
    points: List<ScratchPoint>.from(points),
  );

  Map<String, dynamic> toJson() => {
    'color': color.toARGB32(),
    'base_width': baseWidth,
    'opacity': opacity,
    'is_highlighter': isHighlighter,
    'points': points.map((p) => p.toJson()).toList(),
  };
}
