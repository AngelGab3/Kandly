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
          s.bounds.left - 24.0,
          s.bounds.top - 16.0,
          s.bounds.right + 24.0,
          s.bounds.bottom + 16.0,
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

    if (strokes.length == 1 && _isClosedLoop(strokes.first) && box.width >= 100 && box.height >= 45) {
      // Single large closed frame around area could be either diagram/box
      return StrokeClusterKind.diagram;
    }

    var longGeometricCount = 0;
    var hasHorizontalLong = false;
    var hasVerticalLong = false;
    var closedLoops = 0;

    for (final s in strokes) {
      final span = (s.bounds.width * s.bounds.width + s.bounds.height * s.bounds.height);
      final chord = s.points.length >= 2
          ? (s.points.last.offset - s.points.first.offset).distance
          : 0.0;
      final arc = _arcLength(s.points);
      final linearity = arc > 1e-3 ? chord / arc : 0.0;

      if (chord >= 68.0 && linearity >= 0.84) {
        longGeometricCount++;
        if (s.bounds.width >= 60.0 && s.bounds.height <= 26.0) {
          hasHorizontalLong = true;
        }
        if (s.bounds.height >= 60.0 && s.bounds.width <= 26.0) {
          hasVerticalLong = true;
        }
      }
      if (_isClosedLoop(s) && s.bounds.longestSide >= 36.0) {
        closedLoops++;
      }
      if (span >= 95.0 * 95.0 && s.points.length >= 6 && linearity >= 0.65 && !_looksLikeCursive(s)) {
        longGeometricCount++;
      }
    }

    if ((hasHorizontalLong && hasVerticalLong) ||
        longGeometricCount >= 2 ||
        (closedLoops >= 1 && (longGeometricCount >= 1 || box.longestSide >= 90.0)) ||
        (box.width >= 120.0 && box.height >= 90.0 && longGeometricCount >= 1)) {
      return StrokeClusterKind.diagram;
    }

    return StrokeClusterKind.handwriting;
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

    final box = diagram.bounds;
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
    final smallArrowParts = <InkStroke>{};

    // Identify small V-shaped ticks near endpoints of long strokes as arrowheads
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

    final arrowTargets = <String>{};
    for (final ls in longStrokes) {
      final endPt = ls.points.last.offset;
      final startPt = ls.points.first.offset;
      for (final ss in shortStrokes) {
        if (ss.bounds.longestSide <= 28.0) {
          final mid = ss.bounds.center;
          if ((mid - endPt).distance <= 22.0 || (mid - startPt).distance <= 22.0) {
            arrowTargets.add(ls.id);
            smallArrowParts.add(ss);
          }
        }
      }
    }

    for (final s in diagram.strokes) {
      if (smallArrowParts.contains(s) || s.points.isEmpty) continue;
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
          final simplified = _rdpSimplify(svgPts, 5.0);
          if (simplified.length <= 6) {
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
        final angleDeg = (math.atan2(sy2 - sy1, sx2 - sx1) * 180.0 / math.pi).abs();
        if (angleDeg < 6.0 || (180.0 - angleDeg).abs() < 6.0) {
          final midY = (sy1 + sy2) * 0.5;
          sy1 = midY;
          sy2 = midY;
        } else if ((angleDeg - 90.0).abs() < 6.0) {
          final midX = (sx1 + sx2) * 0.5;
          sx1 = midX;
          sx2 = midX;
        }
        final hasArrow = arrowTargets.contains(s.id);
        final isAxis = (sy1 == sy2 || sx1 == sx2) && (p2 - p1).distance >= 60.0;
        final color = isAxis ? strokeHex : accentHex;
        final markerAttr = hasArrow ? ' marker-end="url(#kandly-arrow)"' : '';
        primitiveSvg.writeln(
          '  <line x1="${sx1.toStringAsFixed(1)}" y1="${sy1.toStringAsFixed(1)}" '
          'x2="${sx2.toStringAsFixed(1)}" y2="${sy2.toStringAsFixed(1)}" '
          'stroke="$color" stroke-width="${isAxis ? 2.2 : 2.0}" stroke-linecap="round"$markerAttr />',
        );
        collisionSegs.add(_SvgSeg(Offset(sx1, sy1), Offset(sx2, sy2)));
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
      final pageCenter = Offset(
        blk.centerX * pageSize.width,
        blk.centerY * pageSize.height,
      );
      final svgAnchor = toSvg(pageCenter);
      final cleanText = _escapeXml(blk.text);
      final placedLabel = _placeLabelWithoutCollision(
        text: blk.text,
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

    // Match OCR blocks belonging to diagram bounding boxes
    final diagramBlockSet = <VisionOcrBlock>{};
    final diagramSvgs = <Rect, String>{};

    for (final diag in diagrams) {
      final padded = diag.bounds.inflate(28.0);
      final matched = <VisionOcrBlock>[];
      for (final b in blocks) {
        final center = Offset(b.centerX * page.width, b.centerY * page.height);
        if (padded.contains(center)) {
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
      diagramSvgs[diag.bounds] = svg;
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

    // 2. Non-diagram OCR blocks with hierarchy heuristics
    final remainingBlocks = blocks
        .where((b) => !diagramBlockSet.contains(b))
        .toList()
      ..sort((a, b) => a.y.compareTo(b.y));

    final avgHeight = remainingBlocks.isEmpty
        ? 0.03
        : remainingBlocks.map((b) => b.height).reduce((a, b) => a + b) /
            remainingBlocks.length;

    for (final blk in remainingBlocks) {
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
      final isHeading =
          isUnderlined ||
          (blk.height >= math.max(0.036, avgHeight * 1.38) &&
              blk.text.length <= 64);
      final isBullet = RegExp(r'^[-•*]\s+').hasMatch(blk.text);

      String mdLine;
      if (isHeading) {
        mdLine = '## ${blk.text}';
      } else if (isBullet) {
        mdLine = '- ${blk.text.replaceFirst(RegExp(r"^[-•*]\s+"), "")}';
      } else if (_looksLikeStandaloneEquation(blk.text)) {
        mdLine = '\$\$\n${blk.text}\n\$\$';
      } else {
        mdLine = blk.text;
      }

      items.add((
        y: blkRect.top,
        md: mdLine,
        hint: 'Bloque OCR (y=${blkRect.top.round()}${isHeading ? ", título" : ""}): ${blk.text}',
      ));
    }

    //Fallback when no blocks map was passed (e.g. plain Vision text only)
    if (remainingBlocks.isEmpty && (ocrResult?.lines.isNotEmpty ?? false)) {
      var cursorY = 40.0;
      for (final line in ocrResult!.lines) {
        items.add((
          y: cursorY,
          md: _looksLikeStandaloneEquation(line) ? '\$\$\n$line\n\$\$' : line,
          hint: 'Línea OCR: $line',
        ));
        cursorY += 32.0;
      }
    }

    // 3. Vectorized geometric diagrams
    for (final entry in diagramSvgs.entries) {
      items.add((
        y: entry.key.top,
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

  static bool _looksLikeStandaloneEquation(String text) {
    final t = text.trim();
    if (t.length > 52 || t.contains('?')) return false;
    final hasOp = t.contains('=') || t.contains('∫') || t.contains('∑') || t.contains('^');
    final wordCount = t.split(RegExp(r'\s+')).length;
    return hasOp && wordCount <= 7;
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
