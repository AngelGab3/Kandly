import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../../../core/platform/apple_vision_ocr.dart';
import 'geometry_engine.dart';
import 'notebook_models.dart';

enum StrokeClusterKind { diagram, handwriting, decoration }

class StrokeCluster {
  const StrokeCluster({
    required this.bounds,
    required this.strokes,
    required this.kind,
  });

  final Rect bounds;
  final List<InkStroke> strokes;
  final StrokeClusterKind kind;
}

class LocalPageAnalysis {
  const LocalPageAnalysis({
    required this.markdown,
    required this.structuralHints,
    required this.diagramClusters,
  });

  final String markdown;
  final String structuralHints;
  final List<StrokeCluster> diagramClusters;
}

class _PlacedLabel {
  _PlacedLabel({
    required this.text,
    required this.x,
    required this.y,
    required this.rect,
  });

  final String text;
  double x;
  double y;
  Rect rect;
}

class _SvgSeg {
  const _SvgSeg(this.a, this.b);
  final Offset a;
  final Offset b;
}

class LocalManuscriptEngine {
  const LocalManuscriptEngine._();

  /// Clusters strokes spatially by proximity and classifies each cluster as
  /// `diagram`, `decoration` (underlines/callouts), or `handwriting`.
  static List<StrokeCluster> clusterStrokesSpatially(List<InkStroke> strokes) {
    final active = strokes
        .where((s) => s.points.isNotEmpty && !s.isHighlighter)
        .toList();
    if (active.isEmpty) return const [];

    final n = active.length;
    final parent = List<int>.generate(n, (i) => i);
    int find(int x) {
      while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
      }
      return x;
    }

    void union(int a, int b) {
      final ra = find(a);
      final rb = find(b);
      if (ra != rb) parent[rb] = ra;
    }

    final inflated = [
      for (final s in active)
        Rect.fromLTRB(
          s.bounds.left - 16.0,
          s.bounds.top - 10.0,
          s.bounds.right + 16.0,
          s.bounds.bottom + 10.0,
        ),
    ];

    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        if (inflated[i].overlaps(inflated[j])) {
          union(i, j);
        }
      }
    }

    final groups = <int, List<InkStroke>>{};
    for (var i = 0; i < n; i++) {
      groups.putIfAbsent(find(i), () => []).add(active[i]);
    }

    final clusters = <StrokeCluster>[];
    for (final group in groups.values) {
      var box = group.first.bounds;
      for (var i = 1; i < group.length; i++) {
        box = box.expandToInclude(group[i].bounds);
      }
      clusters.add(
        StrokeCluster(
          bounds: box,
          strokes: group,
          kind: _classifyCluster(group, box),
        ),
      );
    }

    clusters.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
    return clusters;
  }

  static StrokeClusterKind _classifyCluster(
    List<InkStroke> strokes,
    Rect box,
  ) {
    // Single wide thin horizontal stroke is likely an underline
    if (strokes.length == 1 && box.width >= 70.0 && box.height <= 16.0) {
      final s = strokes.first;
      if (_arcLength(s.points) > 0 &&
          (s.points.last.offset - s.points.first.offset).distance /
                  _arcLength(s.points) >=
              0.85) {
        return StrokeClusterKind.decoration;
      }
    }

    if (strokes.length == 1 &&
        _isLargeGeometricLoop(strokes.first) &&
        box.width >= 90 &&
        box.height >= 45) {
      // Single large closed frame around area is a geometric box/diagram.
      return StrokeClusterKind.diagram;
    }

    var hasHorizontalAxis = false;
    var hasVerticalAxis = false;
    var longStraightCount = 0;
    var largeLoopCount = 0;
    var polyCornerCount = 0;
    var totalArc = 0.0;
    var geoArc = 0.0;

    for (final s in strokes) {
      final chord = s.points.length >= 2
          ? (s.points.last.offset - s.points.first.offset).distance
          : 0.0;
      final arc = _arcLength(s.points);
      final linearity = arc > 1e-3 ? chord / arc : 0.0;
      totalArc += arc;

      final isLongLine = _isGeometricLineStroke(s);
      final isLargeLoop = _isLargeGeometricLoop(s);
      final isPoly = _isGeometricPolyline(s);

      if (s.bounds.width >= 70.0 && s.bounds.height <= 28.0 && linearity >= 0.85) {
        hasHorizontalAxis = true;
      }
      if (s.bounds.height >= 70.0 && s.bounds.width <= 28.0 && linearity >= 0.85) {
        hasVerticalAxis = true;
      }
      if (isLongLine) longStraightCount++;
      if (isLargeLoop) largeLoopCount++;
      if (isPoly) polyCornerCount++;
      if (isLongLine || isLargeLoop || isPoly) {
        geoArc += arc;
      }
    }

    if ((hasHorizontalAxis && hasVerticalAxis) ||
        (longStraightCount >= 2 && totalArc > 0 && geoArc / totalArc >= 0.32) ||
        (largeLoopCount >= 1 &&
            (longStraightCount >= 1 ||
                polyCornerCount >= 1 ||
                strokes.length <= 6)) ||
        (polyCornerCount >= 1 && longStraightCount >= 1)) {
      return StrokeClusterKind.diagram;
    }

    return StrokeClusterKind.handwriting;
  }

  static bool _isGeometricLineStroke(InkStroke s) {
    if (s.points.length < 2) return false;
    final chord = (s.points.last.offset - s.points.first.offset).distance;
    final arc = _arcLength(s.points);
    final linearity = arc > 1e-3 ? chord / arc : 0.0;
    return chord >= 65.0 && linearity >= 0.85;
  }

  static bool _isLargeGeometricLoop(InkStroke s) =>
      _isClosedLoop(s) &&
      s.bounds.longestSide >= 46.0 &&
      s.bounds.shortestSide >= 30.0;

  static bool _isGeometricPolyline(InkStroke s) {
    if (s.points.length < 3 ||
        s.bounds.longestSide < 42.0 ||
        _looksLikeCursive(s)) {
      return false;
    }
    final pts = [for (final p in s.points) p.offset];
    final simplified = _rdpSimplify(pts, 4.0);
    if (simplified.length < 3 || simplified.length > 6) return false;
    var totalLen = 0.0;
    for (var i = 1; i < simplified.length; i++) {
      final segLen = (simplified[i] - simplified[i - 1]).distance;
      if (segLen < 18.0) return false;
      totalLen += segLen;
    }
    return totalLen >= 55.0;
  }

  static bool _looksLikeCursive(InkStroke s) {
    if (s.points.length < 10) return false;
    var reversals = 0;
    var prevDx = 0.0;
    for (var i = 1; i < s.points.length; i++) {
      final dx = s.points[i].x - s.points[i - 1].x;
      if (dx.abs() > 1.2) {
        if (prevDx != 0 && (dx > 0) != (prevDx > 0)) {
          reversals++;
        }
        prevDx = dx;
      }
    }
    return reversals >= 4;
  }

  static bool _isClosedLoop(InkStroke s) {
    if (s.points.length < 6) return false;
    final arc = _arcLength(s.points);
    if (arc < 40.0) return false;
    final gap = (s.points.last.offset - s.points.first.offset).distance;
    return gap <= math.max(18.0, arc * 0.22);
  }

  static double _arcLength(List<InkPoint> pts) {
    var total = 0.0;
    for (var i = 1; i < pts.length; i++) {
      total += (pts[i].offset - pts[i - 1].offset).distance;
    }
    return total;
  }

  static bool _mostlyInsideAnyRect(Rect strokeRect, List<Rect> rects) {
    if (rects.isEmpty) return false;
    final area = math.max(1.0, strokeRect.width * strokeRect.height);
    for (final r in rects) {
      if (!r.overlaps(strokeRect)) continue;
      final inter = strokeRect.intersect(r);
      final interArea = math.max(0.0, inter.width) * math.max(0.0, inter.height);
      if (interArea / area >= 0.45 || r.contains(strokeRect.center)) {
        return true;
      }
    }
    return false;
  }

  static List<InkStroke> _extractDiagramGeometricStrokes(
    List<InkStroke> strokes, {
    Set<InkStroke> smallArrowParts = const {},
    List<Rect> labelExclusionRects = const [],
  }) {
    final out = <InkStroke>[];
    for (final s in strokes) {
      if (smallArrowParts.contains(s) || s.points.isEmpty) continue;
      final chord = s.points.length >= 2
          ? (s.points.last.offset - s.points.first.offset).distance
          : 0.0;
      final arc = _arcLength(s.points);
      final linearity = arc > 1e-3 ? chord / arc : 0.0;

      if (_isLargeGeometricLoop(s) ||
          _isGeometricLineStroke(s) ||
          _isGeometricPolyline(s)) {
        out.add(s);
        continue;
      }
      if (_mostlyInsideAnyRect(s.bounds, labelExclusionRects)) {
        continue;
      }
      if (chord >= 26.0 && linearity >= 0.84) {
        out.add(s);
        continue;
      }
      if (arc >= 75.0 &&
          !_looksLikeCursive(s) &&
          s.bounds.longestSide >= 48.0) {
        out.add(s);
      }
    }
    if (out.isNotEmpty) return out;
    final nonArrow = [
      for (final s in strokes)
        if (!smallArrowParts.contains(s) && s.points.isNotEmpty) s,
    ];
    return nonArrow.isNotEmpty ? nonArrow : strokes;
  }

  /// Vectorizes a detected geometric [diagram] cluster + nearby OCR text blocks
  /// into a crisp SVG with collision-free labels.
  static String vectorizeDiagramClusterToSvg({
    required StrokeCluster diagram,
    List<VisionOcrBlock> nearbyLabels = const [],
    Size pageSize = const Size(kLetterPortraitWidth, kLetterPortraitHeight),
    String strokeHex = '#1E1B18',
    String accentHex = '#C86D3B',
  }) {
    const svgW = 420.0;
    const svgH = 260.0;
    const pad = 26.0;

    final smallArrowParts = <InkStroke>{};

    // Identify small V-shaped ticks near endpoints of long strokes as arrowheads.
    final longStrokes = <InkStroke>[];
    final shortStrokes = <InkStroke>[];
    for (final s in diagram.strokes) {
      final chord = s.points.length >= 2
          ? (s.points.last.offset - s.points.first.offset).distance
          : 0.0;
      if (chord >= 55.0) {
        longStrokes.add(s);
      } else {
        shortStrokes.add(s);
      }
    }

    final arrowAtStart = <String>{};
    final arrowAtEnd = <String>{};
    for (final ls in longStrokes) {
      final startPt = ls.points.first.offset;
      final endPt = ls.points.last.offset;
      for (final ss in shortStrokes) {
        if (ss.bounds.longestSide <= 28.0) {
          final mid = ss.bounds.center;
          final nearStart = (mid - startPt).distance <= 22.0;
          final nearEnd = (mid - endPt).distance <= 22.0;
          if (nearStart) {
            arrowAtStart.add(ls.id);
            smallArrowParts.add(ss);
          }
          if (nearEnd) {
            arrowAtEnd.add(ls.id);
            smallArrowParts.add(ss);
          }
        }
      }
    }

    final labelExclusionRects = [
      for (final b in nearbyLabels)
        Rect.fromLTWH(
          b.x * pageSize.width,
          b.y * pageSize.height,
          b.width * pageSize.width,
          b.height * pageSize.height,
        ).inflate(6.0),
    ];

    final geoStrokes = _extractDiagramGeometricStrokes(
      diagram.strokes,
      smallArrowParts: smallArrowParts,
      labelExclusionRects: labelExclusionRects,
    );

    var box = geoStrokes.isNotEmpty ? geoStrokes.first.bounds : diagram.bounds;
    for (var i = 1; i < geoStrokes.length; i++) {
      box = box.expandToInclude(geoStrokes[i].bounds);
    }

    final safeW = math.max(1.0, box.width);
    final safeH = math.max(1.0, box.height);
    final scale = math.min(
      (svgW - pad * 2) / safeW,
      (svgH - pad * 2) / safeH,
    );
    final offsetX = (svgW - safeW * scale) * 0.5;
    final offsetY = (svgH - safeH * scale) * 0.5;

    Offset toSvg(Offset pagePt) => Offset(
      offsetX + (pagePt.dx - box.left) * scale,
      offsetY + (pagePt.dy - box.top) * scale,
    );

    final primitiveSvg = StringBuffer();
    final collisionSegs = <_SvgSeg>[];

    for (final s in geoStrokes) {
      if (s.points.isEmpty) continue;
      final svgPts = [for (final p in s.points) toSvg(p.offset)];
      final closed = _isClosedLoop(s);

      // Fit circle / rect for closed loops
      if (closed && svgPts.length >= 8) {
        final b = _rectOf(svgPts);
        final cx = b.center.dx;
        final cy = b.center.dy;
        final rx = b.width * 0.5;
        final ry = b.height * 0.5;
        if (rx >= 6 && ry >= 6) {
          var radialErr = 0.0;
          for (final pt in svgPts) {
            final nx = (pt.dx - cx) / rx;
            final ny = (pt.dy - cy) / ry;
            radialErr += ((nx * nx + ny * ny) - 1.0).abs();
          }
          if (radialErr / svgPts.length < 0.24) {
            primitiveSvg.writeln(
              '  <ellipse cx="${cx.toStringAsFixed(1)}" cy="${cy.toStringAsFixed(1)}" '
              'rx="${rx.toStringAsFixed(1)}" ry="${ry.toStringAsFixed(1)}" '
              'fill="none" stroke="$strokeHex" stroke-width="2" />',
            );
            _addRectSegs(collisionSegs, b);
            continue;
          }
          final simplifiedLoop = _rdpSimplify(svgPts, 5.0);
          if (simplifiedLoop.length <= 6) {
            primitiveSvg.writeln(
              '  <rect x="${b.left.toStringAsFixed(1)}" y="${b.top.toStringAsFixed(1)}" '
              'width="${b.width.toStringAsFixed(1)}" height="${b.height.toStringAsFixed(1)}" '
              'rx="4" fill="none" stroke="$strokeHex" stroke-width="2" />',
            );
            _addRectSegs(collisionSegs, b);
            continue;
          }
        }
      }

      final simplified = _rdpSimplify(svgPts, 3.2);
      if (simplified.length <= 2 || _maxDeviationFromChord(svgPts) <= 7.5) {
        final p1 = svgPts.first;
        final p2 = svgPts.last;
        if ((p2 - p1).distance < 6.0) continue;
        // Snap near-horizontal or near-vertical axes cleanly
        var sx1 = p1.dx, sy1 = p1.dy, sx2 = p2.dx, sy2 = p2.dy;
        final angleDeg =
            (math.atan2(sy2 - sy1, sx2 - sx1) * 180.0 / math.pi).abs();
        if (angleDeg < 7.0 || (180.0 - angleDeg).abs() < 7.0) {
          final midY = (sy1 + sy2) * 0.5;
          sy1 = midY;
          sy2 = midY;
        } else if ((angleDeg - 90.0).abs() < 7.0) {
          final midX = (sx1 + sx2) * 0.5;
          sx1 = midX;
          sx2 = midX;
        }
        final isAxis = (sy1 == sy2 || sx1 == sx2) && (p2 - p1).distance >= 60.0;
        final color = isAxis ? strokeHex : accentHex;
        final markerStart = arrowAtStart.contains(s.id)
            ? ' marker-start="url(#kandly-arrow)"'
            : '';
        final markerEnd = arrowAtEnd.contains(s.id)
            ? ' marker-end="url(#kandly-arrow)"'
            : '';
        primitiveSvg.writeln(
          '  <line x1="${sx1.toStringAsFixed(1)}" y1="${sy1.toStringAsFixed(1)}" '
          'x2="${sx2.toStringAsFixed(1)}" y2="${sy2.toStringAsFixed(1)}" '
          'stroke="$color" stroke-width="${isAxis ? 2.2 : 2.0}" stroke-linecap="round"$markerStart$markerEnd />',
        );
        collisionSegs.add(_SvgSeg(Offset(sx1, sy1), Offset(sx2, sy2)));
      } else if (_isGeometricPolyline(s) &&
          simplified.length >= 3 &&
          simplified.length <= 6) {
        // Snap near-horizontal/vertical polyline edges cleanly while keeping sharp corners
        final snapped = List<Offset>.from(simplified);
        for (var i = 0; i < snapped.length - 1; i++) {
          final a = snapped[i];
          final b = snapped[i + 1];
          final angleDeg =
              (math.atan2(b.dy - a.dy, b.dx - a.dx) * 180.0 / math.pi).abs();
          if (angleDeg < 9.0 || (180.0 - angleDeg).abs() < 9.0) {
            snapped[i + 1] = Offset(b.dx, a.dy);
          } else if ((angleDeg - 90.0).abs() < 9.0) {
            snapped[i + 1] = Offset(a.dx, b.dy);
          }
        }
        final pointsAttr = snapped
            .map((p) => '${p.dx.toStringAsFixed(1)},${p.dy.toStringAsFixed(1)}')
            .join(' ');
        primitiveSvg.writeln(
          '  <polyline points="$pointsAttr" fill="none" stroke="$accentHex" '
          'stroke-width="1.9" stroke-linejoin="round" stroke-linecap="round" />',
        );
        for (var i = 0; i < snapped.length - 1; i++) {
          collisionSegs.add(_SvgSeg(snapped[i], snapped[i + 1]));
        }
      } else {
        // Smooth quadratic spline path
        final pathBuf = StringBuffer(
          'M ${simplified.first.dx.toStringAsFixed(1)} ${simplified.first.dy.toStringAsFixed(1)}',
        );
        for (var i = 1; i < simplified.length - 1; i++) {
          final curr = simplified[i];
          final next = simplified[i + 1];
          final mid = Offset((curr.dx + next.dx) * 0.5, (curr.dy + next.dy) * 0.5);
          pathBuf.write(
            ' Q ${curr.dx.toStringAsFixed(1)} ${curr.dy.toStringAsFixed(1)} '
            '${mid.dx.toStringAsFixed(1)} ${mid.dy.toStringAsFixed(1)}',
          );
          collisionSegs.add(_SvgSeg(simplified[i - 1], curr));
        }
        pathBuf.write(
          ' L ${simplified.last.dx.toStringAsFixed(1)} ${simplified.last.dy.toStringAsFixed(1)}',
        );
        if (simplified.length >= 2) {
          collisionSegs.add(
            _SvgSeg(simplified[simplified.length - 2], simplified.last),
          );
        }
        primitiveSvg.writeln(
          '  <path d="$pathBuf" fill="none" stroke="$accentHex" stroke-width="2" stroke-linecap="round" />',
        );
      }
    }

    // Place OCR labels inside viewBox with collision avoidance against primitives
    final placed = <_PlacedLabel>[];
    final labelsSvg = StringBuffer();
    for (final blk in nearbyLabels) {
      final normalizedLabel = normalizeOcrText(blk.text, forLatexBlock: false);
      if (normalizedLabel.isEmpty) continue;
      final pageCenter = Offset(
        blk.centerX * pageSize.width,
        blk.centerY * pageSize.height,
      );
      final svgAnchor = toSvg(pageCenter);
      final cleanText = _escapeXml(normalizedLabel);
      final placedLabel = _placeLabelWithoutCollision(
        text: normalizedLabel,
        desired: svgAnchor,
        segs: collisionSegs,
        existingLabels: placed,
        viewW: svgW,
        viewH: svgH,
      );
      placed.add(placedLabel);
      labelsSvg.writeln(
        '  <text x="${placedLabel.x.toStringAsFixed(1)}" y="${placedLabel.y.toStringAsFixed(1)}" '
        'fill="$strokeHex" font-size="13" font-family="Inter, sans-serif" font-weight="600">$cleanText</text>',
      );
    }

    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 420 260">\n'
        '  <defs>\n'
        '    <marker id="kandly-arrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">\n'
        '      <path d="M 0 1.5 L 9 5 L 0 8.5 z" fill="$strokeHex" />\n'
        '    </marker>\n'
        '  </defs>\n'
        '$primitiveSvg$labelsSvg</svg>';
  }

  /// Resolves `<text>` overlaps against `<line>`, `<polyline>`, and `<path>` elements in ANY SVG
  /// (including LLM-generated SVGs where labels like "y = mx + b" cross plotted segments).
  static String fixSvgLabelCollisions(String svg) {
    if (!svg.contains('<text') || !svg.contains('<svg')) return svg;

    // Parse viewBox bounds
    var vbW = 420.0;
    var vbH = 260.0;
    final vbMatch = RegExp(
      r'viewBox="([^"]+)"',
      caseSensitive: false,
    ).firstMatch(svg);
    if (vbMatch != null) {
      final nums = vbMatch
          .group(1)!
          .trim()
          .split(RegExp(r'[\s,]+'))
          .map(double.tryParse)
          .whereType<double>()
          .toList();
      if (nums.length == 4 && nums[2] > 0 && nums[3] > 0) {
        vbW = nums[2];
        vbH = nums[3];
      }
    }

    final segs = _extractSvgSegments(svg);
    if (segs.isEmpty) return svg;

    final placed = <_PlacedLabel>[];
    final textTagRe = RegExp(
      r'<text\b([^>]*)>([\s\S]*?)</text>',
      caseSensitive: false,
    );

    return svg.replaceAllMapped(textTagRe, (m) {
      final attrs = m.group(1) ?? '';
      final rawInner = m.group(2) ?? '';
      final plainText = rawInner.replaceAll(RegExp(r'<[^>]+>'), '').trim();
      final xMatch = RegExp(r'\bx="(-?\d+(?:\.\d+)?)"').firstMatch(attrs);
      final yMatch = RegExp(r'\by="(-?\d+(?:\.\d+)?)"').firstMatch(attrs);
      if (xMatch == null || yMatch == null || plainText.isEmpty) {
        return m.group(0)!;
      }
      final origX = double.parse(xMatch.group(1)!);
      final origY = double.parse(yMatch.group(1)!);
      final estRect = _estimateSvgLabelRect(plainText, origX, origY);

      if (!_hasSegmentCollision(estRect, segs, minGap: 6.0) &&
          !_overlapsAnyLabel(estRect, placed)) {
        placed.add(
          _PlacedLabel(text: plainText, x: origX, y: origY, rect: estRect),
        );
        return m.group(0)!;
      }

      final resolved = _placeLabelWithoutCollision(
        text: plainText,
        desired: Offset(origX, origY),
        segs: segs,
        existingLabels: placed,
        viewW: vbW,
        viewH: vbH,
      );
      placed.add(resolved);

      var nextAttrs = attrs.replaceFirst(
        RegExp(r'\bx="-?\d+(?:\.\d+)?"'),
        'x="${resolved.x.toStringAsFixed(1)}"',
      );
      nextAttrs = nextAttrs.replaceFirst(
        RegExp(r'\by="-?\d+(?:\.\d+)?"'),
        'y="${resolved.y.toStringAsFixed(1)}"',
      );
      return '<text$nextAttrs>$rawInner</text>';
    });
  }

  /// Post-processes all inline `<svg>...</svg>` diagrams inside Markdown text.
  static String fixSvgCollisionsInMarkdown(String markdown) {
    if (!markdown.contains('<svg')) return markdown;
    return markdown.replaceAllMapped(
      RegExp(r'<svg[\s\S]*?</svg>', caseSensitive: false),
      (m) => fixSvgLabelCollisions(m.group(0)!),
    );
  }

  /// Combines spatial stroke clustering, local diagram vectorization, CanvasObjects,
  /// and Apple Vision spatial blocks into structured Markdown + AI hints.
  static LocalPageAnalysis analyzePageLocally({
    required StudioNotebook notebook,
    required NotebookPage page,
    VisionOcrResult? ocrResult,
    String strokeHex = '#1E1B18',
    String accentHex = '#C86D3B',
  }) {
    final clusters = clusterStrokesSpatially(page.strokes);
    final diagrams = clusters
        .where((c) => c.kind == StrokeClusterKind.diagram)
        .toList();
    final underlines = clusters
        .where((c) => c.kind == StrokeClusterKind.decoration)
        .toList();

    final blocks = ocrResult?.blocks ?? const <VisionOcrBlock>[];
    final pageSize = Size(page.width, page.height);

    // Match OCR blocks belonging to geometric diagram bounding boxes
    final diagramBlockSet = <VisionOcrBlock>{};
    final diagramSvgs = <Rect, String>{};

    for (final diag in diagrams) {
      final geoStrokes = _extractDiagramGeometricStrokes(diag.strokes);
      var geoBox = geoStrokes.isNotEmpty
          ? geoStrokes.first.bounds
          : diag.bounds;
      for (var i = 1; i < geoStrokes.length; i++) {
        geoBox = geoBox.expandToInclude(geoStrokes[i].bounds);
      }

      final padded = geoBox.inflate(32.0);
      final matched = <VisionOcrBlock>[];
      for (final b in blocks) {
        final blkRect = Rect.fromLTWH(
          b.x * page.width,
          b.y * page.height,
          b.width * page.width,
          b.height * page.height,
        );
        if (!blkRect.overlaps(padded)) continue;
        final inter = blkRect.intersect(padded);
        final blkArea = math.max(1.0, blkRect.width * blkRect.height);
        final overlapRatio =
            (math.max(0.0, inter.width) * math.max(0.0, inter.height)) /
                blkArea;
        if (b.text.length <= 26 || overlapRatio >= 0.45) {
          matched.add(b);
          diagramBlockSet.add(b);
        }
      }
      final svg = vectorizeDiagramClusterToSvg(
        diagram: diag,
        nearbyLabels: matched,
        pageSize: pageSize,
        strokeHex: strokeHex,
        accentHex: accentHex,
      );
      diagramSvgs[geoBox] = svg;
    }

    // Build sorted page elements in top-to-bottom reading order
    final items = <({double y, String md, String hint})>[];

    // 1. Typed & LaTeX CanvasObjects
    for (final ob in page.objects) {
      if (ob.objectType == CanvasObjectType.latex) {
        final eq = ob.data['latex']?.toString().trim() ?? '';
        if (eq.isNotEmpty) {
          items.add((
            y: ob.y,
            md: '\$\$\n$eq\n\$\$',
            hint: 'Ecuación LaTeX exacta en y=${ob.y.round()}: $eq',
          ));
        }
      } else if (ob.objectType == CanvasObjectType.text) {
        final txt = ob.data['text']?.toString().trim() ?? '';
        if (txt.isNotEmpty) {
          items.add((
            y: ob.y,
            md: txt,
            hint: 'Texto escrito en y=${ob.y.round()}: $txt',
          ));
        }
      } else if (ob.objectType == CanvasObjectType.svgGraphic) {
        final svg = ob.data['svg_content']?.toString().trim() ?? '';
        if (svg.contains('<svg')) {
          final cleaned = fixSvgLabelCollisions(svg);
          items.add((
            y: ob.y,
            md: cleaned,
            hint: 'Gráfico SVG ya incrustado en y=${ob.y.round()}',
          ));
        }
      }
    }

    // 2. Non-diagram OCR blocks with XY-Cut reading order, arrow hierarchy, callouts & paragraph merging
    final rawRemaining = blocks
        .where((b) => !diagramBlockSet.contains(b))
        .toList();
    final remainingBlocks = orderBlocksByXYCut(rawRemaining);

    final sortedHeights = [for (final b in remainingBlocks) b.height]..sort();
    final medianHeight = sortedHeights.isEmpty
        ? 0.03
        : sortedHeights[sortedHeights.length ~/ 2];

    final arrowHierarchy = extractArrowHierarchy(
      strokes: page.strokes,
      blocks: remainingBlocks,
      pageSize: pageSize,
      diagramBlockSet: diagramBlockSet,
    );
    final consumedByArrowTree = arrowHierarchy.consumedBlocks;
    for (final tree in arrowHierarchy.trees) {
      items.add((
        y: tree.topY,
        md: tree.markdown,
        hint: 'Jerarquía de flechas (y=${tree.topY.round()}):\n${tree.markdown}',
      ));
    }

    double? baseBulletX;
    for (final b in remainingBlocks) {
      if (consumedByArrowTree.contains(b)) continue;
      final t = normalizeOcrText(b.text, forLatexBlock: false);
      if (RegExp(r'^[-•*]\s+').hasMatch(t)) {
        baseBulletX = baseBulletX == null ? b.x : math.min(baseBulletX, b.x);
      }
    }

    VisionOcrBlock? activeParaPrev;
    double? activeParaStartY;
    final activeParaParts = <String>[];

    void flushParagraph() {
      final startY = activeParaStartY;
      if (activeParaParts.isEmpty || startY == null) return;
      final joined = activeParaParts.join(' ');
      final formatted = formatAcademicCallout(joined) ?? joined;
      items.add((
        y: startY,
        md: formatted,
        hint: 'Párrafo OCR (y=${startY.round()}): $joined',
      ));
      activeParaPrev = null;
      activeParaStartY = null;
      activeParaParts.clear();
    }

    for (var i = 0; i < remainingBlocks.length; i++) {
      final blk = remainingBlocks[i];
      if (consumedByArrowTree.contains(blk)) {
        flushParagraph();
        continue;
      }
      final norm = normalizeOcrText(blk.text, forLatexBlock: false);
      if (norm.isEmpty) continue;

      final blkRect = Rect.fromLTWH(
        blk.x * page.width,
        blk.y * page.height,
        blk.width * page.width,
        blk.height * page.height,
      );
      final isUnderlined = underlines.any(
        (u) =>
            u.bounds.top >= blkRect.bottom - 10 &&
            u.bounds.top <= blkRect.bottom + 24 &&
            u.bounds.left <= blkRect.right &&
            u.bounds.right >= blkRect.left,
      );
      final isEq = _looksLikeStandaloneEquation(norm);
      final isBullet = RegExp(r'^[-•*]\s+').hasMatch(norm);
      final wordCount = norm
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .length;
      final endsSentence = RegExp(r'[.:;?!]$').hasMatch(norm);
      final gapBelow = i + 1 < remainingBlocks.length
          ? remainingBlocks[i + 1].y - (blk.y + blk.height)
          : 0.0;
      final isFirstShortTitle =
          i == 0 &&
          norm.length <= 52 &&
          wordCount >= 2 &&
          wordCount <= 7 &&
          !endsSentence &&
          !isEq &&
          !isBullet &&
          (gapBelow >= blk.height * 0.55 ||
              blk.height >= medianHeight * 1.08);
      final isHeading =
          isUnderlined ||
          (blk.height >= math.max(0.036, medianHeight * 1.32) &&
              norm.length <= 64 &&
              !isEq) ||
          isFirstShortTitle;

      if (isHeading || isBullet || isEq) {
        flushParagraph();
        final String mdLine;
        if (isHeading) {
          mdLine = '## $norm';
        } else if (isBullet) {
          final indentLevel = baseBulletX == null
              ? 0
              : ((blk.x - baseBulletX) / 0.045).floor().clamp(0, 4);
          final pad = '  ' * indentLevel;
          mdLine = '$pad- ${norm.replaceFirst(RegExp(r"^[-•*]\s+"), "")}';
        } else {
          final latexEq = normalizeOcrText(norm, forLatexBlock: true);
          mdLine = '\$\$\n$latexEq\n\$\$';
        }
        items.add((
          y: blkRect.top,
          md: mdLine,
          hint:
              'Bloque OCR (y=${blkRect.top.round()}${isHeading ? ", título" : ""}): $norm',
        ));
      } else {
        final canMergeWithPrev =
            activeParaPrev != null &&
            (blk.x - activeParaPrev!.x).abs() <= 0.12 &&
            (blk.y - (activeParaPrev!.y + activeParaPrev!.height)) <=
                math.max(medianHeight * 1.65, 0.055);
        if (!canMergeWithPrev) {
          flushParagraph();
          activeParaStartY = blkRect.top;
        }
        activeParaParts.add(norm);
        activeParaPrev = blk;
      }
    }
    flushParagraph();

    // Fallback ONLY when Vision returned no spatial blocks at all (e.g. plain lines only)
    if (blocks.isEmpty && (ocrResult?.lines.isNotEmpty ?? false)) {
      var cursorY = 40.0;
      for (final rawLine in ocrResult!.lines) {
        final line = normalizeOcrText(rawLine, forLatexBlock: false);
        if (line.isEmpty) continue;
        final isEq = _looksLikeStandaloneEquation(line);
        items.add((
          y: cursorY,
          md: isEq
              ? '\$\$\n${normalizeOcrText(line, forLatexBlock: true)}\n\$\$'
              : line,
          hint: 'Línea OCR: $line',
        ));
        cursorY += 32.0;
      }
    }

    // 3. Vectorized geometric diagrams
    for (final entry in diagramSvgs.entries) {
      items.add((
        y: entry.key.left > page.width * 0.38
            ? entry.key.center.dy
            : entry.key.top,
        md: entry.value,
        hint: 'Diagrama geométrico detectado en y=${entry.key.top.round()}..${entry.key.bottom.round()} (${diagrams.length} figura(s))',
      ));
    }

    items.sort((a, b) => a.y.compareTo(b.y));

    final mdBuf = StringBuffer('# ${notebook.title}\n\n');
    for (final it in items) {
      mdBuf.writeln(it.md);
      mdBuf.writeln();
    }

    final hintsBuf = StringBuffer();
    for (final it in items) {
      hintsBuf.writeln('- ${it.hint}');
    }

    return LocalPageAnalysis(
      markdown: mdBuf.toString().trim(),
      structuralHints: hintsBuf.toString().trim(),
      diagramClusters: diagrams,
    );
  }

  /// Normalizes common Apple Vision handwriting OCR quirks (Spanish tokens & math).
  static String normalizeOcrText(String raw, {bool forLatexBlock = false}) {
    var s = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty) return '';

    // Multiplication sign mistaken for variable "x" before Spanish connectors.
    s = s.replaceFirst(
      RegExp(r'^[×✕]\s*(?=(?:si|Si|es|Es|en|En|y|Y|o|O)\b)'),
      'x ',
    );

    if (s.contains('=')) {
      // Plus sign mistaken for "t" inside algebraic expressions (e.g. y = mxtb -> y = mx + b)
      s = s.replaceAllMapped(
        RegExp(r'=\s*([a-zA-Z]?)\s*([xXzZnN])\s*t\s*([a-zA-Z0-9]+)\b'),
        (m) => '= ${m.group(1)}${m.group(2)} + ${m.group(3)}',
      );
      s = s.replaceAllMapped(
        RegExp(r'=\s*([a-zA-Z])t([a-zA-Z0-9])\b'),
        (m) => '= ${m.group(1)} + ${m.group(2)}',
      );
      s = s.replaceAllMapped(
        RegExp(r'=\s*([a-zA-Z])\s+t\s+([a-zA-Z0-9]+)\b'),
        (m) => '= ${m.group(1)} + ${m.group(2)}',
      );

      final wc = s.split(RegExp(r'\s+')).length;
      if (wc <= 8 && s.length <= 56) {
        s = s
            .replaceAll(RegExp(r'\s*=\s*'), ' = ')
            .replaceAll(RegExp(r'\s*\+\s*'), ' + ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
      }
    }

    if (forLatexBlock) {
      s = s.replaceAllMapped(
        RegExp(r'(Δ|d)\s*([a-zA-Z])\s*/\s*(Δ|d)\s*([a-zA-Z])\b'),
        (m) {
          final numPrefix = m.group(1) == 'Δ' ? r'\Delta ' : 'd';
          final denPrefix = m.group(3) == 'Δ' ? r'\Delta ' : 'd';
          return '\\frac{$numPrefix${m.group(2)}}{$denPrefix${m.group(4)}}';
        },
      );
      s = s.replaceAllMapped(
        RegExp(r'∂\s*([a-zA-Zα-ωΑ-Ω]*)\s*/\s*∂\s*([a-zA-Zα-ωΑ-Ω]+)\b'),
        (m) {
          final numVar = m.group(1) ?? '';
          final denVar = m.group(2)!;
          return numVar.isEmpty
              ? '\\frac{\\partial}{\\partial $denVar}'
              : '\\frac{\\partial $numVar}{\\partial $denVar}';
        },
      );
      s = s.replaceAllMapped(
        RegExp(r'\(([^()]+)\)\s*/\s*\(([^()]+)\)'),
        (m) => '\\frac{${m.group(1)}}{${m.group(2)}}',
      );
      s = s.replaceAllMapped(
        RegExp(r'√\(([^()]+)\)'),
        (m) => '\\sqrt{${m.group(1)}}',
      );
      s = s.replaceAllMapped(
        RegExp(r'√([a-zA-Z0-9]+)'),
        (m) => '\\sqrt{${m.group(1)}}',
      );
      // Dirac bra-ket shorthand: |psi> -> \ket{psi}, <phi| -> \bra{phi}
      s = s.replaceAllMapped(
        RegExp(r'\|([a-zA-Zα-ωΑ-Ω0-9_\\]+)>'),
        (m) => '\\ket{${m.group(1)}}',
      );
      s = s.replaceAllMapped(
        RegExp(r'<([a-zA-Zα-ωΑ-Ω0-9_\\]+)\|'),
        (m) => '\\bra{${m.group(1)}}',
      );

      const latexReplacements = <String, String>{
        'α': r'\alpha',
        'β': r'\beta',
        'γ': r'\gamma',
        'δ': r'\delta',
        'ε': r'\varepsilon',
        'ζ': r'\zeta',
        'η': r'\eta',
        'θ': r'\theta',
        'κ': r'\kappa',
        'λ': r'\lambda',
        'μ': r'\mu',
        'ν': r'\nu',
        'ξ': r'\xi',
        'π': r'\pi',
        'ρ': r'\rho',
        'σ': r'\sigma',
        'τ': r'\tau',
        'φ': r'\phi',
        'χ': r'\chi',
        'ψ': r'\psi',
        'ω': r'\omega',
        'Γ': r'\Gamma',
        'Δ': r'\Delta',
        'Θ': r'\Theta',
        'Λ': r'\Lambda',
        'Ξ': r'\Xi',
        'Π': r'\Pi',
        'Σ': r'\Sigma',
        'Φ': r'\Phi',
        'Ψ': r'\Psi',
        'Ω': r'\Omega',
        '≤': r' \leq ',
        '≥': r' \geq ',
        '≠': r' \neq ',
        '≈': r' \approx ',
        '±': r' \pm ',
        '×': r' \times ',
        '·': r' \cdot ',
        '∞': r'\infty',
        '→': r' \to ',
        '⇒': r' \Rightarrow ',
        '⇔': r' \Leftrightarrow ',
        '∈': r' \in ',
        '∉': r' \notin ',
        '⊂': r' \subset ',
        '⊆': r' \subseteq ',
        '∀': r'\forall ',
        '∃': r'\exists ',
        '∂': r'\partial ',
        '∇': r'\nabla ',
        '∫': r'\int ',
        '∑': r'\sum ',
      };
      for (final entry in latexReplacements.entries) {
        s = s.replaceAll(entry.key, entry.value);
      }
      s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    return s;
  }

  static bool _looksLikeStandaloneEquation(String text) {
    final t = text.trim();
    if (t.length > 64 || t.contains('?')) return false;
    final hasOp =
        t.contains('=') ||
        t.contains('∫') ||
        t.contains('∑') ||
        t.contains('^') ||
        t.contains('≤') ||
        t.contains('≥') ||
        t.contains('≠') ||
        t.contains('≈') ||
        t.contains('⇒') ||
        t.contains('⇔') ||
        t.contains('∇') ||
        t.contains('∂') ||
        t.contains(r'\frac') ||
        t.contains(r'\int') ||
        t.contains(r'\sum') ||
        t.contains(r'\ket') ||
        t.contains(r'\bra');
    final wordCount = t.split(RegExp(r'\s+')).length;
    return hasOp && wordCount <= 8;
  }

  /// Orders OCR blocks in true reading order using recursive XY-Cut projection
  /// so multi-column pages read column-by-column instead of interleaving across gutters.
  static List<VisionOcrBlock> orderBlocksByXYCut(List<VisionOcrBlock> blocks) {
    if (blocks.length <= 1) return List<VisionOcrBlock>.from(blocks);

    List<VisionOcrBlock> recurse(List<VisionOcrBlock> group, int depth) {
      if (group.length <= 1 || depth > 12) return group;

      // 1. Check for a clean vertical gutter (X-cut) between multi-block columns
      final byX = List<VisionOcrBlock>.from(group)
        ..sort((a, b) => a.x.compareTo(b.x));
      var bestXGap = 0.0;
      var bestXSplit = -1;
      var runningMaxRight = byX.first.x + byX.first.width;
      for (var i = 0; i < byX.length - 1; i++) {
        runningMaxRight = math.max(
          runningMaxRight,
          byX[i].x + byX[i].width,
        );
        final gap = byX[i + 1].x - runningMaxRight;
        if (gap >= 0.06 && gap > bestXGap) {
          final leftCount = i + 1;
          final rightCount = byX.length - leftCount;
          if (leftCount >= 2 && rightCount >= 2) {
            bestXGap = gap;
            bestXSplit = leftCount;
          }
        }
      }
      if (bestXSplit != -1) {
        final left = byX.sublist(0, bestXSplit);
        final right = byX.sublist(bestXSplit);
        final leftMinY = left.map((b) => b.y).reduce(math.min);
        final leftMaxY = left.map((b) => b.y + b.height).reduce(math.max);
        final rightMinY = right.map((b) => b.y).reduce(math.min);
        final rightMaxY = right.map((b) => b.y + b.height).reduce(math.max);
        final yOverlap =
            math.min(leftMaxY, rightMaxY) - math.max(leftMinY, rightMinY);
        if (yOverlap > 0.02) {
          return [...recurse(left, depth + 1), ...recurse(right, depth + 1)];
        }
      }

      // 2. Otherwise split on cleanest horizontal band gap (Y-cut)
      final byY = List<VisionOcrBlock>.from(group)
        ..sort((a, b) => a.y.compareTo(b.y));
      var bestYGap = 0.0;
      var bestYSplit = -1;
      var runningMaxBottom = byY.first.y + byY.first.height;
      for (var i = 0; i < byY.length - 1; i++) {
        runningMaxBottom = math.max(
          runningMaxBottom,
          byY[i].y + byY[i].height,
        );
        final gap = byY[i + 1].y - runningMaxBottom;
        if (gap >= 0.035 && gap > bestYGap) {
          bestYGap = gap;
          bestYSplit = i + 1;
        }
      }
      if (bestYSplit != -1) {
        return [
          ...recurse(byY.sublist(0, bestYSplit), depth + 1),
          ...recurse(byY.sublist(bestYSplit), depth + 1),
        ];
      }

      byY.sort((a, b) {
        final dy = a.y - b.y;
        if (dy.abs() > 0.015) return dy < 0 ? -1 : 1;
        return a.x.compareTo(b.x);
      });
      return byY;
    }

    return recurse(List<VisionOcrBlock>.from(blocks), 0);
  }

  /// Extracts directed parent -> children hierarchies from straight arrow strokes linking OCR blocks.
  static ({
    List<({double topY, String markdown})> trees,
    Set<VisionOcrBlock> consumedBlocks,
  }) extractArrowHierarchy({
    required List<InkStroke> strokes,
    required List<VisionOcrBlock> blocks,
    required Size pageSize,
    Set<VisionOcrBlock> diagramBlockSet = const {},
  }) {
    final candidates = blocks.where((b) => !diagramBlockSet.contains(b)).toList();
    if (strokes.isEmpty || candidates.length < 2) {
      return (trees: const [], consumedBlocks: <VisionOcrBlock>{});
    }

    final rects = <VisionOcrBlock, Rect>{
      for (final b in candidates)
        b: Rect.fromLTWH(
          b.x * pageSize.width,
          b.y * pageSize.height,
          b.width * pageSize.width,
          b.height * pageSize.height,
        ),
    };

    VisionOcrBlock? nearestBlock(Offset pt) {
      VisionOcrBlock? best;
      var bestDist = 32.0;
      for (final b in candidates) {
        final r = rects[b]!.inflate(18.0);
        final clampedX = pt.dx.clamp(r.left, r.right);
        final clampedY = pt.dy.clamp(r.top, r.bottom);
        final d = (pt - Offset(clampedX, clampedY)).distance;
        if (d < bestDist) {
          bestDist = d;
          best = b;
        }
      }
      return best;
    }

    final childrenMap = <VisionOcrBlock, List<VisionOcrBlock>>{};
    final inDegree = <VisionOcrBlock, int>{};
    final nodesInEdges = <VisionOcrBlock>{};

    for (final s in strokes) {
      if (s.points.length < 2 || s.isHighlighter || _looksLikeCursive(s)) {
        continue;
      }
      final p0 = s.points.first.offset;
      final p1 = s.points.last.offset;
      final chord = (p1 - p0).distance;
      final arc = _arcLength(s.points);
      final linearity = arc > 1e-3 ? chord / arc : 0.0;
      if (chord < 45.0 || linearity < 0.85) continue;

      final src = nearestBlock(p0);
      final dst = nearestBlock(p1);
      if (src == null || dst == null || identical(src, dst)) continue;

      // Ensure directional flow aligns top-to-bottom or left-to-right
      final parent = (rects[src]!.top <= rects[dst]!.top + 24.0 ||
              rects[src]!.left <= rects[dst]!.left)
          ? src
          : dst;
      final child = identical(parent, src) ? dst : src;
      final list = childrenMap.putIfAbsent(parent, () => []);
      if (!list.contains(child)) {
        list.add(child);
        inDegree[child] = (inDegree[child] ?? 0) + 1;
        inDegree.putIfAbsent(parent, () => 0);
        nodesInEdges..add(parent)..add(child);
      }
    }

    if (nodesInEdges.isEmpty) {
      return (trees: const [], consumedBlocks: <VisionOcrBlock>{});
    }

    final roots = nodesInEdges
        .where((n) => (inDegree[n] ?? 0) == 0)
        .toList()
      ..sort((a, b) => a.y.compareTo(b.y));
    if (roots.isEmpty) {
      final fallbackRoot = nodesInEdges.reduce((a, b) => a.y <= b.y ? a : b);
      roots.add(fallbackRoot);
    }

    final trees = <({double topY, String markdown})>[];
    final visitedGlobal = <VisionOcrBlock>{};

    for (final root in roots) {
      if (visitedGlobal.contains(root)) continue;
      final buf = StringBuffer();
      var minTop = rects[root]!.top;

      void dfs(VisionOcrBlock node, int depth) {
        if (visitedGlobal.contains(node) || depth > 5) return;
        visitedGlobal.add(node);
        minTop = math.min(minTop, rects[node]!.top);
        final text = normalizeOcrText(node.text, forLatexBlock: false);
        if (text.isNotEmpty) {
          buf.writeln('${'  ' * depth}- $text');
        }
        final kids = List<VisionOcrBlock>.from(childrenMap[node] ?? const [])
          ..sort((a, b) => a.y.compareTo(b.y));
        for (final k in kids) {
          dfs(k, depth + 1);
        }
      }

      dfs(root, 0);
      final md = buf.toString().trimRight();
      if (md.isNotEmpty) {
        trees.add((topY: minTop, markdown: md));
      }
    }

    return (trees: trees, consumedBlocks: visitedGlobal);
  }

  /// Promotes paragraphs with explicit STEM prefixes (e.g. `Definición:`, `Teorema (Stokes):`)
  /// into editorial callout blockquotes. Returns null for ordinary prose.
  static String? formatAcademicCallout(String paragraph) {
    final trimmed = paragraph.trim();
    if (trimmed.isEmpty || trimmed.startsWith('>')) return null;

    final match = RegExp(
      r'^(Definici[oó]n|Definition|Def\.|Teorema|Theorem|Thm\.|Lema|Lemma|Proposici[oó]n|Proposition|Corolario|Corollary|Demostraci[oó]n|Prueba|Proof|Ejemplo|Example|Ej\.|Axioma|Axiom|Propiedad|Property|Observaci[oó]n|Remark|Nota)(?:\s+(\([^)]+\)|[0-9]+(?:\.[0-9]+)*))?\s*[:—-]\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (match == null) return null;

    final rawKind = match.group(1)!.toLowerCase();
    final qualifier = (match.group(2) ?? '').trim();
    final body = match.group(3)!.trim();
    if (body.isEmpty) return null;

    String canonical;
    if (rawKind.startsWith('def')) {
      canonical = rawKind == 'definition' ? 'Definition' : 'Definición';
    } else if (rawKind.startsWith('teo') || rawKind.startsWith('theo') || rawKind.startsWith('thm')) {
      canonical = rawKind.startsWith('t') && rawKind.contains('h') ? 'Theorem' : 'Teorema';
    } else if (rawKind.startsWith('lem')) {
      canonical = rawKind == 'lemma' ? 'Lemma' : 'Lema';
    } else if (rawKind.startsWith('prop') && !rawKind.startsWith('propied')) {
      canonical = rawKind == 'proposition' ? 'Proposition' : 'Proposición';
    } else if (rawKind.startsWith('cor')) {
      canonical = rawKind == 'corollary' ? 'Corollary' : 'Corolario';
    } else if (rawKind.startsWith('demo') || rawKind.startsWith('prue')) {
      canonical = 'Demostración';
    } else if (rawKind == 'proof') {
      canonical = 'Proof';
    } else if (rawKind.startsWith('ej')) {
      canonical = 'Ejemplo';
    } else if (rawKind == 'example') {
      canonical = 'Example';
    } else if (rawKind.startsWith('ax')) {
      canonical = rawKind == 'axiom' ? 'Axiom' : 'Axioma';
    } else if (rawKind.startsWith('propied') || rawKind == 'property') {
      canonical = rawKind == 'property' ? 'Property' : 'Propiedad';
    } else if (rawKind.startsWith('obs')) {
      canonical = 'Observación';
    } else if (rawKind == 'remark') {
      canonical = 'Remark';
    } else {
      canonical = 'Nota';
    }

    final header = qualifier.isNotEmpty ? '$canonical $qualifier' : canonical;
    return '> **$header:** $body';
  }

  static _PlacedLabel _placeLabelWithoutCollision({
    required String text,
    required Offset desired,
    required List<_SvgSeg> segs,
    required List<_PlacedLabel> existingLabels,
    required double viewW,
    required double viewH,
  }) {
    // Collect perpendicular offset normals from nearby segments
    final candidates = <Offset>[desired];
    _SvgSeg? nearest;
    var minDist = double.infinity;
    for (final seg in segs) {
      final d = distancePointToSegment(desired, seg.a, seg.b);
      if (d < minDist) {
        minDist = d;
        nearest = seg;
      }
    }
    if (nearest != null) {
      final dir = nearest.b - nearest.a;
      final len = math.max(1.0, dir.distance);
      final nx = -dir.dy / len;
      final ny = dir.dx / len;
      for (final dist in const [16.0, 24.0, 32.0]) {
        candidates.add(desired + Offset(nx * dist, ny * dist));
        candidates.add(desired - Offset(nx * dist, ny * dist));
      }
    }
    for (final step in const [
      Offset(0, -16),
      Offset(0, 18),
      Offset(18, 0),
      Offset(-18, 0),
      Offset(16, -16),
      Offset(-16, -16),
      Offset(16, 20),
      Offset(-16, 20),
      Offset(0, -28),
      Offset(0, 30),
    ]) {
      candidates.add(desired + step);
    }

    var bestPos = desired;
    var bestScore = double.infinity;
    for (final c in candidates) {
      final clamped = Offset(
        c.dx.clamp(12.0, math.max(24.0, viewW - 76.0)),
        c.dy.clamp(16.0, math.max(24.0, viewH - 12.0)),
      );
      final rect = _estimateSvgLabelRect(text, clamped.dx, clamped.dy);
      final segCollision = _hasSegmentCollision(rect, segs, minGap: 6.5);
      final lblCollision = _overlapsAnyLabel(rect, existingLabels);
      final penalty =
          (segCollision ? 1000.0 : 0.0) +
          (lblCollision ? 500.0 : 0.0) +
          (clamped - desired).distance;
      if (penalty < bestScore) {
        bestScore = penalty;
        bestPos = clamped;
        if (!segCollision && !lblCollision) break;
      }
    }

    return _PlacedLabel(
      text: text,
      x: bestPos.dx,
      y: bestPos.dy,
      rect: _estimateSvgLabelRect(text, bestPos.dx, bestPos.dy),
    );
  }

  static Rect _estimateSvgLabelRect(String text, double x, double y) {
    final w = math.max(12.0, text.length * 7.0);
    return Rect.fromLTWH(x - 2.0, y - 12.0, w + 4.0, 15.0);
  }

  static bool _overlapsAnyLabel(Rect r, List<_PlacedLabel> others) {
    for (final o in others) {
      if (r.inflate(2.0).overlaps(o.rect)) return true;
    }
    return false;
  }

  static bool _hasSegmentCollision(
    Rect labelRect,
    List<_SvgSeg> segs, {
    required double minGap,
  }) {
    final expanded = labelRect.inflate(minGap);
    for (final seg in segs) {
      if (expanded.contains(seg.a) || expanded.contains(seg.b)) {
        return true;
      }
      // Sample 5 points along segment & test against labelRect center/corners
      for (var t = 0.0; t <= 1.0; t += 0.25) {
        final pt = Offset(
          seg.a.dx + (seg.b.dx - seg.a.dx) * t,
          seg.a.dy + (seg.b.dy - seg.a.dy) * t,
        );
        if (expanded.contains(pt)) return true;
      }
    }
    return false;
  }

  static List<_SvgSeg> _extractSvgSegments(String svg) {
    final out = <_SvgSeg>[];
    final lineRe = RegExp(
      r'<line\b[^>]*x1="(-?\d+(?:\.\d+)?)"[^>]*y1="(-?\d+(?:\.\d+)?)"[^>]*x2="(-?\d+(?:\.\d+)?)"[^>]*y2="(-?\d+(?:\.\d+)?)"',
      caseSensitive: false,
    );
    for (final m in lineRe.allMatches(svg)) {
      out.add(
        _SvgSeg(
          Offset(double.parse(m.group(1)!), double.parse(m.group(2)!)),
          Offset(double.parse(m.group(3)!), double.parse(m.group(4)!)),
        ),
      );
    }

    final polyRe = RegExp(
      r'<(?:polyline|polygon)\b[^>]*points="([^"]+)"',
      caseSensitive: false,
    );
    for (final m in polyRe.allMatches(svg)) {
      final nums = m
          .group(1)!
          .trim()
          .split(RegExp(r'[\s,]+'))
          .map(double.tryParse)
          .whereType<double>()
          .toList();
      for (var i = 0; i + 3 < nums.length; i += 2) {
        out.add(
          _SvgSeg(Offset(nums[i], nums[i + 1]), Offset(nums[i + 2], nums[i + 3])),
        );
      }
    }

    final pathRe = RegExp(
      r'<path\b[^>]*\bd="([^"]+)"',
      caseSensitive: false,
    );
    for (final m in pathRe.allMatches(svg)) {
      final nums = RegExp(r'-?\d+(?:\.\d+)?')
          .allMatches(m.group(1)!)
          .map((n) => double.parse(n.group(0)!))
          .toList();
      for (var i = 0; i + 3 < nums.length; i += 2) {
        out.add(
          _SvgSeg(Offset(nums[i], nums[i + 1]), Offset(nums[i + 2], nums[i + 3])),
        );
      }
    }

    return out;
  }

  static void _addRectSegs(List<_SvgSeg> segs, Rect r) {
    segs.add(_SvgSeg(r.topLeft, r.topRight));
    segs.add(_SvgSeg(r.topRight, r.bottomRight));
    segs.add(_SvgSeg(r.bottomRight, r.bottomLeft));
    segs.add(_SvgSeg(r.bottomLeft, r.topLeft));
  }

  static Rect _rectOf(List<Offset> pts) {
    var minX = pts.first.dx, maxX = pts.first.dx;
    var minY = pts.first.dy, maxY = pts.first.dy;
    for (final p in pts) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static double _maxDeviationFromChord(List<Offset> pts) {
    if (pts.length < 3) return 0.0;
    var maxD = 0.0;
    for (var i = 1; i < pts.length - 1; i++) {
      final d = distancePointToSegment(pts[i], pts.first, pts.last);
      if (d > maxD) maxD = d;
    }
    return maxD;
  }

  static List<Offset> _rdpSimplify(List<Offset> pts, double eps) {
    if (pts.length <= 2) return pts;
    var maxDist = 0.0;
    var idx = 0;
    for (var i = 1; i < pts.length - 1; i++) {
      final d = distancePointToSegment(pts[i], pts.first, pts.last);
      if (d > maxDist) {
        maxDist = d;
        idx = i;
      }
    }
    if (maxDist > eps) {
      final left = _rdpSimplify(pts.sublist(0, idx + 1), eps);
      final right = _rdpSimplify(pts.sublist(idx), eps);
      return [...left.take(left.length - 1), ...right];
    }
    return [pts.first, pts.last];
  }

  static String _escapeXml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
