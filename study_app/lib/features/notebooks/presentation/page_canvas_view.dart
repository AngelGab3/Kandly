import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/latex_macros.dart';
import '../domain/geometry_engine.dart';
import '../domain/notebook_models.dart';

/// Ephemeral laser trail point that fades over ~1.5 seconds without dirtying page ink.
class LaserTrailPoint {
  const LaserTrailPoint({required this.offset, required this.createdMs});
  final Offset offset;
  final int createdMs;
}

/// Dual-layer 120 Hz US Letter page renderer:
/// 1) Committed layer backed by a cached [ui.Picture] + [SpatialStrokeIndex]
/// 2) Isolated [RepaintBoundary] Active layer for live strokes, laser, lasso, ruler & auto-shapes.
class PageCanvasView extends StatefulWidget {
  const PageCanvasView({
    super.key,
    required this.page,
    required this.toolMode,
    required this.inkColor,
    required this.strokeWidth,
    required this.stylusOnly,
    required this.highlighterStraightLine,
    required this.eraserHighlighterOnly,
    required this.ruler,
    required this.anchors,
    required this.isRecordingAudio,
    required this.recordingElapsedMs,
    required this.audioPlaybackMs,
    required this.isAudioPlaying,
    required this.pdfBackgroundBytes,
    required this.highlightBbox,
    required this.selectedStrokeIds,
    required this.selectedObjectIds,
    required this.selectionBbox,
    required this.onStrokeCommitted,
    required this.onAutoShapeCommitted,
    required this.onVectorErase,
    required this.onPartialErase,
    required this.onLassoSelected,
    required this.onLassoDragged,
    required this.onTapCreateObject,
    required this.onUpdateObject,
    required this.onEditObject,
    required this.onDeleteObject,
    required this.onEyedropColor,
    required this.onAudioTapSeek,
    required this.onAnchorTapped,
    required this.onRulerChanged,
  });

  final NotebookPage page;
  final CanvasToolMode toolMode;
  final Color inkColor;
  final double strokeWidth;
  final bool stylusOnly;
  final bool highlighterStraightLine;
  final bool eraserHighlighterOnly;
  final RulerOverlayState ruler;
  final List<PageAnchorMarker> anchors;
  final bool isRecordingAudio;
  final int recordingElapsedMs;
  final int? audioPlaybackMs;
  final bool isAudioPlaying;
  final Uint8List? pdfBackgroundBytes;
  final AnchorBBox? highlightBbox;
  final Set<String> selectedStrokeIds;
  final Set<String> selectedObjectIds;
  final Rect? selectionBbox;

  final ValueChanged<InkStroke> onStrokeCommitted;
  final ValueChanged<List<InkStroke>> onAutoShapeCommitted;
  final ValueChanged<Set<String>> onVectorErase;
  final ValueChanged<PartialEraseOutcome> onPartialErase;
  final ValueChanged<LassoSelectionResult> onLassoSelected;
  final ValueChanged<Offset> onLassoDragged;
  final void Function(Offset position, CanvasObjectType type) onTapCreateObject;
  final ValueChanged<CanvasObject> onUpdateObject;
  final ValueChanged<CanvasObject> onEditObject;
  final ValueChanged<CanvasObject> onDeleteObject;
  final ValueChanged<Color> onEyedropColor;
  final ValueChanged<int> onAudioTapSeek;
  final ValueChanged<PageAnchorMarker> onAnchorTapped;
  final ValueChanged<RulerOverlayState> onRulerChanged;

  @override
  State<PageCanvasView> createState() => PageCanvasViewState();
}

class PageCanvasViewState extends State<PageCanvasView> {
  final SpatialStrokeIndex _spatialIndex = SpatialStrokeIndex();
  ui.Picture? _committedPicture;
  bool? _committedIsDark;
  int _committedCacheKey = 0;
  ui.Image? _pdfBgImage;
  Uint8List? _lastPdfBytes;

  // Active 120 Hz stroke & interactive Auto-Shape control-point state
  InkStroke? _activeStroke;
  AutoShapeMatch? _snappedMatch;
  AutoShapeMatch? _editingAutoShape;
  int? _draggingControlPointIndex;
  Timer? _holdToSnapTimer;
  Offset? _lastStylusPos;
  int _lastPointMs = 0;
  int _activePointerCount = 0;
  int? _drawingPointerId;

  // Batched Eraser drag state (emits 1 atomic Undo command & 1 delta op per swipe)
  bool _isErasingDrag = false;
  List<InkStroke>? _eraserWorkingStrokes;
  final SpatialStrokeIndex _eraserWorkingIndex = SpatialStrokeIndex();
  final Set<String> _eraserOrigIds = {};
  final Set<String> _eraserTouchedOrigIds = {};

  // Laser pointer ephemeral trail
  final List<LaserTrailPoint> _laserTrail = [];
  Timer? _laserFadeTimer;

  // Lasso path / rect / drag
  final List<Offset> _lassoPoly = [];
  Offset? _lassoRectStart;
  Offset? _lassoRectEnd;
  bool _draggingSelection = false;
  Offset _selectionDragAccum = Offset.zero;

  // Ruler drag state
  bool _draggingRuler = false;

  int _idCounter = 0;
  String _nextId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  @override
  void initState() {
    super.initState();
    _spatialIndex.rebuild(widget.page.strokes);
    _decodePdfImageIfNeeded();
  }

  @override
  void didUpdateWidget(covariant PageCanvasView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.toolMode != widget.toolMode && _editingAutoShape != null) {
      _commitEditingAutoShape();
    }
    if (!identical(oldWidget.page.strokes, widget.page.strokes) ||
        oldWidget.page.template != widget.page.template ||
        oldWidget.page.orientation != widget.page.orientation ||
        oldWidget.audioPlaybackMs != widget.audioPlaybackMs) {
      _spatialIndex.rebuild(widget.page.strokes);
      _invalidateCommittedCache();
    }
    if (oldWidget.pdfBackgroundBytes != widget.pdfBackgroundBytes) {
      _decodePdfImageIfNeeded();
    }
  }

  void _commitEditingAutoShape() {
    final shape = _editingAutoShape;
    if (shape == null) return;
    _editingAutoShape = null;
    _draggingControlPointIndex = null;
    if (shape.strokes.isNotEmpty) {
      widget.onAutoShapeCommitted(shape.strokes);
    }
  }

  @override
  void dispose() {
    _holdToSnapTimer?.cancel();
    _laserFadeTimer?.cancel();
    _committedPicture?.dispose();
    _pdfBgImage?.dispose();
    super.dispose();
  }

  void _invalidateCommittedCache() {
    _committedPicture?.dispose();
    _committedPicture = null;
    _committedCacheKey++;
  }

  Future<void> _decodePdfImageIfNeeded() async {
    final bytes = widget.pdfBackgroundBytes;
    if (bytes == null || bytes.isEmpty) {
      if (_pdfBgImage != null) {
        _pdfBgImage?.dispose();
        _pdfBgImage = null;
        _lastPdfBytes = null;
        _invalidateCommittedCache();
        if (mounted) setState(() {});
      }
      return;
    }
    if (identical(bytes, _lastPdfBytes)) return;
    _lastPdfBytes = bytes;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      _pdfBgImage?.dispose();
      _pdfBgImage = frame.image;
      _invalidateCommittedCache();
      setState(() {});
    } catch (_) {}
  }

  /// Rasterizes ONLY the requested [region] of this US Letter page to PNG bytes for Cognitive Lasso / LaTeX OCR.
  Future<Uint8List> captureRegionPng(
    Rect region, {
    required KandlyTheme theme,
  }) async {
    final pad = 16.0;
    final clamped = Rect.fromLTRB(
      (region.left - pad).clamp(0.0, widget.page.width),
      (region.top - pad).clamp(0.0, widget.page.height),
      (region.right + pad).clamp(1.0, widget.page.width),
      (region.bottom + pad).clamp(1.0, widget.page.height),
    );
    const scale = 2.0;
    final outW = math.max(32, (clamped.width * scale).round());
    final outH = math.max(32, (clamped.height * scale).round());

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
      Paint()..color = theme.surface,
    );
    canvas.scale(scale, scale);
    canvas.translate(-clamped.left, -clamped.top);

    final strokes = widget.page.strokes
        .where((s) => s.bounds.overlaps(clamped))
        .toList();
    for (final s in strokes.where((st) => st.isHighlighter)) {
      _paintInkStroke(canvas, s, theme: theme);
    }
    for (final s in strokes.where((st) => !st.isHighlighter)) {
      _paintInkStroke(canvas, s, theme: theme);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(outW, outH);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    return byteData!.buffer.asUint8List();
  }

  bool _acceptsDrawingPointer(PointerEvent e) {
    if (!widget.stylusOnly) return true;
    return e.kind == PointerDeviceKind.stylus ||
        e.kind == PointerDeviceKind.invertedStylus ||
        e.kind == PointerDeviceKind.mouse;
  }

  bool _isNearRulerCenter(Offset p) {
    if (!widget.ruler.visible) return false;
    final cosA = math.cos(-widget.ruler.angleRadians);
    final sinA = math.sin(-widget.ruler.angleRadians);
    final dx = p.dx - widget.ruler.center.dx;
    final dy = p.dy - widget.ruler.center.dy;
    final lx = dx * cosA - dy * sinA;
    final ly = dx * sinA + dy * cosA;
    return lx.abs() <= widget.ruler.length * 0.5 &&
        ly.abs() <= widget.ruler.thickness * 0.45;
  }

  void _onPointerDown(PointerDownEvent e) {
    _activePointerCount++;
    if (_activePointerCount > 1) {
      // Multi-touch gesture (two-finger pinch-zoom / pan) cancels active single-finger drawing cleanly
      _cancelActiveGesture();
      return;
    }

    final pos = e.localPosition;

    // Audio playback tap-to-seek when audio track is loaded & user taps with finger or non-ink tap
    if (widget.isAudioPlaying ||
        (widget.page.audioDurationMs > 0 &&
            widget.stylusOnly &&
            e.kind == PointerDeviceKind.touch)) {
      final ts = findStrokeAudioTimestampAt(
        index: _spatialIndex,
        tapPoint: pos,
        tolerance: 28.0,
      );
      if (ts != null) {
        HapticFeedback.selectionClick();
        widget.onAudioTapSeek(ts);
        return;
      }
    }

    // Check if user grabbed an editable control point of a recently snapped STEM auto-shape
    if (_editingAutoShape != null) {
      final cps = _editingAutoShape!.controlPoints;
      var hitIdx = -1;
      var bestDist = 20.0;
      for (var i = 0; i < cps.length; i++) {
        final d = (cps[i] - pos).distance;
        if (d <= bestDist) {
          bestDist = d;
          hitIdx = i;
        }
      }
      if (hitIdx >= 0) {
        _draggingControlPointIndex = hitIdx;
        _drawingPointerId = e.pointer;
        HapticFeedback.selectionClick();
        return;
      } else {
        // User tapped elsewhere -> finalize the auto-shape cleanly and continue handling the new action
        _commitEditingAutoShape();
      }
    }

    // Dragging the ruler overlay directly
    if (widget.ruler.visible && _isNearRulerCenter(pos)) {
      _draggingRuler = true;
      _drawingPointerId = e.pointer;
      return;
    }

    if (!_acceptsDrawingPointer(e)) return;
    _drawingPointerId = e.pointer;

    // Eyedropper samples ink color from nearest stroke
    if (widget.toolMode == CanvasToolMode.eyedropper) {
      final hits = _spatialIndex.queryPoint(pos, 22.0);
      if (hits.isNotEmpty) {
        HapticFeedback.selectionClick();
        widget.onEyedropColor(hits.last.color);
      }
      return;
    }

    // Object creation modes
    if (widget.toolMode == CanvasToolMode.textBox) {
      widget.onTapCreateObject(pos, CanvasObjectType.text);
      return;
    }
    if (widget.toolMode == CanvasToolMode.latexBox) {
      widget.onTapCreateObject(pos, CanvasObjectType.latex);
      return;
    }
    if (widget.toolMode == CanvasToolMode.imageInsert) {
      widget.onTapCreateObject(pos, CanvasObjectType.image);
      return;
    }

    // Laser pointer ephemeral trail
    if (widget.toolMode == CanvasToolMode.laser) {
      _addLaserPoint(pos);
      return;
    }

    // Batched Erasers (accumulate across entire drag and commit ONCE on PointerUp)
    if (widget.toolMode == CanvasToolMode.eraserVector ||
        widget.toolMode == CanvasToolMode.eraserPartial) {
      _beginBatchedErase();
      if (widget.toolMode == CanvasToolMode.eraserVector) {
        _stepVectorEraseAt(pos);
      } else {
        _stepPartialEraseAt(pos);
      }
      return;
    }

    // Lasso selection or dragging existing selection
    if (widget.toolMode == CanvasToolMode.lassoFreehand ||
        widget.toolMode == CanvasToolMode.lassoRect) {
      final selBox = widget.selectionBbox;
      if (selBox != null &&
          !selBox.isEmpty &&
          selBox.inflate(10).contains(pos)) {
        _draggingSelection = true;
        _selectionDragAccum = Offset.zero;
        _lastStylusPos = pos;
        return;
      }
      _lassoPoly
        ..clear()
        ..add(pos);
      _lassoRectStart = pos;
      _lassoRectEnd = pos;
      setState(() {});
      return;
    }

    // Ink tools (fountainPen, technicalPen, brush, highlighter)
    final snappedPos = widget.ruler.snapPointIfNearEdge(pos);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _lastPointMs = nowMs;
    _lastStylusPos = snappedPos;
    final pressure = _extractPressure(e);
    final tilt = e.tilt;
    final toolKind = _inkToolKindForMode(widget.toolMode);
    final opacity = toolKind == InkToolKind.highlighter ? 0.34 : 1.0;

    final firstPt = InkPoint(
      x: snappedPos.dx,
      y: snappedPos.dy,
      pressure: pressure,
      tilt: tilt,
      timestampMs: 0,
      audioOffsetMs: widget.isRecordingAudio ? widget.recordingElapsedMs : null,
    );

    setState(() {
      _snappedMatch = null;
      _activeStroke = InkStroke(
        id: _nextId('st'),
        tool: toolKind,
        colorArgb: widget.inkColor.toARGB32(),
        baseWidth: widget.strokeWidth,
        opacity: opacity,
        isStraightLine:
            toolKind == InkToolKind.highlighter && widget.highlighterStraightLine,
        audioStartMs: widget.isRecordingAudio ? widget.recordingElapsedMs : null,
        points: [firstPt],
      );
    });
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (_drawingPointerId != e.pointer || _activePointerCount > 1) return;
    final pos = e.localPosition;

    if (_draggingControlPointIndex != null && _editingAutoShape != null) {
      setState(() {
        _editingAutoShape = rebuildAutoShapeFromControlPoints(
          _editingAutoShape!,
          _draggingControlPointIndex!,
          pos,
        );
      });
      return;
    }

    if (_draggingRuler) {
      widget.onRulerChanged(
        widget.ruler.copyWith(center: widget.ruler.center + e.delta),
      );
      return;
    }

    if (widget.toolMode == CanvasToolMode.laser) {
      _addLaserPoint(pos);
      return;
    }
    if (_isErasingDrag && widget.toolMode == CanvasToolMode.eraserVector) {
      _stepVectorEraseAt(pos);
      return;
    }
    if (_isErasingDrag && widget.toolMode == CanvasToolMode.eraserPartial) {
      _stepPartialEraseAt(pos);
      return;
    }

    if (widget.toolMode == CanvasToolMode.lassoFreehand ||
        widget.toolMode == CanvasToolMode.lassoRect) {
      if (_draggingSelection) {
        _selectionDragAccum += e.delta;
        setState(() {});
        return;
      }
      if (widget.toolMode == CanvasToolMode.lassoFreehand) {
        if (_lassoPoly.isEmpty || (_lassoPoly.last - pos).distance > 3.0) {
          _lassoPoly.add(pos);
        }
      } else {
        _lassoRectEnd = pos;
      }
      setState(() {});
      return;
    }

    final active = _activeStroke;
    if (active == null) return;

    final snappedPos = widget.ruler.snapPointIfNearEdge(pos);
    final prev = _lastStylusPos ?? snappedPos;
    final dist = (snappedPos - prev).distance;
    if (dist < 1.2) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final dt = math.max(1, nowMs - _lastPointMs);
    final velocity = dist / dt;
    _lastPointMs = nowMs;
    _lastStylusPos = snappedPos;

    // Velocity-modulated pressure smoothing for fountain pen feel
    final rawP = _extractPressure(e);
    final effP = active.tool == InkToolKind.technicalPen
        ? 1.0
        : (rawP * (1.08 - velocity * 0.08).clamp(0.75, 1.12)).clamp(0.35, 1.85);

    final pt = InkPoint(
      x: snappedPos.dx,
      y: snappedPos.dy,
      pressure: effP,
      tilt: e.tilt,
      timestampMs: active.points.length * 8,
      audioOffsetMs: widget.isRecordingAudio ? widget.recordingElapsedMs : null,
    );

    final nextPoints = active.isStraightLine
        ? [active.points.first, pt]
        : [...active.points, pt];

    setState(() {
      _snappedMatch = null;
      _activeStroke = active.copyWith(points: nextPoints);
    });

    // Reset Hold-to-Snap (~450 ms) timer when pen is moving
    _holdToSnapTimer?.cancel();
    if (active.tool != InkToolKind.highlighter && !widget.ruler.visible) {
      _holdToSnapTimer = Timer(const Duration(milliseconds: 450), () {
        final st = _activeStroke;
        if (!mounted || st == null) return;
        final match = recognizeHoldToSnapShape(
          st,
          nextId: () => _nextId('shape'),
        );
        if (match != null) {
          HapticFeedback.mediumImpact();
          setState(() {
            _snappedMatch = match;
          });
        }
      });
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    _activePointerCount = math.max(0, _activePointerCount - 1);
    if (_drawingPointerId != e.pointer) return;
    _drawingPointerId = null;
    _holdToSnapTimer?.cancel();

    if (_draggingControlPointIndex != null) {
      _draggingControlPointIndex = null;
      return;
    }

    if (_draggingRuler) {
      _draggingRuler = false;
      return;
    }

    if (_isErasingDrag) {
      _finishBatchedErase();
      return;
    }

    if (widget.toolMode == CanvasToolMode.lassoFreehand ||
        widget.toolMode == CanvasToolMode.lassoRect) {
      if (_draggingSelection) {
        final delta = _selectionDragAccum;
        _draggingSelection = false;
        _selectionDragAccum = Offset.zero;
        if (delta.distance > 1.5) {
          widget.onLassoDragged(delta);
        }
        setState(() {});
        return;
      }

      LassoSelectionResult result;
      if (widget.toolMode == CanvasToolMode.lassoRect &&
          _lassoRectStart != null &&
          _lassoRectEnd != null) {
        result = computeLassoSelection(
          strokes: widget.page.strokes,
          objects: widget.page.objects,
          rect: Rect.fromPoints(_lassoRectStart!, _lassoRectEnd!),
        );
      } else {
        result = computeLassoSelection(
          strokes: widget.page.strokes,
          objects: widget.page.objects,
          polygon: List<Offset>.from(_lassoPoly),
        );
      }
      _lassoPoly.clear();
      _lassoRectStart = null;
      _lassoRectEnd = null;
      widget.onLassoSelected(result);
      setState(() {});
      return;
    }

    final snapped = _snappedMatch;
    final active = _activeStroke;
    setState(() {
      _activeStroke = null;
      _snappedMatch = null;
      if (snapped != null && snapped.strokes.isNotEmpty) {
        // Keep snapped auto-shape editable via its control points until user taps/draws elsewhere
        _editingAutoShape = snapped;
      }
    });

    if (snapped == null && active != null && active.points.isNotEmpty) {
      widget.onStrokeCommitted(active);
    }
  }

  void _onPointerCancel(PointerCancelEvent e) {
    _activePointerCount = math.max(0, _activePointerCount - 1);
    if (_drawingPointerId == e.pointer) {
      _cancelActiveGesture();
    }
  }

  void _cancelActiveGesture() {
    _drawingPointerId = null;
    _draggingRuler = false;
    _draggingControlPointIndex = null;
    _draggingSelection = false;
    _selectionDragAccum = Offset.zero;
    _holdToSnapTimer?.cancel();
    _lassoPoly.clear();
    _lassoRectStart = null;
    _lassoRectEnd = null;
    if (_isErasingDrag) {
      _isErasingDrag = false;
      _eraserWorkingStrokes = null;
      _eraserOrigIds.clear();
      _eraserTouchedOrigIds.clear();
      _invalidateCommittedCache();
    }
    if (_activeStroke != null || _snappedMatch != null) {
      setState(() {
        _activeStroke = null;
        _snappedMatch = null;
      });
    } else if (mounted) {
      setState(() {});
    }
  }

  void _beginBatchedErase() {
    _isErasingDrag = true;
    _eraserWorkingStrokes = List<InkStroke>.from(widget.page.strokes);
    _eraserWorkingIndex.rebuild(_eraserWorkingStrokes!);
    _eraserOrigIds
      ..clear()
      ..addAll(widget.page.strokes.map((s) => s.id));
    _eraserTouchedOrigIds.clear();
  }

  void _stepVectorEraseAt(Offset pos) {
    final working = _eraserWorkingStrokes;
    if (working == null) return;
    final hits = vectorEraseHitIds(
      index: _eraserWorkingIndex,
      center: pos,
      radius: math.max(12.0, widget.strokeWidth * 3.0),
      highlighterOnly: widget.eraserHighlighterOnly,
    );
    if (hits.isEmpty) return;
    for (final id in hits) {
      if (_eraserOrigIds.contains(id)) _eraserTouchedOrigIds.add(id);
    }
    working.removeWhere((s) => hits.contains(s.id));
    _eraserWorkingIndex.rebuild(working);
    _invalidateCommittedCache();
    setState(() {});
  }

  void _stepPartialEraseAt(Offset pos) {
    final working = _eraserWorkingStrokes;
    if (working == null) return;
    final outcome = partialEraseStrokes(
      index: _eraserWorkingIndex,
      center: pos,
      radius: math.max(10.0, widget.strokeWidth * 2.5),
      nextId: () => _nextId('sub'),
      highlighterOnly: widget.eraserHighlighterOnly,
    );
    if (!outcome.hasChanges) return;
    final rmSet = outcome.removedStrokeIds.toSet();
    for (final id in rmSet) {
      if (_eraserOrigIds.contains(id)) _eraserTouchedOrigIds.add(id);
    }
    working
      ..removeWhere((s) => rmSet.contains(s.id))
      ..addAll(outcome.addedStrokes);
    _eraserWorkingIndex.rebuild(working);
    _invalidateCommittedCache();
    setState(() {});
  }

  void _finishBatchedErase() {
    final working = _eraserWorkingStrokes;
    final touched = Set<String>.from(_eraserTouchedOrigIds);
    final origIds = Set<String>.from(_eraserOrigIds);
    _isErasingDrag = false;
    _eraserWorkingStrokes = null;
    _eraserOrigIds.clear();
    _eraserTouchedOrigIds.clear();

    if (working == null || touched.isEmpty) {
      _invalidateCommittedCache();
      setState(() {});
      return;
    }

    final survivingNew =
        working.where((s) => !origIds.contains(s.id)).toList();
    if (widget.toolMode == CanvasToolMode.eraserVector && survivingNew.isEmpty) {
      widget.onVectorErase(touched);
    } else {
      widget.onPartialErase(
        PartialEraseOutcome(
          removedStrokeIds: touched.toList(),
          addedStrokes: survivingNew,
        ),
      );
    }
  }

  void _addLaserPoint(Offset pos) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _laserTrail.add(LaserTrailPoint(offset: pos, createdMs: nowMs));
    _laserFadeTimer ??= Timer.periodic(const Duration(milliseconds: 33), (_) {
      final cut = DateTime.now().millisecondsSinceEpoch - 1500;
      _laserTrail.removeWhere((p) => p.createdMs < cut);
      if (_laserTrail.isEmpty) {
        _laserFadeTimer?.cancel();
        _laserFadeTimer = null;
      }
      if (mounted) setState(() {});
    });
    setState(() {});
  }

  double _extractPressure(PointerEvent e) {
    if (e.kind == PointerDeviceKind.stylus && e.pressureMax > 0) {
      return (e.pressure / e.pressureMax).clamp(0.35, 1.85);
    }
    return 1.0;
  }

  InkToolKind _inkToolKindForMode(CanvasToolMode m) {
    return switch (m) {
      CanvasToolMode.technicalPen => InkToolKind.technicalPen,
      CanvasToolMode.brush => InkToolKind.brush,
      CanvasToolMode.highlighter => InkToolKind.highlighter,
      _ => InkToolKind.fountainPen,
    };
  }

  ui.Picture _getOrBuildCommittedPicture(KandlyTheme k) {
    if (_committedPicture != null && _committedIsDark == k.isDark) {
      return _committedPicture!;
    }
    _committedPicture?.dispose();
    _committedPicture = null;
    _committedIsDark = k.isDark;
    _committedCacheKey++;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final size = Size(widget.page.width, widget.page.height);

    // 1. Paper surface or sharp PDF background
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = k.surfaceRaised,
    );
    if (_pdfBgImage != null) {
      final src = Rect.fromLTWH(
        0,
        0,
        _pdfBgImage!.width.toDouble(),
        _pdfBgImage!.height.toDouble(),
      );
      canvas.drawImageRect(
        _pdfBgImage!,
        src,
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.high,
      );
    } else {
      _paintPaperTemplate(canvas, size, widget.page.template, k);
    }

    final strokesToDraw = _eraserWorkingStrokes ?? widget.page.strokes;

    // 2. Highlighters ALWAYS beneath ink (BlendMode.multiply on paper, translucent screen on dark)
    for (final s in strokesToDraw.where((st) => st.isHighlighter)) {
      _paintInkStroke(
        canvas,
        s,
        theme: k,
        audioPlaybackMs: widget.audioPlaybackMs,
      );
    }

    // 3. Committed pen/brush/auto-shape strokes
    for (final s in strokesToDraw.where((st) => !st.isHighlighter)) {
      _paintInkStroke(
        canvas,
        s,
        theme: k,
        audioPlaybackMs: widget.audioPlaybackMs,
      );
    }

    _committedPicture = recorder.endRecording();
    return _committedPicture!;
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final pageW = widget.page.width;
    final pageH = widget.page.height;
    final committedPic = _getOrBuildCommittedPicture(k);

    return Container(
      width: pageW,
      height: pageH,
      decoration: BoxDecoration(
        color: k.surfaceRaised,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: k.borderSubtle, width: 1),
        boxShadow: k.elevationCard,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: _onPointerCancel,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // LAYER 1: Committed cached picture (zero per-frame stroke rebuilds!)
              RepaintBoundary(
                child: CustomPaint(
                  size: Size(pageW, pageH),
                  painter: _CommittedPicturePainter(
                    picture: committedPic,
                    cacheKey: _committedCacheKey,
                  ),
                ),
              ),

              // LAYER 2: Rich Canvas Objects (Text, LaTeX, Images, SVGs, Socratic marginal notes)
              for (final obj in widget.page.objects)
                _CanvasObjectOverlay(
                  key: ValueKey(obj.id),
                  object: obj,
                  pageWidth: pageW,
                  pageHeight: pageH,
                  isSelected: widget.selectedObjectIds.contains(obj.id),
                  onUpdate: widget.onUpdateObject,
                  onEdit: () => widget.onEditObject(obj),
                  onDelete: () => widget.onDeleteObject(obj),
                ),

              // LAYER 3: Isolated 120 Hz Active Stroke / Laser / Lasso / Ruler / Focus Highlight
              RepaintBoundary(
                child: CustomPaint(
                  size: Size(pageW, pageH),
                  painter: _ActiveOverlayPainter(
                    theme: k,
                    activeStroke: _activeStroke,
                    snappedPreviewStrokes:
                        _snappedMatch?.strokes ?? _editingAutoShape?.strokes,
                    snappedControlPoints:
                        _snappedMatch?.controlPoints ??
                        _editingAutoShape?.controlPoints ??
                        const [],
                    snappedLabel: _snappedMatch?.label ?? _editingAutoShape?.label,
                    laserTrail: _laserTrail,
                    lassoPoly: _lassoPoly,
                    lassoRect:
                        _lassoRectStart != null && _lassoRectEnd != null
                            ? Rect.fromPoints(_lassoRectStart!, _lassoRectEnd!)
                            : null,
                    selectionBbox: widget.selectionBbox?.shift(_selectionDragAccum),
                    highlightBbox: widget.highlightBbox,
                    ruler: widget.ruler,
                  ),
                ),
              ),

              // LAYER 4: Outer Margin Bidirectional FSRS Mastery Indicators
              for (final anc in widget.anchors)
                _FsrsMarginPin(
                  anchor: anc,
                  pageHeight: pageH,
                  onTap: () => widget.onAnchorTapped(anc),
                ),

              // Page footer watermark (discreet page number + bookmark icon)
              Positioned(
                right: 16,
                bottom: 10,
                child: IgnorePointer(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.page.isBookmarked) ...[
                        Icon(
                          CupertinoIcons.bookmark_fill,
                          size: 13,
                          color: k.accent,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        'Pág. ${widget.page.pageIndex + 1}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: k.inkMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _paintPaperTemplate(
  Canvas canvas,
  Size size,
  PaperTemplate template,
  KandlyTheme k,
) {
  final lineColor = k.borderSubtle.withValues(alpha: k.isDark ? 0.16 : 0.14);
  final paint = Paint()
    ..color = lineColor
    ..strokeWidth = 0.8;

  switch (template) {
    case PaperTemplate.blank:
      return;
    case PaperTemplate.gridFine:
    case PaperTemplate.gridMedium:
      final step = template == PaperTemplate.gridFine ? 20.0 : 32.0;
      for (double x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (double y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
      return;
    case PaperTemplate.dotGrid:
      const step = 26.0;
      final dotPaint = Paint()
        ..color = lineColor
        ..style = PaintingStyle.fill;
      for (double y = step; y < size.height; y += step) {
        for (double x = step; x < size.width; x += step) {
          canvas.drawCircle(Offset(x, y), 1.15, dotPaint);
        }
      }
      return;
    case PaperTemplate.ruled:
      for (double y = 84.0; y < size.height - 42.0; y += 30.0) {
        canvas.drawLine(Offset(44, y), Offset(size.width - 44, y), paint);
      }
      return;
    case PaperTemplate.cornell:
      final rulePaint = Paint()
        ..color = k.accent.withValues(alpha: 0.45)
        ..strokeWidth = 1.2;
      final cueX = size.width * 0.28;
      const headerY = 92.0;
      final summaryY = size.height - 148.0;
      canvas.drawLine(Offset(0, headerY), Offset(size.width, headerY), rulePaint);
      canvas.drawLine(Offset(cueX, headerY), Offset(cueX, summaryY), rulePaint);
      canvas.drawLine(
        Offset(0, summaryY),
        Offset(size.width, summaryY),
        rulePaint,
      );
      for (double y = headerY + 30.0; y < summaryY - 8.0; y += 30.0) {
        canvas.drawLine(Offset(cueX + 14, y), Offset(size.width - 28, y), paint);
      }
      return;
    case PaperTemplate.axes:
      const step = 28.0;
      for (double x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (double y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
      final axisPaint = Paint()
        ..color = k.secondary.withValues(alpha: 0.72)
        ..strokeWidth = 1.6;
      final cx = size.width * 0.5;
      final cy = size.height * 0.5;
      canvas.drawLine(Offset(44, cy), Offset(size.width - 44, cy), axisPaint);
      canvas.drawLine(Offset(cx, 44), Offset(cx, size.height - 44), axisPaint);
      return;
  }
}

void _paintInkStroke(
  Canvas canvas,
  InkStroke stroke, {
  required KandlyTheme theme,
  int? audioPlaybackMs,
}) {
  final pts = stroke.points;
  if (pts.isEmpty) return;
  final isDark = theme.isDark;

  final isAudioActive =
      audioPlaybackMs != null &&
      stroke.audioStartMs != null &&
      (audioPlaybackMs - stroke.audioStartMs!).abs() <= 2200;

  var baseColor = stroke.color;
  // Auto-adapt pure dark ink to cream ink in Dark Mode for seamless reading
  if (isDark && !stroke.isHighlighter && baseColor.computeLuminance() < 0.08) {
    baseColor = theme.inkPrimary;
  }
  if (isAudioActive) {
    baseColor = Color.lerp(baseColor, theme.accent, 0.72)!;
  }

  final paint = Paint()
    ..color = stroke.isHighlighter
        ? baseColor.withValues(alpha: stroke.opacity.clamp(0.16, 0.42))
        : baseColor.withValues(alpha: stroke.opacity.clamp(0.1, 1.0))
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke
    ..blendMode = stroke.isHighlighter
        ? (isDark ? BlendMode.screen : BlendMode.multiply)
        : BlendMode.srcOver;

  if (pts.length == 1) {
    final p = pts.first;
    final w = computeEffectiveStrokeWidth(
      tool: stroke.tool,
      baseWidth: stroke.baseWidth,
      pressure: p.pressure,
      tiltRadians: p.tilt,
    );
    canvas.drawCircle(
      p.offset,
      w * 0.5,
      paint..style = PaintingStyle.fill,
    );
    return;
  }

  if (pts.length == 2 || stroke.isStraightLine) {
    paint.strokeWidth = computeEffectiveStrokeWidth(
      tool: stroke.tool,
      baseWidth: stroke.baseWidth,
      pressure: (pts.first.pressure + pts.last.pressure) * 0.5,
      tiltRadians: pts.first.tilt,
    );
    canvas.drawLine(pts.first.offset, pts.last.offset, paint);
    return;
  }

  // Uniform-width tools (highlighter, technicalPen, autoShape) MUST draw as ONE combined Path
  // so translucent highlighters never suffer overlapping round-cap dots at every vertex.
  if (stroke.isHighlighter ||
      stroke.tool == InkToolKind.technicalPen ||
      stroke.tool == InkToolKind.autoShape) {
    final path = Path()..moveTo(pts.first.x, pts.first.y);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[0] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[pts.length - 1];

      final c1x = p1.x + (p2.x - p0.x) / 6.0;
      final c1y = p1.y + (p2.y - p0.y) / 6.0;
      final c2x = p2.x - (p3.x - p1.x) / 6.0;
      final c2y = p2.y - (p3.y - p1.y) / 6.0;
      path.cubicTo(c1x, c1y, c2x, c2y, p2.x, p2.y);
    }
    paint.strokeWidth = computeEffectiveStrokeWidth(
      tool: stroke.tool,
      baseWidth: stroke.baseWidth,
      pressure: 1.0,
    );
    canvas.drawPath(path, paint);
    return;
  }

  // Variable-pressure Catmull-Rom spline converted segment-by-segment into cubic Beziers
  for (var i = 0; i < pts.length - 1; i++) {
    final p0 = i == 0 ? pts[0] : pts[i - 1];
    final p1 = pts[i];
    final p2 = pts[i + 1];
    final p3 = i + 2 < pts.length ? pts[i + 2] : pts[pts.length - 1];

    final c1x = p1.x + (p2.x - p0.x) / 6.0;
    final c1y = p1.y + (p2.y - p0.y) / 6.0;
    final c2x = p2.x - (p3.x - p1.x) / 6.0;
    final c2y = p2.y - (p3.y - p1.y) / 6.0;

    final path = Path()
      ..moveTo(p1.x, p1.y)
      ..cubicTo(c1x, c1y, c2x, c2y, p2.x, p2.y);

    paint.strokeWidth = computeEffectiveStrokeWidth(
      tool: stroke.tool,
      baseWidth: stroke.baseWidth,
      pressure: (p1.pressure + p2.pressure) * 0.5,
      tiltRadians: (p1.tilt + p2.tilt) * 0.5,
    );
    canvas.drawPath(path, paint);
  }
}

class _CommittedPicturePainter extends CustomPainter {
  _CommittedPicturePainter({required this.picture, required this.cacheKey});

  final ui.Picture picture;
  final int cacheKey;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPicture(picture);
  }

  @override
  bool shouldRepaint(covariant _CommittedPicturePainter oldDelegate) =>
      oldDelegate.cacheKey != cacheKey;
}

class _ActiveOverlayPainter extends CustomPainter {
  _ActiveOverlayPainter({
    required this.theme,
    required this.activeStroke,
    required this.snappedPreviewStrokes,
    required this.snappedControlPoints,
    required this.snappedLabel,
    required this.laserTrail,
    required this.lassoPoly,
    required this.lassoRect,
    required this.selectionBbox,
    required this.highlightBbox,
    required this.ruler,
  });

  final KandlyTheme theme;
  final InkStroke? activeStroke;
  final List<InkStroke>? snappedPreviewStrokes;
  final List<Offset> snappedControlPoints;
  final String? snappedLabel;
  final List<LaserTrailPoint> laserTrail;
  final List<Offset> lassoPoly;
  final Rect? lassoRect;
  final Rect? selectionBbox;
  final AnchorBBox? highlightBbox;
  final RulerOverlayState ruler;

  @override
  void paint(Canvas canvas, Size size) {
    final accentColor = theme.accent;
    // 1. Focus highlight from "Abrir en mi cuaderno" or Semantic Search
    if (highlightBbox != null) {
      final r = highlightBbox!.toRect().inflate(8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(10)),
        Paint()..color = accentColor.withValues(alpha: 0.14),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(10)),
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // 2. Active stroke OR Hold-to-Snap auto-shape preview / editable control points
    if (snappedPreviewStrokes != null && snappedPreviewStrokes!.isNotEmpty) {
      for (final st in snappedPreviewStrokes!) {
        _paintInkStroke(canvas, st, theme: theme);
      }
      for (final cp in snappedControlPoints) {
        canvas.drawCircle(cp, 6.5, Paint()..color = accentColor);
        canvas.drawCircle(
          cp,
          6.5,
          Paint()
            ..color = theme.surfaceRaised
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
    } else if (activeStroke != null) {
      _paintInkStroke(canvas, activeStroke!, theme: theme);
    }

    // 3. Ephemeral glowing laser pointer trail (~1.5 s fade)
    if (laserTrail.length >= 2) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      for (var i = 0; i < laserTrail.length - 1; i++) {
        final a = laserTrail[i];
        final b = laserTrail[i + 1];
        final age = (nowMs - b.createdMs).clamp(0, 1500);
        final alpha = (1.0 - age / 1500.0).clamp(0.0, 1.0);
        if (alpha <= 0.02) continue;
        canvas.drawLine(
          a.offset,
          b.offset,
          Paint()
            ..color = accentColor.withValues(alpha: alpha * 0.4)
            ..strokeWidth = 10.0 * alpha + 2.0
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          a.offset,
          b.offset,
          Paint()
            ..color = theme.danger.withValues(alpha: alpha)
            ..strokeWidth = 3.5 * alpha + 1.0
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // 4. Active Lasso polygon / rectangle marquee
    if (lassoRect != null) {
      canvas.drawRect(
        lassoRect!,
        Paint()..color = accentColor.withValues(alpha: 0.08),
      );
      canvas.drawRect(
        lassoRect!,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    } else if (lassoPoly.length >= 2) {
      final p = Path()..moveTo(lassoPoly.first.dx, lassoPoly.first.dy);
      for (var i = 1; i < lassoPoly.length; i++) {
        p.lineTo(lassoPoly[i].dx, lassoPoly[i].dy);
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    }

    // 5. Current Lasso selection bounding box
    if (selectionBbox != null && !selectionBbox!.isEmpty) {
      final rr = RRect.fromRectAndRadius(
        selectionBbox!.inflate(6),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        rr,
        Paint()..color = accentColor.withValues(alpha: 0.07),
      );
      canvas.drawRRect(
        rr,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // 6. Interactive Ruler & Protractor Overlay
    if (ruler.visible) {
      canvas.save();
      canvas.translate(ruler.center.dx, ruler.center.dy);
      canvas.rotate(ruler.angleRadians);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: ruler.length,
        height: ruler.thickness,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()..color = theme.surfaceGlass,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()
          ..color = theme.borderStrong
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      final tickPaint = Paint()
        ..color = theme.inkSecondary.withValues(alpha: 0.7)
        ..strokeWidth = 1.0;
      for (double x = -ruler.length * 0.5 + 12;
          x <= ruler.length * 0.5 - 12;
          x += 10) {
        final isMajor = ((x + ruler.length * 0.5).round() % 50) < 10;
        final len = isMajor ? 14.0 : 8.0;
        canvas.drawLine(
          Offset(x, -ruler.thickness * 0.5),
          Offset(x, -ruler.thickness * 0.5 + len),
          tickPaint,
        );
      }
      // Degree indicator text at center
      final tp = TextPainter(
        text: TextSpan(
          text: '${ruler.angleDegrees.toStringAsFixed(0)}°',
          style: TextStyle(
            color: accentColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width * 0.5, -tp.height * 0.5 + 4));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ActiveOverlayPainter oldDelegate) => true;
}

class _CanvasObjectOverlay extends StatefulWidget {
  const _CanvasObjectOverlay({
    super.key,
    required this.object,
    required this.pageWidth,
    required this.pageHeight,
    required this.isSelected,
    required this.onUpdate,
    required this.onEdit,
    required this.onDelete,
  });

  final CanvasObject object;
  final double pageWidth;
  final double pageHeight;
  final bool isSelected;
  final ValueChanged<CanvasObject> onUpdate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_CanvasObjectOverlay> createState() => _CanvasObjectOverlayState();
}

class _CanvasObjectOverlayState extends State<_CanvasObjectOverlay> {
  Offset _dragDelta = Offset.zero;
  Offset _resizeDelta = Offset.zero;
  String? _cachedImageB64;
  Uint8List? _cachedImageBytes;

  @override
  void initState() {
    super.initState();
    _syncImageBytesIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _CanvasObjectOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.object != widget.object) {
      _dragDelta = Offset.zero;
      _resizeDelta = Offset.zero;
      _syncImageBytesIfNeeded();
    }
  }

  void _syncImageBytesIfNeeded() {
    if (widget.object.objectType != CanvasObjectType.image) {
      _cachedImageB64 = null;
      _cachedImageBytes = null;
      return;
    }
    final raw = widget.object.data['image_base64']?.toString() ?? '';
    if (raw == _cachedImageB64) return;
    _cachedImageB64 = raw;
    if (raw.isEmpty) {
      _cachedImageBytes = null;
      return;
    }
    try {
      _cachedImageBytes = base64Decode(raw);
    } catch (_) {
      _cachedImageBytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final object = widget.object;
    final isSelected = widget.isSelected;
    final maxW = math.max(60.0, widget.pageWidth - 16.0);
    final maxH = math.max(36.0, widget.pageHeight - 16.0);
    final width = (object.width + _resizeDelta.dx).clamp(60.0, maxW);
    final height = (object.height + _resizeDelta.dy).clamp(36.0, maxH);
    final maxLeft = math.max(0.0, widget.pageWidth - width);
    final maxTop = math.max(0.0, widget.pageHeight - height);
    final left = (object.x + _dragDelta.dx).clamp(0.0, maxLeft);
    final top = (object.y + _dragDelta.dy).clamp(0.0, maxTop);

    Widget inner;
    switch (object.objectType) {
      case CanvasObjectType.latex:
        final eq = object.data['latex']?.toString() ?? r'E = mc^2';
        inner = Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: k.surfaceRaised.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? k.accent : k.borderSubtle,
              width: isSelected ? 1.6 : 1.0,
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Math.tex(
              expandStudyMacros(eq),
              textStyle: textTheme.bodyLarge?.copyWith(color: k.inkPrimary),
              onErrorFallback: (_) => Text(eq, style: textTheme.bodyMedium),
            ),
          ),
        );
        break;
      case CanvasObjectType.svgGraphic:
        final svgStr = object.data['svg_content']?.toString() ?? '';
        inner = Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: k.surfaceRaised,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? k.accent : k.borderSubtle,
              width: isSelected ? 1.6 : 1.0,
            ),
          ),
          child: svgStr.isNotEmpty
              ? SvgPicture.string(svgStr, fit: BoxFit.contain)
              : Center(
                  child: Icon(
                    CupertinoIcons.graph_square,
                    color: k.inkMuted,
                    size: 32,
                  ),
                ),
        );
        break;
      case CanvasObjectType.image:
        final imgBytes = _cachedImageBytes;
        final cropInset = ((object.data['crop_inset'] as num?)?.toDouble() ?? 0.0)
            .clamp(0.0, 48.0);
        inner = Container(
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? k.accent : k.borderSubtle,
              width: isSelected ? 1.6 : 1.0,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: imgBytes != null
                ? ClipRect(
                    child: LayoutBuilder(
                      builder: (_, constraints) {
                        final boxW = constraints.maxWidth.isFinite
                            ? constraints.maxWidth
                            : width;
                        final boxH = constraints.maxHeight.isFinite
                            ? constraints.maxHeight
                            : height;
                        final expandedW = boxW + cropInset * 2.0;
                        final expandedH = boxH + cropInset * 2.0;
                        return OverflowBox(
                          alignment: Alignment.center,
                          minWidth: expandedW,
                          maxWidth: expandedW,
                          minHeight: expandedH,
                          maxHeight: expandedH,
                          child: Image.memory(
                            imgBytes,
                            width: expandedW,
                            height: expandedH,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          ),
                        );
                      },
                    ),
                  )
                : Center(
                    child: Icon(CupertinoIcons.photo, color: k.inkMuted),
                  ),
          ),
        );
        break;
      case CanvasObjectType.socraticNote:
        final note = object.data['marginal_note']?.toString() ?? '';
        final q = object.data['socratic_question']?.toString() ?? '';
        inner = Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: k.accentSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: k.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(CupertinoIcons.sparkles, size: 14, color: k.accentInk),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Nota socrática',
                      style: textTheme.labelSmall?.copyWith(
                        color: k.accentInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onDelete,
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 15,
                      color: k.inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                note,
                style: textTheme.bodySmall?.copyWith(color: k.inkPrimary),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
              if (q.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  q,
                  style: textTheme.labelSmall?.copyWith(
                    color: k.accentInk,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        );
        break;
      default:
        final txt = object.data['text']?.toString() ?? 'Nota';
        inner = Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: k.surfaceRaised.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? k.accent : k.borderSubtle,
              width: isSelected ? 1.5 : 0.8,
            ),
          ),
          child: Text(
            txt,
            style: textTheme.bodyMedium?.copyWith(color: k.inkPrimary),
          ),
        );
    }

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: Transform.rotate(
        angle: object.rotation,
        child: GestureDetector(
          onDoubleTap: widget.onEdit,
          onPanUpdate: (details) {
            setState(() => _dragDelta += details.delta);
          },
          onPanEnd: (_) {
            if (_dragDelta.distance > 1.0) {
              widget.onUpdate(object.copyWith(x: left, y: top));
            }
            setState(() => _dragDelta = Offset.zero);
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: inner),
              if (isSelected)
                Positioned(
                  right: -10,
                  bottom: -10,
                  child: GestureDetector(
                    onPanUpdate: (d) {
                      setState(() => _resizeDelta += d.delta);
                    },
                    onPanEnd: (_) {
                      if (_resizeDelta.distance > 1.0) {
                        widget.onUpdate(
                          object.copyWith(width: width, height: height),
                        );
                      }
                      setState(() => _resizeDelta = Offset.zero);
                    },
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: k.accentCta,
                        shape: BoxShape.circle,
                        border: Border.all(color: k.surfaceRaised, width: 2),
                      ),
                      child: Icon(
                        CupertinoIcons.arrow_up_left_arrow_down_right,
                        size: 12,
                        color: k.onAccent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FsrsMarginPin extends StatelessWidget {
  const _FsrsMarginPin({
    required this.anchor,
    required this.pageHeight,
    required this.onTap,
  });

  final PageAnchorMarker anchor;
  final double pageHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final maxY = math.max(24.0, pageHeight - 40.0);
    final y = (anchor.anchorBbox?.y ?? (80.0 + anchor.pageIndex * 40.0))
        .clamp(24.0, maxY);
    final r = anchor.retrievability.clamp(0.0, 1.0);
    final Color pinColor;
    if (anchor.hasHypercorrection) {
      pinColor = k.danger;
    } else if (r >= 0.80) {
      pinColor = k.success;
    } else if (r >= 0.45) {
      pinColor = k.warning;
    } else {
      pinColor = k.accent;
    }

    return Positioned(
      right: 6,
      top: y,
      child: Tooltip(
        message:
            '${anchor.title} · Dominio ${(r * 100).round()}%${anchor.hasHypercorrection ? " · Revisión prioritaria" : ""}',
        child: Semantics(
          button: true,
          label: 'Tarjeta anclada ${anchor.title}',
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: pinColor.withValues(alpha: 0.16 + r * 0.18),
                shape: BoxShape.circle,
                border: Border.all(color: pinColor, width: 1.8),
              ),
              child: Center(
                child: Icon(
                  anchor.hasHypercorrection
                      ? CupertinoIcons.exclamationmark
                      : CupertinoIcons.bolt_fill,
                  size: 13,
                  color: pinColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
