import 'dart:ui' show Color;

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
    List<ScratchPoint>? points,
  }) : points = points ?? [];

  final Color color;
  final double baseWidth;
  final List<ScratchPoint> points;

  Map<String, dynamic> toJson() => {
    'color': color.toARGB32(),
    'base_width': baseWidth,
    'points': points.map((p) => p.toJson()).toList(),
  };
}
