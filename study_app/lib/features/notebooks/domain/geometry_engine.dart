import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'notebook_models.dart';

/// Uniform 64x64 pt spatial grid index for O(1) hit-testing on pages with thousands of strokes.
class SpatialStrokeIndex {
  SpatialStrokeIndex({this.cellSize = 64.0});

  final double cellSize;
  final Map<int, List<InkStroke>> _cells = {};

  int _cellKey(int gx, int gy) => (gx & 0xFFFF) | ((gy & 0xFFFF) << 16);

  void rebuild(List<InkStroke> strokes) {
    _cells.clear();
    for (final s in strokes) {
      insert(s);
    }
  }

  void insert(InkStroke stroke) {
    final b = stroke.bounds;
    if (b.isEmpty) return;
    final minX = (b.left / cellSize).floor();
    final maxX = (b.right / cellSize).floor();
    final minY = (b.top / cellSize).floor();
    final maxY = (b.bottom / cellSize).floor();
    for (var gx = minX; gx <= maxX; gx++) {
      for (var gy = minY; gy <= maxY; gy++) {
        _cells.putIfAbsent(_cellKey(gx, gy), () => []).add(stroke);
      }
    }
  }

  List<InkStroke> queryRect(Rect area) {
    final minX = (area.left / cellSize).floor();
    final maxX = (area.right / cellSize).floor();
    final minY = (area.top / cellSize).floor();
    final maxY = (area.bottom / cellSize).floor();
    final seen = <String>{};
    final out = <InkStroke>[];
    for (var gx = minX; gx <= maxX; gx++) {
      for (var gy = minY; gy <= maxY; gy++) {
        final bucket = _cells[_cellKey(gx, gy)];
        if (bucket == null) continue;
        for (final s in bucket) {
          if (seen.add(s.id)) {
            out.add(s);
          }
        }
      }
    }
    return out;
  }

  List<InkStroke> queryPoint(Offset pt, double radius) {
    return queryRect(Rect.fromCircle(center: pt, radius: radius));
  }
}

/// Computes realistic stroke width factoring tool kind, Apple Pencil pressure, velocity & tilt.
double computeEffectiveStrokeWidth({
  required InkToolKind tool,
  required double baseWidth,
  required double pressure,
  double velocityPxPerMs = 0.0,
  double tiltRadians = 0.0,
}) {
  switch (tool) {
    case InkToolKind.technicalPen:
    case InkToolKind.dottedPen:
    case InkToolKind.dashedPen:
      return baseWidth.clamp(0.7, 24.0);
    case InkToolKind.outlinePen:
      return (baseWidth * 1.45).clamp(1.8, 32.0);
    case InkToolKind.pencil:
      final tiltBoost = 1.0 + (tiltRadians.abs().clamp(0.0, 1.1) * 0.45);
      final pFactor = pressure.clamp(0.35, 1.65);
      return (baseWidth * 0.95 * pFactor * tiltBoost).clamp(0.6, 26.0);
    case InkToolKind.highlighter:
      return (baseWidth * 3.8).clamp(8.0, 48.0);
    case InkToolKind.autoShape:
      return baseWidth.clamp(1.0, 20.0);
    case InkToolKind.brush:
      final tiltBoost = 1.0 + (tiltRadians.abs().clamp(0.0, 1.2) * 0.55);
      final pFactor = pressure.clamp(0.35, 2.0);
      return (baseWidth * 1.45 * pFactor * tiltBoost).clamp(1.5, 42.0);
    case InkToolKind.fountainPen:
      final pFactor = pressure.clamp(0.4, 1.75);
      // Slight ink thinning when moving fast, thicker when deliberate
      final velFactor = (1.12 - (velocityPxPerMs * 0.14)).clamp(0.72, 1.15);
      final tiltFactor = 1.0 + (tiltRadians.abs().clamp(0.0, 1.0) * 0.15);
      return (baseWidth * pFactor * velFactor * tiltFactor).clamp(0.6, 28.0);
  }
}

double distancePointToSegment(Offset p, Offset a, Offset b) {
  final dx = b.dx - a.dx;
  final dy = b.dy - a.dy;
  final lenSq = dx * dx + dy * dy;
  if (lenSq <= 1e-9) return (p - a).distance;
  final t = (((p.dx - a.dx) * dx) + ((p.dy - a.dy) * dy)) / lenSq;
  final clamped = t.clamp(0.0, 1.0);
  final proj = Offset(a.dx + clamped * dx, a.dy + clamped * dy);
  return (p - proj).distance;
}

bool strokeHitsCircle(InkStroke stroke, Offset center, double radius) {
  final pts = stroke.points;
  if (pts.isEmpty) return false;
  final effRadius = radius + stroke.baseWidth * 0.55;
  if (pts.length == 1) {
    return (pts.first.offset - center).distance <= effRadius;
  }
  for (var i = 0; i < pts.length - 1; i++) {
    if (distancePointToSegment(center, pts[i].offset, pts[i + 1].offset) <=
        effRadius) {
      return true;
    }
  }
  return false;
}

/// Vector eraser: returns all stroke IDs touched by the eraser circle.
Set<String> vectorEraseHitIds({
  required SpatialStrokeIndex index,
  required Offset center,
  required double radius,
  bool highlighterOnly = false,
}) {
  final candidates = index.queryPoint(center, radius + 24.0);
  final hit = <String>{};
  for (final s in candidates) {
    if (highlighterOnly && !s.isHighlighter) continue;
    if (strokeHitsCircle(s, center, radius)) {
      hit.add(s.id);
    }
  }
  return hit;
}

class PartialEraseOutcome {
  const PartialEraseOutcome({
    required this.removedStrokeIds,
    required this.addedStrokes,
  });

  final List<String> removedStrokeIds;
  final List<InkStroke> addedStrokes;

  bool get hasChanges => removedStrokeIds.isNotEmpty;
}

/// Exact circle-segment intersection parameters t in [0, 1] sorted ascending.
List<double> _segmentCircleIntersections(
  Offset a,
  Offset b,
  Offset center,
  double r,
) {
  final dx = b.dx - a.dx;
  final dy = b.dy - a.dy;
  final fx = a.dx - center.dx;
  final fy = a.dy - center.dy;
  final qa = dx * dx + dy * dy;
  if (qa <= 1e-9) return const [];
  final qb = 2.0 * (fx * dx + fy * dy);
  final qc = fx * fx + fy * fy - r * r;
  final disc = qb * qb - 4.0 * qa * qc;
  if (disc < 0) return const [];
  final sqrtD = math.sqrt(disc);
  final t1 = (-qb - sqrtD) / (2.0 * qa);
  final t2 = (-qb + sqrtD) / (2.0 * qa);
  final out = <double>[];
  if (t1 > 1e-6 && t1 < 1.0 - 1e-6) out.add(t1);
  if (t2 > 1e-6 && t2 < 1.0 - 1e-6 && (t2 - t1).abs() > 1e-6) out.add(t2);
  out.sort();
  return out;
}

InkPoint _lerpPoint(InkPoint a, InkPoint b, double t) => InkPoint(
  x: a.x + (b.x - a.x) * t,
  y: a.y + (b.y - a.y) * t,
  pressure: a.pressure + (b.pressure - a.pressure) * t,
  tilt: a.tilt + (b.tilt - a.tilt) * t,
  timestampMs: (a.timestampMs + (b.timestampMs - a.timestampMs) * t).round(),
  audioOffsetMs: a.audioOffsetMs,
);

/// Precision partial eraser: geometrically slices polylines outside the eraser disk into clean sub-strokes.
PartialEraseOutcome partialEraseStrokes({
  required SpatialStrokeIndex index,
  required Offset center,
  required double radius,
  required String Function() nextId,
  bool highlighterOnly = false,
}) {
  final candidates = index.queryPoint(center, radius + 24.0);
  final removedIds = <String>[];
  final addedStrokes = <InkStroke>[];

  for (final stroke in candidates) {
    if (highlighterOnly && !stroke.isHighlighter) continue;
    final effR = radius + (stroke.baseWidth * 0.35);
    if (!strokeHitsCircle(stroke, center, effR)) continue;

    removedIds.add(stroke.id);
    final pts = stroke.points;
    if (pts.length <= 1) continue;

    final pieces = <List<InkPoint>>[];
    var currentPiece = <InkPoint>[];

    bool isInside(Offset o) => (o - center).distance <= effR;

    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final ts = _segmentCircleIntersections(p0.offset, p1.offset, center, effR);
      final splits = <double>[0.0, ...ts, 1.0];

      for (var k = 0; k < splits.length - 1; k++) {
        final tA = splits[k];
        final tB = splits[k + 1];
        final midT = (tA + tB) * 0.5;
        final midPt = _lerpPoint(p0, p1, midT);
        if (!isInside(midPt.offset)) {
          final segStart = _lerpPoint(p0, p1, tA);
          final segEnd = _lerpPoint(p0, p1, tB);
          if (currentPiece.isEmpty) {
            currentPiece.add(segStart);
          } else if ((currentPiece.last.offset - segStart.offset).distance >
              0.5) {
            currentPiece.add(segStart);
          }
          currentPiece.add(segEnd);
        } else {
          if (currentPiece.length >= 2) {
            pieces.add(currentPiece);
          }
          currentPiece = <InkPoint>[];
        }
      }
    }
    if (currentPiece.length >= 2) {
      pieces.add(currentPiece);
    }

    for (final piece in pieces) {
      addedStrokes.add(
        stroke.copyWith(
          id: nextId(),
          isStraightLine: false,
          points: piece,
        ),
      );
    }
  }

  return PartialEraseOutcome(
    removedStrokeIds: removedIds,
    addedStrokes: addedStrokes,
  );
}

/// Ray-casting point-in-polygon check for freehand Lasso selection.
bool pointInPolygon(Offset pt, List<Offset> poly) {
  if (poly.length < 3) return false;
  var inside = false;
  for (int i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final xi = poly[i].dx;
    final yi = poly[i].dy;
    final xj = poly[j].dx;
    final yj = poly[j].dy;
    final intersect =
        ((yi > pt.dy) != (yj > pt.dy)) &&
        (pt.dx < (xj - xi) * (pt.dy - yi) / ((yj - yi) == 0 ? 1e-9 : (yj - yi)) + xi);
    if (intersect) inside = !inside;
  }
  return inside;
}

class LassoSelectionResult {
  const LassoSelectionResult({
    required this.strokeIds,
    required this.objectIds,
    required this.boundingBox,
    this.lassoPolygon = const [],
  });

  final Set<String> strokeIds;
  final Set<String> objectIds;
  final Rect boundingBox;
  /// Exact closed freehand contour drawn by the user (empty when rectangular marquee was used).
  final List<Offset> lassoPolygon;

  bool get isEmpty => strokeIds.isEmpty && objectIds.isEmpty;
}

/// Captures strokes and canvas objects inside either a freehand polygon or a rectangular marquee.
LassoSelectionResult computeLassoSelection({
  required List<InkStroke> strokes,
  required List<CanvasObject> objects,
  List<Offset>? polygon,
  Rect? rect,
}) {
  final selectedStrokes = <String>{};
  final selectedObjects = <String>{};
  Rect? unionBox;

  void expand(Rect r) {
    unionBox = unionBox == null ? r : unionBox!.expandToInclude(r);
  }

  final hasPoly = polygon != null && polygon.length >= 3;
  final polyBounds = hasPoly ? _pointsBounds(polygon) : Rect.zero;
  final capturedGroups = <String>{};

  for (final s in strokes) {
    if (s.points.isEmpty) continue;
    var captured = false;
    if (rect != null) {
      if (rect.overlaps(s.bounds)) {
        for (final p in s.points) {
          if (rect.contains(p.offset)) {
            captured = true;
            break;
          }
        }
      }
    } else if (hasPoly) {
      if (polyBounds.overlaps(s.bounds)) {
        var insideCount = 0;
        for (final p in s.points) {
          if (pointInPolygon(p.offset, polygon)) {
            insideCount++;
            if (insideCount >= 1) {
              captured = true;
              break;
            }
          }
        }
      }
    }
    if (captured) {
      selectedStrokes.add(s.id);
      expand(s.bounds);
      final gid = s.groupId;
      if (gid != null && gid.isNotEmpty) {
        capturedGroups.add(gid);
      }
    }
  }

  // Expand selection to include all sibling strokes sharing a captured groupId
  if (capturedGroups.isNotEmpty) {
    for (final s in strokes) {
      final gid = s.groupId;
      if (gid != null &&
          capturedGroups.contains(gid) &&
          selectedStrokes.add(s.id)) {
        expand(s.bounds);
      }
    }
  }

  for (final ob in objects) {
    final overlap = objectLassoOverlapFraction(
      ob.rect,
      rect: rect,
      polygon: polygon,
    );
    final centerHit = rect != null
        ? rect.overlaps(ob.rect) && rect.contains(ob.rect.center)
        : (hasPoly && pointInPolygon(ob.rect.center, polygon));
    if (overlap >= 0.10 || centerHit) {
      selectedObjects.add(ob.id);
      expand(ob.rect);
    }
  }

  return LassoSelectionResult(
    strokeIds: selectedStrokes,
    objectIds: selectedObjects,
    boundingBox: unionBox ?? Rect.zero,
    lassoPolygon: hasPoly ? List<Offset>.unmodifiable(polygon) : const [],
  );
}

/// Computes the fraction [0.0, 1.0] of [objRect] covered by a selection [rect] or [polygon].
double objectLassoOverlapFraction(
  Rect objRect, {
  Rect? rect,
  List<Offset>? polygon,
}) {
  final objArea = objRect.width * objRect.height;
  if (objArea <= 1e-6) return 0.0;

  if (rect != null) {
    if (!rect.overlaps(objRect)) return 0.0;
    final inter = rect.intersect(objRect);
    if (inter.width <= 0 || inter.height <= 0) return 0.0;
    return ((inter.width * inter.height) / objArea).clamp(0.0, 1.0);
  }

  if (polygon == null || polygon.length < 3) return 0.0;
  final polyBounds = _pointsBounds(polygon);
  if (!polyBounds.overlaps(objRect)) return 0.0;

  // Fast 10x10 stratified grid sampling -> exact 1% area resolution
  const grid = 10;
  var inside = 0;
  for (var gx = 0; gx < grid; gx++) {
    final x = objRect.left + objRect.width * ((gx + 0.5) / grid);
    for (var gy = 0; gy < grid; gy++) {
      final y = objRect.top + objRect.height * ((gy + 0.5) / grid);
      if (pointInPolygon(Offset(x, y), polygon)) {
        inside++;
      }
    }
  }
  return inside / (grid * grid);
}

/// Estimates tight dynamic initial box dimensions around a rendered LaTeX formula.
Size estimateTightLatexBoxSize(String latex, {double fontSize = 18.0}) {
  final clean = latex.trim();
  if (clean.isEmpty) return const Size(84, 34);

  final hasFraction = clean.contains(r'\frac') || clean.contains(r'\dfrac');
  final hasBigOp =
      clean.contains(r'\int') ||
      clean.contains(r'\sum') ||
      clean.contains(r'\prod') ||
      clean.contains(r'\lim');
  final lineBreaks = RegExp(r'\\\\').allMatches(clean).length;

  var display = clean
      .replaceAll(RegExp(r'\\(left|right|big|Big|mathrm|mathbf|mathit|text)'), '')
      .replaceAll(RegExp(r'\\(frac|dfrac)\b'), '')
      .replaceAll(RegExp(r'\\(int|sum|prod|lim|sqrt|partial|infty|cdot|times)'), 'X')
      .replaceAll(RegExp(r'\\[a-zA-Z]+'), 'xx')
      .replaceAll(RegExp(r'[{}\s$]'), '');

  final visibleUnits = math.max(2, display.length);
  final avgCharW = fontSize * 0.58;
  final rawW = visibleUnits * avgCharW + (hasFraction ? 18.0 : 12.0);
  final baseH = fontSize * 1.45;
  final rawH =
      baseH +
      (hasFraction ? fontSize * 1.15 : 0.0) +
      (hasBigOp ? fontSize * 0.6 : 0.0) +
      (lineBreaks * fontSize * 1.4) +
      8.0;

  return Size(
    rawW.clamp(56.0, 520.0),
    rawH.clamp(32.0, 260.0),
  );
}

/// Adapts a page's strokes and objects when switching between Portrait and Landscape.
/// Keeps content at 1:1 when it fits within [targetOrientation], or uniformly scales &
/// translates within [margin] so nothing is clipped at the edge.
NotebookPage reflowPageForOrientation(
  NotebookPage page,
  PageOrientation targetOrientation, {
  double margin = 20.0,
}) {
  if (page.orientation == targetOrientation) return page;

  Rect? contentBox;
  void includeRect(Rect r) {
    if (r.isEmpty && r.width == 0 && r.height == 0) return;
    contentBox = contentBox == null ? r : contentBox!.expandToInclude(r);
  }

  for (final s in page.strokes) {
    if (s.points.isNotEmpty) {
      includeRect(s.bounds);
    }
  }
  for (final o in page.objects) {
    includeRect(o.rect);
  }

  if (contentBox == null) {
    return page.copyWith(orientation: targetOrientation);
  }

  final box = contentBox!;
  final newW = targetOrientation.width;
  final newH = targetOrientation.height;

  // Already fits cleanly inside new orientation bounds -> keep exact 1:1 positions
  if (box.left >= 0 &&
      box.top >= 0 &&
      box.right <= newW &&
      box.bottom <= newH) {
    return page.copyWith(orientation: targetOrientation);
  }

  final availW = math.max(80.0, newW - margin * 2);
  final availH = math.max(80.0, newH - margin * 2);
  final sx = box.width > availW ? (availW / box.width) : 1.0;
  final sy = box.height > availH ? (availH / box.height) : 1.0;
  final scale = math.min(1.0, math.min(sx, sy));

  final anchorX = box.left;
  final anchorY = box.top;
  final scaledRight = anchorX + box.width * scale;
  final scaledBottom = anchorY + box.height * scale;

  var dx = 0.0;
  if (scaledRight > newW - margin) {
    dx -= scaledRight - (newW - margin);
  }
  if (anchorX + dx < margin) {
    dx += margin - (anchorX + dx);
  }

  var dy = 0.0;
  if (scaledBottom > newH - margin) {
    dy -= scaledBottom - (newH - margin);
  }
  if (anchorY + dy < margin) {
    dy += margin - (anchorY + dy);
  }

  Offset mapPt(Offset p) => Offset(
    anchorX + (p.dx - anchorX) * scale + dx,
    anchorY + (p.dy - anchorY) * scale + dy,
  );

  final nextStrokes = [
    for (final s in page.strokes)
      s.copyWith(
        baseWidth: (s.baseWidth * scale).clamp(0.5, 48.0),
        points: [
          for (final pt in s.points)
            pt.copyWith(
              x: mapPt(pt.offset).dx,
              y: mapPt(pt.offset).dy,
            ),
        ],
      ),
  ];

  final nextObjects = [
    for (final o in page.objects)
      o.copyWith(
        x: mapPt(Offset(o.x, o.y)).dx,
        y: mapPt(Offset(o.x, o.y)).dy,
        width: (o.width * scale).clamp(24.0, newW - margin * 2),
        height: (o.height * scale).clamp(20.0, newH - margin * 2),
      ),
  ];

  return page.copyWith(
    orientation: targetOrientation,
    strokes: nextStrokes,
    objects: nextObjects,
  );
}

Rect _pointsBounds(List<Offset> pts) {
  var minX = pts.first.dx;
  var maxX = pts.first.dx;
  var minY = pts.first.dy;
  var maxY = pts.first.dy;
  for (final p in pts) {
    if (p.dx < minX) minX = p.dx;
    if (p.dx > maxX) maxX = p.dx;
    if (p.dy < minY) minY = p.dy;
    if (p.dy > maxY) maxY = p.dy;
  }
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}

/// Applies translation, uniform scaling, and rotation around [pivot] to a list of strokes.
List<InkStroke> transformStrokes(
  List<InkStroke> strokes, {
  Offset delta = Offset.zero,
  double scale = 1.0,
  double rotationRadians = 0.0,
  Offset? pivot,
}) {
  if (strokes.isEmpty) return const [];
  final center = pivot ??
      strokes
          .map((s) => s.bounds)
          .reduce((a, b) => a.expandToInclude(b))
          .center;
  final cosR = math.cos(rotationRadians);
  final sinR = math.sin(rotationRadians);

  return strokes.map((s) {
    final newPts = s.points.map((p) {
      final vx = (p.x - center.dx) * scale;
      final vy = (p.y - center.dy) * scale;
      final rx = vx * cosR - vy * sinR + center.dx + delta.dx;
      final ry = vx * sinR + vy * cosR + center.dy + delta.dy;
      return p.copyWith(x: rx, y: ry);
    }).toList();
    return s.copyWith(
      baseWidth: (s.baseWidth * scale).clamp(0.8, 36.0),
      points: newPts,
    );
  }).toList();
}

/// Applies translation, uniform scaling, and rotation around [pivot] to selected canvas objects.
List<CanvasObject> transformCanvasObjects(
  List<CanvasObject> objects, {
  Offset delta = Offset.zero,
  double scale = 1.0,
  double rotationRadians = 0.0,
  Offset? pivot,
  double maxPageWidth = kLetterLandscapeWidth,
  double maxPageHeight = kLetterPortraitHeight,
}) {
  if (objects.isEmpty) return const [];
  final center = pivot ??
      objects.map((o) => o.rect).reduce((a, b) => a.expandToInclude(b)).center;
  final cosR = math.cos(rotationRadians);
  final sinR = math.sin(rotationRadians);

  return objects.map((o) {
    final c = o.rect.center;
    final vx = (c.dx - center.dx) * scale;
    final vy = (c.dy - center.dy) * scale;
    final rx = vx * cosR - vy * sinR + center.dx + delta.dx;
    final ry = vx * sinR + vy * cosR + center.dy + delta.dy;
    final newW = (o.width * scale)
        .clamp(48.0, math.max(48.0, maxPageWidth - 16.0))
        .toDouble();
    final newH = (o.height * scale)
        .clamp(32.0, math.max(32.0, maxPageHeight - 16.0))
        .toDouble();
    final maxX = math.max(0.0, maxPageWidth - newW);
    final maxY = math.max(0.0, maxPageHeight - newH);
    return o.copyWith(
      x: (rx - newW * 0.5).clamp(0.0, maxX).toDouble(),
      y: (ry - newH * 0.5).clamp(0.0, maxY).toDouble(),
      width: newW,
      height: newH,
      rotation: o.rotation + rotationRadians,
    );
  }).toList();
}

/// Auto-Shape recognition outcome for Hold-to-Snap (~450 ms stylus hold).
class AutoShapeMatch {
  const AutoShapeMatch({
    required this.kind,
    required this.strokes,
    required this.controlPoints,
    required this.label,
  });

  final AutoShapeKind kind;
  final List<InkStroke> strokes;
  final List<Offset> controlPoints;
  final String label;
}

List<Offset> _douglasPeucker(List<Offset> pts, double epsilon) {
  if (pts.length < 3) return pts;
  var maxDist = 0.0;
  var index = 0;
  final end = pts.length - 1;
  for (var i = 1; i < end; i++) {
    final d = distancePointToSegment(pts[i], pts.first, pts[end]);
    if (d > maxDist) {
      maxDist = d;
      index = i;
    }
  }
  if (maxDist > epsilon) {
    final left = _douglasPeucker(pts.sublist(0, index + 1), epsilon);
    final right = _douglasPeucker(pts.sublist(index), epsilon);
    return [...left.sublist(0, left.length - 1), ...right];
  }
  return [pts.first, pts.last];
}

List<InkPoint> _offsetsToInkPoints(List<Offset> pts, double pressure) {
  return [
    for (var i = 0; i < pts.length; i++)
      InkPoint(x: pts[i].dx, y: pts[i].dy, pressure: pressure, timestampMs: i),
  ];
}

/// Recognizes STEM Auto-Shapes (line, arrow, triangle, rectangle/theorem box, circle/ellipse, 2D/3D axes)
/// when the user deliberately holds the Apple Pencil still (~650 ms) at the end of a stroke.
AutoShapeMatch? recognizeHoldToSnapShape(
  InkStroke rawStroke, {
  required String Function() nextId,
}) {
  final pts = rawStroke.points;
  if (pts.length < 4) return null;

  final offsets = pts.map((p) => p.offset).toList();
  var pathLen = 0.0;
  for (var i = 0; i < offsets.length - 1; i++) {
    pathLen += (offsets[i + 1] - offsets[i]).distance;
  }
  if (pathLen < 42.0) return null;

  final start = offsets.first;
  final end = offsets.last;
  final chord = (end - start).distance;
  final bbox = _pointsBounds(offsets);
  final diag = math.sqrt(bbox.width * bbox.width + bbox.height * bbox.height);
  if (diag < 30.0) return null;

  // 1. Straight line (strict chord / pathLen ratio so handwritten letters never snap)
  if (chord / pathLen > 0.96 && chord >= 36.0) {
    final snapped = rawStroke.copyWith(
      id: rawStroke.id,
      tool: InkToolKind.autoShape,
      isStraightLine: true,
      points: _offsetsToInkPoints([start, end], 1.0),
    );
    return AutoShapeMatch(
      kind: AutoShapeKind.line,
      strokes: [snapped],
      controlPoints: [start, end],
      label: 'Línea recta',
    );
  }

  // 2. Closed shapes: circle, ellipse, triangle, rectangle/theorem box
  final isClosed = chord < math.max(28.0, diag * 0.22);
  if (isClosed) {
    final center = bbox.center;
    final rx = math.max(6.0, bbox.width * 0.5);
    final ry = math.max(6.0, bbox.height * 0.5);

    // Check ellipse/circle fit error
    var ellipseErrSum = 0.0;
    for (final p in offsets) {
      final nx = (p.dx - center.dx) / rx;
      final ny = (p.dy - center.dy) / ry;
      final rNorm = math.sqrt(nx * nx + ny * ny);
      ellipseErrSum += (rNorm - 1.0).abs();
    }
    final avgEllipseErr = ellipseErrSum / offsets.length;

    final simplified = _douglasPeucker(offsets, math.max(10.0, diag * 0.085));
    // Remove duplicate closing vertex
    final verts = simplified.length > 2 &&
            (simplified.first - simplified.last).distance < diag * 0.25
        ? simplified.sublist(0, simplified.length - 1)
        : simplified;

    if (avgEllipseErr < 0.11 && verts.length >= 5 && pts.length >= 16) {
      final aspect = rx / ry;
      final isCircle = aspect > 0.80 && aspect < 1.25;
      final finalRx = isCircle ? (rx + ry) * 0.5 : rx;
      final finalRy = isCircle ? finalRx : ry;
      const steps = 48;
      final ring = <Offset>[
        for (var i = 0; i <= steps; i++)
          Offset(
            center.dx + finalRx * math.cos(2 * math.pi * i / steps),
            center.dy + finalRy * math.sin(2 * math.pi * i / steps),
          ),
      ];
      return AutoShapeMatch(
        kind: isCircle ? AutoShapeKind.circle : AutoShapeKind.ellipse,
        strokes: [
          rawStroke.copyWith(
            tool: InkToolKind.autoShape,
            points: _offsetsToInkPoints(ring, 1.0),
          ),
        ],
        controlPoints: [
          center,
          Offset(center.dx + finalRx, center.dy),
          Offset(center.dx, center.dy + finalRy),
        ],
        label: isCircle ? 'Círculo' : 'Elipse',
      );
    }

    if (verts.length == 3 && diag >= 48.0) {
      final tri = [...verts, verts.first];
      return AutoShapeMatch(
        kind: AutoShapeKind.triangle,
        strokes: [
          rawStroke.copyWith(
            tool: InkToolKind.autoShape,
            points: _offsetsToInkPoints(tri, 1.0),
          ),
        ],
        controlPoints: verts,
        label: 'Triángulo',
      );
    }

    if (verts.length == 4 && bbox.width >= 36.0 && bbox.height >= 36.0) {
      // Require genuinely orthogonal corners so curved closed handwriting doesn't snap to a box
      var rightAngles = 0;
      for (var i = 0; i < 4; i++) {
        final prevV = verts[(i + 3) % 4] - verts[i];
        final nextV = verts[(i + 1) % 4] - verts[i];
        if (prevV.distance > 12.0 && nextV.distance > 12.0) {
          final cosA =
              (prevV.dx * nextV.dx + prevV.dy * nextV.dy) /
              (prevV.distance * nextV.distance);
          if (cosA.abs() < 0.30) rightAngles++;
        }
      }
      if (rightAngles >= 3) {
        final rectPts = [
          bbox.topLeft,
          bbox.topRight,
          bbox.bottomRight,
          bbox.bottomLeft,
          bbox.topLeft,
        ];
        return AutoShapeMatch(
          kind: AutoShapeKind.rectangle,
          strokes: [
            rawStroke.copyWith(
              tool: InkToolKind.autoShape,
              points: _offsetsToInkPoints(rectPts, 1.0),
            ),
          ],
          controlPoints: [
            bbox.topLeft,
            bbox.topRight,
            bbox.bottomRight,
            bbox.bottomLeft,
          ],
          label: 'Caja de teorema',
        );
      }
    }
  }

  // 3. Open L-shape (two orthogonal segments -> 2D Cartesian axes with arrowheads!)
  final openVerts = _douglasPeucker(offsets, math.max(12.0, diag * 0.09));
  if (openVerts.length == 3) {
    final v1 = openVerts[0] - openVerts[1];
    final v2 = openVerts[2] - openVerts[1];
    if (v1.distance > 35 && v2.distance > 35) {
      final dot = (v1.dx * v2.dx + v1.dy * v2.dy) / (v1.distance * v2.distance);
      if (dot.abs() < 0.25) {
        final origin = openVerts[1];
        final yEnd = v1.dy.abs() > v2.dy.abs() ? openVerts[0] : openVerts[2];
        final xEnd = v1.dy.abs() > v2.dy.abs() ? openVerts[2] : openVerts[0];
        final snappedOrigin = Offset(origin.dx, origin.dy);
        final yTip = Offset(snappedOrigin.dx, yEnd.dy);
        final xTip = Offset(xEnd.dx, snappedOrigin.dy);
        final axisStrokes = [
          rawStroke.copyWith(
            tool: InkToolKind.autoShape,
            points: _offsetsToInkPoints([snappedOrigin, yTip], 1.0),
          ),
          rawStroke.copyWith(
            id: nextId(),
            tool: InkToolKind.autoShape,
            points: _offsetsToInkPoints([snappedOrigin, xTip], 1.0),
          ),
          rawStroke.copyWith(
            id: nextId(),
            tool: InkToolKind.autoShape,
            points: _offsetsToInkPoints(_stealthArrowHead(snappedOrigin, yTip, 11.0), 1.0),
          ),
          rawStroke.copyWith(
            id: nextId(),
            tool: InkToolKind.autoShape,
            points: _offsetsToInkPoints(_stealthArrowHead(snappedOrigin, xTip, 11.0), 1.0),
          ),
        ];
        return AutoShapeMatch(
          kind: AutoShapeKind.axes2D,
          strokes: axisStrokes,
          controlPoints: [snappedOrigin, xTip, yTip],
          label: 'Ejes cartesianos 2D',
        );
      }
    }
  }

  // 3b. Open 4-vertex Z/Y-fork gesture -> 3D isometric Cartesian axes (x, y, z)
  if (!isClosed && openVerts.length == 4) {
    final leg1 = (openVerts[1] - openVerts[0]).distance;
    final leg2 = (openVerts[2] - openVerts[1]).distance;
    final leg3 = (openVerts[3] - openVerts[2]).distance;
    if (leg1 > 30 && leg2 > 30 && leg3 > 24) {
      final origin = openVerts[1];
      final axisLen = math.max(55.0, math.min(diag * 0.55, 160.0));
      final zTip = Offset(origin.dx, origin.dy - axisLen);
      final xTip = Offset(origin.dx + axisLen * 0.866, origin.dy + axisLen * 0.5);
      final yTip = Offset(origin.dx - axisLen * 0.866, origin.dy + axisLen * 0.5);
      final axes3dStrokes = [
        rawStroke.copyWith(
          tool: InkToolKind.autoShape,
          isStraightLine: true,
          points: _offsetsToInkPoints([origin, zTip], 1.0),
        ),
        rawStroke.copyWith(
          id: nextId(),
          tool: InkToolKind.autoShape,
          isStraightLine: true,
          points: _offsetsToInkPoints([origin, xTip], 1.0),
        ),
        rawStroke.copyWith(
          id: nextId(),
          tool: InkToolKind.autoShape,
          isStraightLine: true,
          points: _offsetsToInkPoints([origin, yTip], 1.0),
        ),
        rawStroke.copyWith(
          id: nextId(),
          tool: InkToolKind.autoShape,
          points: _offsetsToInkPoints(_stealthArrowHead(origin, zTip, 10.0), 1.0),
        ),
        rawStroke.copyWith(
          id: nextId(),
          tool: InkToolKind.autoShape,
          points: _offsetsToInkPoints(_stealthArrowHead(origin, xTip, 10.0), 1.0),
        ),
        rawStroke.copyWith(
          id: nextId(),
          tool: InkToolKind.autoShape,
          points: _offsetsToInkPoints(_stealthArrowHead(origin, yTip, 10.0), 1.0),
        ),
      ];
      return AutoShapeMatch(
        kind: AutoShapeKind.axes3D,
        strokes: axes3dStrokes,
        controlPoints: [origin, xTip, yTip, zTip],
        label: 'Ejes cartesianos 3D',
      );
    }
  }

  // 4. Arrow (straight shaft followed by sharp hook back near end)
  if (openVerts.length >= 3 && openVerts.length <= 5) {
    final shaftStart = openVerts.first;
    final tip = openVerts[1];
    final hookEnd = openVerts.last;
    if ((tip - shaftStart).distance > 40.0 &&
        (hookEnd - tip).distance < (tip - shaftStart).distance * 0.45) {
      final arrowStrokes = [
        rawStroke.copyWith(
          tool: InkToolKind.autoShape,
          isStraightLine: true,
          points: _offsetsToInkPoints([shaftStart, tip], 1.0),
        ),
        rawStroke.copyWith(
          id: nextId(),
          tool: InkToolKind.autoShape,
          points: _offsetsToInkPoints(_stealthArrowHead(shaftStart, tip, 13.0), 1.0),
        ),
      ];
      return AutoShapeMatch(
        kind: AutoShapeKind.arrow,
        strokes: arrowStrokes,
        controlPoints: [shaftStart, tip],
        label: 'Flecha vectorial',
      );
    }
  }

  // 5. Open smooth arc fallback (only for deliberate long single-sweep arcs, never ordinary handwriting)
  if (!isClosed &&
      pathLen >= 135.0 &&
      openVerts.length <= 4 &&
      chord / pathLen >= 0.58 &&
      chord / pathLen <= 0.88) {
    final mid = offsets[offsets.length ~/ 2];
    final arcPts = _buildQuadraticArc(start, mid, end, 28);
    return AutoShapeMatch(
      kind: AutoShapeKind.arc,
      strokes: [
        rawStroke.copyWith(
          tool: InkToolKind.autoShape,
          points: _offsetsToInkPoints(arcPts, 1.0),
        ),
      ],
      controlPoints: [start, mid, end],
      label: 'Arco',
    );
  }

  return null;
}

/// Rebuilds an [AutoShapeMatch] interactively when the user drags one of its control points.
AutoShapeMatch rebuildAutoShapeFromControlPoints(
  AutoShapeMatch match,
  int pointIndex,
  Offset newPos,
) {
  if (pointIndex < 0 || pointIndex >= match.controlPoints.length || match.strokes.isEmpty) {
    return match;
  }
  final pts = List<Offset>.from(match.controlPoints);
  final prevPos = pts[pointIndex];
  pts[pointIndex] = newPos;
  final template = match.strokes.first;

  switch (match.kind) {
    case AutoShapeKind.line:
      return AutoShapeMatch(
        kind: match.kind,
        strokes: [
          template.copyWith(
            isStraightLine: true,
            points: _offsetsToInkPoints([pts[0], pts[1]], 1.0),
          ),
        ],
        controlPoints: pts,
        label: match.label,
      );
    case AutoShapeKind.arrow:
      return AutoShapeMatch(
        kind: match.kind,
        strokes: [
          template.copyWith(
            isStraightLine: true,
            points: _offsetsToInkPoints([pts[0], pts[1]], 1.0),
          ),
          (match.strokes.length > 1 ? match.strokes[1] : template).copyWith(
            isStraightLine: false,
            points: _offsetsToInkPoints(_stealthArrowHead(pts[0], pts[1], 13.0), 1.0),
          ),
        ],
        controlPoints: pts,
        label: match.label,
      );
    case AutoShapeKind.triangle:
      final tri = [...pts, pts.first];
      return AutoShapeMatch(
        kind: match.kind,
        strokes: [template.copyWith(points: _offsetsToInkPoints(tri, 1.0))],
        controlPoints: pts,
        label: match.label,
      );
    case AutoShapeKind.rectangle:
      // Keep axis-aligned theorem box cleanly while dragging any corner
      final oppIdx = (pointIndex + 2) % 4;
      final r = Rect.fromPoints(newPos, pts[oppIdx]);
      final rectPts = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft, r.topLeft];
      return AutoShapeMatch(
        kind: match.kind,
        strokes: [template.copyWith(points: _offsetsToInkPoints(rectPts, 1.0))],
        controlPoints: [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft],
        label: match.label,
      );
    case AutoShapeKind.circle:
    case AutoShapeKind.ellipse:
      if (pointIndex == 0) {
        final delta = newPos - prevPos;
        for (var i = 1; i < pts.length; i++) {
          pts[i] = pts[i] + delta;
        }
      }
      final center = pts[0];
      var rx = math.max(8.0, (pts[1] - center).distance);
      var ry = pts.length > 2 ? math.max(8.0, (pts[2] - center).distance) : rx;
      if (match.kind == AutoShapeKind.circle) {
        final r = pointIndex == 2 ? ry : rx;
        rx = r;
        ry = r;
        pts[1] = Offset(center.dx + r, center.dy);
        if (pts.length > 2) pts[2] = Offset(center.dx, center.dy + r);
      }
      const steps = 48;
      final ring = [
        for (var i = 0; i <= steps; i++)
          Offset(
            center.dx + rx * math.cos(2 * math.pi * i / steps),
            center.dy + ry * math.sin(2 * math.pi * i / steps),
          ),
      ];
      return AutoShapeMatch(
        kind: match.kind,
        strokes: [template.copyWith(points: _offsetsToInkPoints(ring, 1.0))],
        controlPoints: pts,
        label: match.label,
      );
    case AutoShapeKind.arc:
      final arcPts = _buildQuadraticArc(pts[0], pts[1], pts[2], 28);
      return AutoShapeMatch(
        kind: match.kind,
        strokes: [template.copyWith(points: _offsetsToInkPoints(arcPts, 1.0))],
        controlPoints: pts,
        label: match.label,
      );
    case AutoShapeKind.axes2D:
      final origin = pts[0];
      final xTip = pts[1];
      final yTip = pts[2];
      return AutoShapeMatch(
        kind: match.kind,
        strokes: [
          match.strokes[0].copyWith(points: _offsetsToInkPoints([origin, yTip], 1.0)),
          match.strokes[1].copyWith(points: _offsetsToInkPoints([origin, xTip], 1.0)),
          match.strokes[2].copyWith(points: _offsetsToInkPoints(_stealthArrowHead(origin, yTip, 11.0), 1.0)),
          match.strokes[3].copyWith(points: _offsetsToInkPoints(_stealthArrowHead(origin, xTip, 11.0), 1.0)),
        ],
        controlPoints: pts,
        label: match.label,
      );
    case AutoShapeKind.axes3D:
      final origin = pts[0];
      final xTip = pts[1];
      final yTip = pts[2];
      final zTip = pts[3];
      return AutoShapeMatch(
        kind: match.kind,
        strokes: [
          match.strokes[0].copyWith(points: _offsetsToInkPoints([origin, zTip], 1.0)),
          match.strokes[1].copyWith(points: _offsetsToInkPoints([origin, xTip], 1.0)),
          match.strokes[2].copyWith(points: _offsetsToInkPoints([origin, yTip], 1.0)),
          match.strokes[3].copyWith(points: _offsetsToInkPoints(_stealthArrowHead(origin, zTip, 10.0), 1.0)),
          match.strokes[4].copyWith(points: _offsetsToInkPoints(_stealthArrowHead(origin, xTip, 10.0), 1.0)),
          match.strokes[5].copyWith(points: _offsetsToInkPoints(_stealthArrowHead(origin, yTip, 10.0), 1.0)),
        ],
        controlPoints: pts,
        label: match.label,
      );
  }
}

List<Offset> _stealthArrowHead(Offset from, Offset tip, double size) {
  final angle = math.atan2(tip.dy - from.dy, tip.dx - from.dx);
  const spread = 0.44;
  final left = Offset(
    tip.dx - size * math.cos(angle - spread),
    tip.dy - size * math.sin(angle - spread),
  );
  final right = Offset(
    tip.dx - size * math.cos(angle + spread),
    tip.dy - size * math.sin(angle + spread),
  );
  return [left, tip, right];
}

List<Offset> _buildQuadraticArc(Offset p0, Offset mid, Offset p2, int steps) {
  // Solve quadratic Bezier control point so curve passes through mid at t=0.5
  final ctrl = Offset(
    2.0 * mid.dx - 0.5 * (p0.dx + p2.dx),
    2.0 * mid.dy - 0.5 * (p0.dy + p2.dy),
  );
  final out = <Offset>[];
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final mt = 1.0 - t;
    out.add(
      Offset(
        mt * mt * p0.dx + 2 * mt * t * ctrl.dx + t * t * p2.dx,
        mt * mt * p0.dy + 2 * mt * t * ctrl.dy + t * t * p2.dy,
      ),
    );
  }
  return out;
}

/// Interactive Ruler / Protractor state that constrains strokes cleanly along its straight edge.
class RulerOverlayState {
  const RulerOverlayState({
    this.visible = false,
    this.center = const Offset(408, 420),
    this.angleRadians = 0.0,
    this.length = 460.0,
    this.thickness = 52.0,
  });

  final bool visible;
  final Offset center;
  final double angleRadians;
  final double length;
  final double thickness;

  double get angleDegrees => (angleRadians * 180.0 / math.pi) % 360.0;

  RulerOverlayState copyWith({
    bool? visible,
    Offset? center,
    double? angleRadians,
    double? length,
    double? thickness,
  }) => RulerOverlayState(
    visible: visible ?? this.visible,
    center: center ?? this.center,
    angleRadians: angleRadians ?? this.angleRadians,
    length: length ?? this.length,
    thickness: thickness ?? this.thickness,
  );

  /// If [point] is near the top or bottom edge of the ruler, snaps it cleanly onto the straight edge.
  Offset snapPointIfNearEdge(Offset point, {double snapTolerance = 22.0}) {
    if (!visible) return point;
    final cosA = math.cos(-angleRadians);
    final sinA = math.sin(-angleRadians);
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    final localX = dx * cosA - dy * sinA;
    final localY = dx * sinA + dy * cosA;

    final halfLen = length * 0.5;
    final halfThick = thickness * 0.5;
    if (localX.abs() > halfLen + snapTolerance) return point;

    double? targetLocalY;
    if ((localY + halfThick).abs() <= snapTolerance) {
      targetLocalY = -halfThick;
    } else if ((localY - halfThick).abs() <= snapTolerance) {
      targetLocalY = halfThick;
    }
    if (targetLocalY == null) return point;

    final clampedX = localX.clamp(-halfLen, halfLen);
    final cosF = math.cos(angleRadians);
    final sinF = math.sin(angleRadians);
    return Offset(
      center.dx + clampedX * cosF - targetLocalY * sinF,
      center.dy + clampedX * sinF + targetLocalY * cosF,
    );
  }
}

/// Finds the audio millisecond timestamp of the handwritten stroke closest to [tapPoint].
int? findStrokeAudioTimestampAt({
  required SpatialStrokeIndex index,
  required Offset tapPoint,
  double tolerance = 26.0,
}) {
  final candidates = index.queryPoint(tapPoint, tolerance);
  var bestDist = double.infinity;
  int? bestMs;
  for (final s in candidates) {
    for (final pt in s.points) {
      final ms = pt.audioOffsetMs ?? s.audioStartMs;
      if (ms == null) continue;
      final d = (pt.offset - tapPoint).distance;
      if (d < bestDist && d <= tolerance) {
        bestDist = d;
        bestMs = ms;
      }
    }
  }
  return bestMs;
}
