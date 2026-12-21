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

import '../../../core/platform/writing_sound_engine.dart';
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

/// Mutable ChangeNotifier backing the 120 Hz active overlay layer.
/// Allows O(1) point appends, freehand lasso tracking, laser trail, and selection drags
/// with ZERO widget rebuilds (`setState`) during pointer move events.
class _ActiveOverlayController extends ChangeNotifier {
  InkStroke? activeStrokeMeta;
  final List<InkPoint> activePoints = <InkPoint>[];
  AutoShapeMatch? snappedMatch;
  AutoShapeMatch? editingAutoShape;
  final List<LaserTrailPoint> laserTrail = <LaserTrailPoint>[];
  final List<Offset> lassoPoly = <Offset>[];
  Offset? lassoRectStart;
  Offset? lassoRectEnd;
  Offset selectionDragAccum = Offset.zero;
  final ValueNotifier<Offset> selectionDragNotifier = ValueNotifier<Offset>(
    Offset.zero,
  );

  void setSelectionDragAccum(Offset next) {
    selectionDragAccum = next;
    selectionDragNotifier.value = next;
    notifyListeners();
  }

  InkStroke? buildActiveStrokeSnapshot() {
    final meta = activeStrokeMeta;
    if (meta == null || activePoints.isEmpty) return null;
    return meta.copyWith(points: List<InkPoint>.from(activePoints));
  }

  void clearActiveStroke() {
    activeStrokeMeta = null;
    activePoints.clear();
  }

  void notify() => notifyListeners();

  @override
  void dispose() {
    selectionDragNotifier.dispose();
    super.dispose();
  }
}

/// Custom GestureArena participant that immediately claims Apple Pencil (stylus) pointers
/// and single-pointer drawing gestures so ancestor ListView / InteractiveViewer
/// NEVER scroll or pan the page while writing.
class CanvasDrawingArenaRecognizer extends OneSequenceGestureRecognizer {
  CanvasDrawingArenaRecognizer({
    required this.shouldClaimPointer,
  });

  bool Function(PointerDownEvent event) shouldClaimPointer;
  int? _claimedPointer;

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    return shouldClaimPointer(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    startTrackingPointer(event.pointer, event.transform);
    _claimedPointer = event.pointer;
    resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_claimedPointer == event.pointer) {
        _claimedPointer = null;
      }
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  String get debugDescription => 'kandlyCanvasDrawingArena';

  @override
  void didStopTrackingLastPointer(int pointer) {
    if (_claimedPointer == pointer) {
      _claimedPointer = null;
    }
  }
}

/// Widget-independent rasterizer for any [NotebookPage] (works even when the page is off-screen
/// or when the editor is currently displaying the Structured Editorial Document view).
/// Renders paper/PDF background, highlighters, ink strokes, and text/LaTeX/socratic objects.
Future<Uint8List> rasterizeNotebookPageToPng(
  NotebookPage page, {
  required KandlyTheme theme,
  Uint8List? pdfBackgroundBytes,
  Rect? region,
  double scale = 2.0,
  bool highContrastOcr = false,
}) async {
  ui.Image? decodedPdf;
  if (pdfBackgroundBytes != null && pdfBackgroundBytes.isNotEmpty) {
    try {
      final codec = await ui.instantiateImageCodec(pdfBackgroundBytes);
      final frame = await codec.getNextFrame();
      decodedPdf = frame.image;
    } catch (_) {}
  }

  try {
    final targetRect = region ?? Rect.fromLTWH(0, 0, page.width, page.height);
    final pad = region != null ? 16.0 : 0.0;
    final clamped = Rect.fromLTRB(
      (targetRect.left - pad).clamp(0.0, page.width),
      (targetRect.top - pad).clamp(0.0, page.height),
      (targetRect.right + pad).clamp(1.0, page.width),
      (targetRect.bottom + pad).clamp(1.0, page.height),
    );
    final outW = math.max(32, (clamped.width * scale).round());
    final outH = math.max(32, (clamped.height * scale).round());

    final effectiveTheme =
        (highContrastOcr && decodedPdf == null && theme.isDark)
            ? KandlyTheme.light
            : theme;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
      Paint()
        ..color = (highContrastOcr && decodedPdf == null)
            ? const Color(0xFFFFFFFF)
            : effectiveTheme.surfaceRaised,
    );
    canvas.scale(scale, scale);
    canvas.translate(-clamped.left, -clamped.top);

    if (decodedPdf != null) {
      canvas.drawImageRect(
        decodedPdf,
        Rect.fromLTWH(
          0,
          0,
          decodedPdf.width.toDouble(),
          decodedPdf.height.toDouble(),
        ),
        Rect.fromLTWH(0, 0, page.width, page.height),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    final strokes = page.strokes
        .where((s) => s.bounds.overlaps(clamped))
        .toList();
    for (final s in strokes.where((st) => st.isHighlighter)) {
      _paintInkStroke(canvas, s, theme: effectiveTheme);
    }
    for (final s in strokes.where((st) => !st.isHighlighter)) {
      _paintInkStroke(canvas, s, theme: effectiveTheme);
    }

    // Also paint text/LaTeX/socratic objects onto the OCR snapshot so nothing is lost
    for (final ob in page.objects) {
      if (!ob.rect.overlaps(clamped)) continue;
      final label = (ob.data['text'] ??
              ob.data['latex'] ??
              ob.data['marginal_note'] ??
              '')
          .toString()
          .trim();
      if (label.isEmpty) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(color: effectiveTheme.inkPrimary, fontSize: 14),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: math.max(80.0, ob.width));
      tp.paint(canvas, Offset(ob.x + 6, ob.y + 6));
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(outW, outH);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    return byteData!.buffer.asUint8List();
  } finally {
    decodedPdf?.dispose();
  }
}

/// Dual-layer 120 Hz US Letter page renderer:
/// 1) Committed layer backed by a cached [ui.Picture] + [SpatialStrokeIndex]
/// 2) Isolated [RepaintBoundary] Active layer driven by [_ActiveOverlayController] (zero setState during drawing).
class PageCanvasView extends StatefulWidget {
  const PageCanvasView({
    super.key,
    required this.page,
    required this.toolMode,
    required this.inkColor,
    required this.strokeWidth,
    this.inkOpacity = 1.0,
    this.eraserRadius = 16.0,
    required this.stylusOnly,
    this.autoShapeEnabled = true,
    this.holdToSnapMs = 650,
    this.stabilizerAlpha = 0.0,
    this.writingSoundEnabled = false,
    this.writingSoundVolume = 0.75,
    this.writingSoundTexture = 'cotton',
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
    this.selectionPolygon = const [],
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
  final double inkOpacity;
  final double eraserRadius;
  final bool stylusOnly;
  final bool autoShapeEnabled;
  final int holdToSnapMs;
  final double stabilizerAlpha;
  final bool writingSoundEnabled;
  final double writingSoundVolume;
  final String writingSoundTexture;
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
  final List<Offset> selectionPolygon;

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
  final _ActiveOverlayController _overlayCtrl = _ActiveOverlayController();
  ui.Picture? _committedPicture;
  ui.Picture? _selectedStrokesPicture;
  Set<String> _cachedSelectedIds = const {};
  Path? _cachedSelectionDashedPath;
  List<Offset> _cachedDashedPolygon = const [];
  Rect? _cachedDashedRect;
  bool? _committedIsDark;
  Color? _committedSurfaceColor;
  int _committedCacheKey = 0;
  ui.Image? _pdfBgImage;
  Uint8List? _lastPdfBytes;

  // Active 120 Hz stroke & interactive Auto-Shape control-point state
  int? _draggingControlPointIndex;
  Timer? _holdToSnapTimer;
  Offset? _lastStylusPos;
  int _lastPointMs = 0;
  final Set<int> _activeTouchPointers = <int>{};
  int? _drawingPointerId;
  bool _drawingPointerIsStylus = false;

  // Batched Eraser drag state (emits 1 atomic Undo command & 1 delta op per swipe)
  bool _isErasingDrag = false;
  List<InkStroke>? _eraserWorkingStrokes;
  final SpatialStrokeIndex _eraserWorkingIndex = SpatialStrokeIndex();
  final Set<String> _eraserOrigIds = {};
  final Set<String> _eraserTouchedOrigIds = {};

  // Laser pointer ephemeral fade timer
  Timer? _laserFadeTimer;

  // Lasso selection drag & Pen double-tap LaTeX edit state
  bool _draggingSelection = false;
  DateTime? _lastLatexTapAt;
  Offset? _lastLatexTapPos;
  String? _lastLatexTapId;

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
    if (oldWidget.toolMode != widget.toolMode &&
        _overlayCtrl.editingAutoShape != null) {
      _commitEditingAutoShape();
    }
    if (!identical(oldWidget.page.strokes, widget.page.strokes) ||
        oldWidget.page.template != widget.page.template ||
        oldWidget.page.orientation != widget.page.orientation ||
        oldWidget.audioPlaybackMs != widget.audioPlaybackMs ||
        !_setsEqual(oldWidget.selectedStrokeIds, widget.selectedStrokeIds)) {
      _spatialIndex.rebuild(widget.page.strokes);
      _invalidateCommittedCache();
    }
    if (!identical(oldWidget.selectionPolygon, widget.selectionPolygon) ||
        oldWidget.selectionBbox != widget.selectionBbox) {
      _rebuildCachedSelectionDashedPath();
    }
    if (oldWidget.pdfBackgroundBytes != widget.pdfBackgroundBytes) {
      _decodePdfImageIfNeeded();
    }
  }

  static bool _setsEqual(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  void _rebuildCachedSelectionDashedPath() {
    if (widget.selectionPolygon.length >= 3) {
      if (identical(_cachedDashedPolygon, widget.selectionPolygon) &&
          _cachedSelectionDashedPath != null) {
        return;
      }
      _cachedDashedPolygon = widget.selectionPolygon;
      _cachedDashedRect = null;
      final polyPath = Path()
        ..moveTo(widget.selectionPolygon.first.dx, widget.selectionPolygon.first.dy);
      for (var i = 1; i < widget.selectionPolygon.length; i++) {
        polyPath.lineTo(widget.selectionPolygon[i].dx, widget.selectionPolygon[i].dy);
      }
      polyPath.close();
      _cachedSelectionDashedPath = _buildDashedPath(polyPath);
      return;
    }
    final box = widget.selectionBbox;
    if (box != null && !box.isEmpty) {
      if (_cachedDashedRect == box && _cachedSelectionDashedPath != null) {
        return;
      }
      _cachedDashedPolygon = const [];
      _cachedDashedRect = box;
      final rectPath = Path()
        ..addRRect(
          RRect.fromRectAndRadius(box.inflate(6), const Radius.circular(8)),
        );
      _cachedSelectionDashedPath = _buildDashedPath(rectPath);
      return;
    }
    _cachedDashedPolygon = const [];
    _cachedDashedRect = null;
    _cachedSelectionDashedPath = null;
  }

  static Path _buildDashedPath(Path source, {double dashLen = 7.0, double gapLen = 5.0}) {
    final dashed = Path();
    for (final metric in source.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final end = math.min(dist + dashLen, metric.length);
        dashed.addPath(metric.extractPath(dist, end), Offset.zero);
        dist += dashLen + gapLen;
      }
    }
    return dashed;
  }

  void _commitEditingAutoShape() {
    final shape = _overlayCtrl.editingAutoShape;
    if (shape == null) return;
    _overlayCtrl.editingAutoShape = null;
    _draggingControlPointIndex = null;
    _overlayCtrl.notify();
    if (shape.strokes.isNotEmpty) {
      widget.onAutoShapeCommitted(shape.strokes);
    }
  }

  @override
  void dispose() {
    _holdToSnapTimer?.cancel();
    _laserFadeTimer?.cancel();
    if (widget.writingSoundEnabled) {
      WritingSoundEngine.stop();
    }
    _overlayCtrl.dispose();
    _committedPicture?.dispose();
    _selectedStrokesPicture?.dispose();
    _pdfBgImage?.dispose();
    super.dispose();
  }

  /// Rasterizes the full US Letter page to PNG bytes for Handwritten -> Structured Editorial Document OCR.
  Future<Uint8List> captureFullPagePng({required KandlyTheme theme}) {
    return rasterizeNotebookPageToPng(
      widget.page,
      theme: theme,
      pdfBackgroundBytes: widget.pdfBackgroundBytes,
    );
  }

  void _invalidateCommittedCache() {
    _committedPicture?.dispose();
    _committedPicture = null;
    _selectedStrokesPicture?.dispose();
    _selectedStrokesPicture = null;
    _cachedSelectedIds = const {};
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

    if (_pdfBgImage != null) {
      canvas.drawImageRect(
        _pdfBgImage!,
        Rect.fromLTWH(
          0,
          0,
          _pdfBgImage!.width.toDouble(),
          _pdfBgImage!.height.toDouble(),
        ),
        Rect.fromLTWH(0, 0, widget.page.width, widget.page.height),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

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

  bool _isStylusKind(PointerDeviceKind kind) =>
      kind == PointerDeviceKind.stylus ||
      kind == PointerDeviceKind.invertedStylus;

  bool _acceptsDrawingPointer(PointerEvent e) {
    if (widget.toolMode == CanvasToolMode.pan) return false;
    if (!widget.stylusOnly) return true;
    return _isStylusKind(e.kind) || e.kind == PointerDeviceKind.mouse;
  }

  bool _shouldClaimGestureArena(PointerDownEvent e) {
    if (widget.toolMode == CanvasToolMode.pan) return false;
    // Apple Pencil NEVER scrolls/pans the page!
    if (_isStylusKind(e.kind)) return true;
    if (!widget.stylusOnly && _activeTouchPointers.isEmpty) return true;
    return false;
  }

  bool _isPointInsideSelection(Offset pos) {
    if (widget.selectionPolygon.length >= 3) {
      if (pointInPolygon(pos, widget.selectionPolygon)) return true;
      for (var i = 0; i < widget.selectionPolygon.length; i++) {
        final a = widget.selectionPolygon[i];
        final b = widget.selectionPolygon[(i + 1) % widget.selectionPolygon.length];
        if (distancePointToSegment(pos, a, b) <= 14.0) return true;
      }
      return false;
    }
    final selBox = widget.selectionBbox;
    return selBox != null && !selBox.isEmpty && selBox.inflate(10).contains(pos);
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
    final isStylus = _isStylusKind(e.kind);
    if (e.kind == PointerDeviceKind.touch) {
      _activeTouchPointers.add(e.pointer);
      // Two-finger pinch-zoom / pan cancels any active stroke cleanly.
      // A single resting palm touch MUST NOT cancel an active Apple Pencil stroke!
      if (_activeTouchPointers.length >= 2) {
        _cancelActiveGesture();
        return;
      }
      if (_drawingPointerIsStylus && _drawingPointerId != null) {
        // Ignore resting palm while Apple Pencil is actively writing
        return;
      }
    } else if (isStylus && _drawingPointerId != null && !_drawingPointerIsStylus) {
      // Apple Pencil takes priority over an accidental single-finger touch
      _cancelActiveGesture();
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
    if (_overlayCtrl.editingAutoShape != null) {
      final cps = _overlayCtrl.editingAutoShape!.controlPoints;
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
    _drawingPointerIsStylus = isStylus;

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
      if (_isPointInsideSelection(pos)) {
        _draggingSelection = true;
        _overlayCtrl.setSelectionDragAccum(Offset.zero);
        _lastStylusPos = pos;
        return;
      }
      if (widget.toolMode == CanvasToolMode.lassoFreehand) {
        _overlayCtrl.lassoPoly
          ..clear()
          ..add(pos);
        _overlayCtrl.lassoRectStart = null;
        _overlayCtrl.lassoRectEnd = null;
      } else {
        _overlayCtrl.lassoPoly.clear();
        _overlayCtrl.lassoRectStart = pos;
        _overlayCtrl.lassoRectEnd = pos;
      }
      _overlayCtrl.notify();
      return;
    }

    // Ink tools — zero setState 120 Hz path
    final snappedPos = widget.ruler.snapPointIfNearEdge(pos);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _lastPointMs = nowMs;
    _lastStylusPos = snappedPos;
    final pressure = _extractPressure(e);
    if (widget.writingSoundEnabled) {
      WritingSoundEngine.updateStroke(
        toolProfile: WritingSoundEngine.toolProfileForMode(widget.toolMode),
        velocityPxPerMs: 0.4,
        pressure: pressure,
        volume: widget.writingSoundVolume,
        paperTexture: widget.writingSoundTexture,
      );
    }
    final tilt = e.tilt;
    final toolKind = _inkToolKindForMode(widget.toolMode);
    final opacity = toolKind == InkToolKind.highlighter
        ? (widget.inkOpacity * 0.42).clamp(0.14, 0.52)
        : widget.inkOpacity.clamp(0.15, 1.0);

    final firstPt = InkPoint(
      x: snappedPos.dx,
      y: snappedPos.dy,
      pressure: pressure,
      tilt: tilt,
      timestampMs: 0,
      audioOffsetMs: widget.isRecordingAudio ? widget.recordingElapsedMs : null,
    );

    _overlayCtrl.snappedMatch = null;
    _overlayCtrl.activeStrokeMeta = InkStroke(
      id: _nextId('st'),
      tool: toolKind,
      colorArgb: widget.inkColor.toARGB32(),
      baseWidth: widget.strokeWidth,
      opacity: opacity,
      isStraightLine:
          toolKind == InkToolKind.highlighter && widget.highlighterStraightLine,
      audioStartMs: widget.isRecordingAudio ? widget.recordingElapsedMs : null,
      points: const [],
    );
    _overlayCtrl.activePoints
      ..clear()
      ..add(firstPt);
    _overlayCtrl.notify();
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (_drawingPointerId != e.pointer || _activeTouchPointers.length >= 2) return;
    final pos = e.localPosition;

    if (_draggingControlPointIndex != null &&
        _overlayCtrl.editingAutoShape != null) {
      _overlayCtrl.editingAutoShape = rebuildAutoShapeFromControlPoints(
        _overlayCtrl.editingAutoShape!,
        _draggingControlPointIndex!,
        pos,
      );
      _overlayCtrl.notify();
      return;
    }

    if (_draggingRuler) {
      widget.onRulerChanged(
        widget.ruler.copyWith(center: widget.ruler.center + e.localDelta),
      );
      return;
    }

    if (widget.toolMode == CanvasToolMode.laser) {
      _addLaserPoint(pos);
      return;
    }
    if (_isErasingDrag && widget.toolMode == CanvasToolMode.eraserVector) {
      if (widget.writingSoundEnabled) {
        WritingSoundEngine.updateStroke(
          toolProfile: 'eraser',
          velocityPxPerMs: math.max(0.5, e.localDelta.distance / 12.0),
          pressure: 1.0,
          volume: widget.writingSoundVolume,
          paperTexture: widget.writingSoundTexture,
        );
      }
      _stepVectorEraseAt(pos);
      return;
    }
    if (_isErasingDrag && widget.toolMode == CanvasToolMode.eraserPartial) {
      if (widget.writingSoundEnabled) {
        WritingSoundEngine.updateStroke(
          toolProfile: 'eraser',
          velocityPxPerMs: math.max(0.5, e.localDelta.distance / 12.0),
          pressure: 1.0,
          volume: widget.writingSoundVolume,
          paperTexture: widget.writingSoundTexture,
        );
      }
      _stepPartialEraseAt(pos);
      return;
    }

    if (widget.toolMode == CanvasToolMode.lassoFreehand ||
        widget.toolMode == CanvasToolMode.lassoRect) {
      if (_draggingSelection) {
        _overlayCtrl.setSelectionDragAccum(
          _overlayCtrl.selectionDragAccum + e.localDelta,
        );
        return;
      }
      if (widget.writingSoundEnabled) {
        WritingSoundEngine.updateStroke(
          toolProfile: 'lasso',
          velocityPxPerMs: math.max(0.4, e.localDelta.distance / 12.0),
          pressure: 0.85,
          volume: widget.writingSoundVolume,
          paperTexture: widget.writingSoundTexture,
        );
      }
      if (widget.toolMode == CanvasToolMode.lassoFreehand) {
        if (_overlayCtrl.lassoPoly.isEmpty ||
            (_overlayCtrl.lassoPoly.last - pos).distance > 2.5) {
          _overlayCtrl.lassoPoly.add(pos);
        }
      } else {
        _overlayCtrl.lassoRectEnd = pos;
      }
      _overlayCtrl.notify();
      return;
    }

    final meta = _overlayCtrl.activeStrokeMeta;
    if (meta == null) return;

    final rawSnappedPos = widget.ruler.snapPointIfNearEdge(pos);
    final prev = _lastStylusPos ?? rawSnappedPos;
    final alpha = widget.stabilizerAlpha.clamp(0.0, 0.82);
    final snappedPos = alpha > 0.01 && !meta.isStraightLine
        ? Offset.lerp(rawSnappedPos, prev, alpha)!
        : rawSnappedPos;
    final dist = (snappedPos - prev).distance;
    if (dist < 1.2) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final dt = math.max(1, nowMs - _lastPointMs);
    final velocity = dist / dt;
    _lastPointMs = nowMs;
    _lastStylusPos = snappedPos;

    final rawP = _extractPressure(e);
    if (widget.writingSoundEnabled) {
      WritingSoundEngine.updateStroke(
        toolProfile: WritingSoundEngine.toolProfileForMode(widget.toolMode),
        velocityPxPerMs: velocity,
        pressure: rawP,
        volume: widget.writingSoundVolume,
        paperTexture: widget.writingSoundTexture,
      );
    }

    // Velocity-modulated pressure smoothing for fountain pen feel
    final effP = (meta.tool == InkToolKind.technicalPen ||
            meta.tool == InkToolKind.dottedPen ||
            meta.tool == InkToolKind.dashedPen ||
            meta.tool == InkToolKind.outlinePen)
        ? 1.0
        : (rawP * (1.08 - velocity * 0.08).clamp(0.75, 1.12)).clamp(0.35, 1.85);

    final pt = InkPoint(
      x: snappedPos.dx,
      y: snappedPos.dy,
      pressure: effP,
      tilt: e.tilt,
      timestampMs: _overlayCtrl.activePoints.length * 8,
      audioOffsetMs: widget.isRecordingAudio ? widget.recordingElapsedMs : null,
    );

    if (meta.isStraightLine && _overlayCtrl.activePoints.length >= 2) {
      _overlayCtrl.activePoints[1] = pt;
    } else {
      _overlayCtrl.activePoints.add(pt);
    }
    _overlayCtrl.snappedMatch = null;
    _overlayCtrl.notify();

    // Reset Hold-to-Snap (configurable duration + stillness check) when Auto-Shapes is enabled
    _holdToSnapTimer?.cancel();
    if (widget.autoShapeEnabled &&
        widget.holdToSnapMs > 0 &&
        meta.tool != InkToolKind.highlighter &&
        !widget.ruler.visible) {
      final anchorSnapshot = snappedPos;
      _holdToSnapTimer = Timer(Duration(milliseconds: widget.holdToSnapMs), () {
        if (!mounted || _overlayCtrl.activeStrokeMeta == null) return;
        final curPos = _lastStylusPos;
        if (curPos != null && (curPos - anchorSnapshot).distance > 4.0) {
          return;
        }
        final st = _overlayCtrl.buildActiveStrokeSnapshot();
        if (st == null) return;
        final match = recognizeHoldToSnapShape(
          st,
          nextId: () => _nextId('shape'),
        );
        if (match != null) {
          HapticFeedback.mediumImpact();
          if (widget.writingSoundEnabled) {
            WritingSoundEngine.playToolClick(
              kind: 'snap',
              volume: widget.writingSoundVolume,
            );
          }
          _overlayCtrl.snappedMatch = match;
          _overlayCtrl.notify();
        }
      });
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    _activeTouchPointers.remove(e.pointer);
    if (_drawingPointerId != e.pointer) return;
    _drawingPointerId = null;
    _drawingPointerIsStylus = false;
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
      if (widget.writingSoundEnabled) {
        WritingSoundEngine.stop();
      }
      _finishBatchedErase();
      return;
    }

    if (widget.toolMode == CanvasToolMode.lassoFreehand ||
        widget.toolMode == CanvasToolMode.lassoRect) {
      if (widget.writingSoundEnabled) {
        WritingSoundEngine.stop();
      }
      if (_draggingSelection) {
        final delta = _overlayCtrl.selectionDragAccum;
        _draggingSelection = false;
        _overlayCtrl.setSelectionDragAccum(Offset.zero);
        if (delta.distance > 1.5) {
          widget.onLassoDragged(delta);
        }
        return;
      }

      LassoSelectionResult result;
      if (widget.toolMode == CanvasToolMode.lassoRect &&
          _overlayCtrl.lassoRectStart != null &&
          _overlayCtrl.lassoRectEnd != null) {
        result = computeLassoSelection(
          strokes: widget.page.strokes,
          objects: widget.page.objects,
          rect: Rect.fromPoints(
            _overlayCtrl.lassoRectStart!,
            _overlayCtrl.lassoRectEnd!,
          ),
        );
      } else {
        result = computeLassoSelection(
          strokes: widget.page.strokes,
          objects: widget.page.objects,
          polygon: List<Offset>.from(_overlayCtrl.lassoPoly),
        );
      }
      _overlayCtrl.lassoPoly.clear();
      _overlayCtrl.lassoRectStart = null;
      _overlayCtrl.lassoRectEnd = null;
      _overlayCtrl.notify();
      widget.onLassoSelected(result);
      return;
    }

    final snapped = _overlayCtrl.snappedMatch;
    final active = _overlayCtrl.buildActiveStrokeSnapshot();
    _overlayCtrl.clearActiveStroke();
    _overlayCtrl.snappedMatch = null;
    if (snapped != null && snapped.strokes.isNotEmpty) {
      _overlayCtrl.editingAutoShape = snapped;
    }
    _overlayCtrl.notify();

    if (widget.writingSoundEnabled) {
      WritingSoundEngine.stop();
    }
    if (snapped == null && active != null && active.points.isNotEmpty) {
      // Double-tap on a LaTeX object while writing opens the split LaTeX editor
      if (active.points.length <= 4 && active.bounds.longestSide < 18.0) {
        final tapPos = active.points.last.offset;
        final hitLatex = widget.page.objects
            .where(
              (o) =>
                  o.objectType == CanvasObjectType.latex &&
                  o.rect.inflate(10.0).contains(tapPos),
            )
            .lastOrNull;
        if (hitLatex != null) {
          final now = DateTime.now();
          if (_lastLatexTapId == hitLatex.id &&
              _lastLatexTapAt != null &&
              now.difference(_lastLatexTapAt!).inMilliseconds <= 420 &&
              _lastLatexTapPos != null &&
              (_lastLatexTapPos! - tapPos).distance <= 28.0) {
            _lastLatexTapAt = null;
            _lastLatexTapId = null;
            widget.onEditObject(hitLatex);
            return;
          }
          _lastLatexTapAt = now;
          _lastLatexTapPos = tapPos;
          _lastLatexTapId = hitLatex.id;
        }
      }
      widget.onStrokeCommitted(active);
    }
  }

  void _onPointerCancel(PointerCancelEvent e) {
    _activeTouchPointers.remove(e.pointer);
    if (_drawingPointerId == e.pointer) {
      _cancelActiveGesture();
    }
  }

  void _cancelActiveGesture() {
    _drawingPointerId = null;
    _drawingPointerIsStylus = false;
    _draggingRuler = false;
    _draggingControlPointIndex = null;
    _draggingSelection = false;
    _overlayCtrl.setSelectionDragAccum(Offset.zero);
    _holdToSnapTimer?.cancel();
    if (widget.writingSoundEnabled) {
      WritingSoundEngine.stop();
    }
    _overlayCtrl.lassoPoly.clear();
    _overlayCtrl.lassoRectStart = null;
    _overlayCtrl.lassoRectEnd = null;
    _overlayCtrl.clearActiveStroke();
    _overlayCtrl.snappedMatch = null;
    _overlayCtrl.notify();
    if (_isErasingDrag) {
      _isErasingDrag = false;
      _eraserWorkingStrokes = null;
      _eraserOrigIds.clear();
      _eraserTouchedOrigIds.clear();
      _invalidateCommittedCache();
      if (mounted) setState(() {});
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
      radius: math.max(8.0, widget.eraserRadius),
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
      radius: math.max(7.0, widget.eraserRadius * 0.85),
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
    _overlayCtrl.laserTrail.add(LaserTrailPoint(offset: pos, createdMs: nowMs));
    _laserFadeTimer ??= Timer.periodic(const Duration(milliseconds: 33), (_) {
      final cut = DateTime.now().millisecondsSinceEpoch - 1500;
      _overlayCtrl.laserTrail.removeWhere((p) => p.createdMs < cut);
      if (_overlayCtrl.laserTrail.isEmpty) {
        _laserFadeTimer?.cancel();
        _laserFadeTimer = null;
      }
      if (mounted) _overlayCtrl.notify();
    });
    _overlayCtrl.notify();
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
      CanvasToolMode.pencil => InkToolKind.pencil,
      CanvasToolMode.dottedPen => InkToolKind.dottedPen,
      CanvasToolMode.dashedPen => InkToolKind.dashedPen,
      CanvasToolMode.outlinePen => InkToolKind.outlinePen,
      CanvasToolMode.highlighter => InkToolKind.highlighter,
      _ => InkToolKind.fountainPen,
    };
  }

  void _ensurePicturesBuilt(KandlyTheme k) {
    final selIds = widget.selectedStrokeIds;
    if (_committedPicture != null &&
        _committedIsDark == k.isDark &&
        _committedSurfaceColor == k.surfaceRaised &&
        _setsEqual(_cachedSelectedIds, selIds)) {
      return;
    }
    _committedPicture?.dispose();
    _committedPicture = null;
    _selectedStrokesPicture?.dispose();
    _selectedStrokesPicture = null;
    _committedIsDark = k.isDark;
    _committedSurfaceColor = k.surfaceRaised;
    _cachedSelectedIds = Set<String>.from(selIds);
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
    final unselected = selIds.isEmpty
        ? strokesToDraw
        : strokesToDraw.where((s) => !selIds.contains(s.id)).toList();

    // 2. Highlighters ALWAYS beneath ink
    for (final s in unselected.where((st) => st.isHighlighter)) {
      _paintInkStroke(
        canvas,
        s,
        theme: k,
        audioPlaybackMs: widget.audioPlaybackMs,
      );
    }

    // 3. Committed pen/brush/auto-shape strokes
    for (final s in unselected.where((st) => !st.isHighlighter)) {
      _paintInkStroke(
        canvas,
        s,
        theme: k,
        audioPlaybackMs: widget.audioPlaybackMs,
      );
    }
    _committedPicture = recorder.endRecording();

    // 4. Separate cached ui.Picture for Lasso-selected strokes so dragging moves
    // ALL selected strokes at 120 FPS with a single GPU canvas.translate!
    if (selIds.isNotEmpty) {
      final selectedList = strokesToDraw
          .where((s) => selIds.contains(s.id))
          .toList();
      if (selectedList.isNotEmpty) {
        final selRecorder = ui.PictureRecorder();
        final selCanvas = Canvas(selRecorder);
        for (final s in selectedList.where((st) => st.isHighlighter)) {
          _paintInkStroke(
            selCanvas,
            s,
            theme: k,
            audioPlaybackMs: widget.audioPlaybackMs,
          );
        }
        for (final s in selectedList.where((st) => !st.isHighlighter)) {
          _paintInkStroke(
            selCanvas,
            s,
            theme: k,
            audioPlaybackMs: widget.audioPlaybackMs,
          );
        }
        _selectedStrokesPicture = selRecorder.endRecording();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final pageW = widget.page.width;
    final pageH = widget.page.height;
    _ensurePicturesBuilt(k);
    _rebuildCachedSelectionDashedPath();
    final committedPic = _committedPicture!;

    final isInkOrEraseTool =
        widget.toolMode == CanvasToolMode.fountainPen ||
        widget.toolMode == CanvasToolMode.technicalPen ||
        widget.toolMode == CanvasToolMode.brush ||
        widget.toolMode == CanvasToolMode.pencil ||
        widget.toolMode == CanvasToolMode.dottedPen ||
        widget.toolMode == CanvasToolMode.dashedPen ||
        widget.toolMode == CanvasToolMode.outlinePen ||
        widget.toolMode == CanvasToolMode.highlighter ||
        widget.toolMode == CanvasToolMode.eraserVector ||
        widget.toolMode == CanvasToolMode.eraserPartial ||
        widget.toolMode == CanvasToolMode.laser;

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
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // LAYER 1: Committed cached picture + Stylus/Drawing Gesture Arena (underneath interactive pins/objects)
            Positioned.fill(
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: <Type, GestureRecognizerFactory>{
                  CanvasDrawingArenaRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        CanvasDrawingArenaRecognizer
                      >(
                        () => CanvasDrawingArenaRecognizer(
                          shouldClaimPointer: _shouldClaimGestureArena,
                        ),
                        (instance) {
                          instance.shouldClaimPointer = _shouldClaimGestureArena;
                        },
                      ),
                },
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _onPointerDown,
                  onPointerMove: _onPointerMove,
                  onPointerUp: _onPointerUp,
                  onPointerCancel: _onPointerCancel,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size(pageW, pageH),
                      painter: _CommittedPicturePainter(
                        picture: committedPic,
                        cacheKey: _committedCacheKey,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // LAYER 2: Rich Canvas Objects (Text, LaTeX, Images, SVGs, Socratic marginal notes)
            // Always interactive in pan/lasso/object/selected modes and for Socratic note actions;
            // passes ink straight through unselected non-socratic objects while actively writing.
            for (final obj in widget.page.objects)
              _CanvasObjectOverlay(
                key: ValueKey(obj.id),
                object: obj,
                pageWidth: pageW,
                pageHeight: pageH,
                isSelected: widget.selectedObjectIds.contains(obj.id),
                selectionDragOffset: widget.selectedObjectIds.contains(obj.id)
                    ? _overlayCtrl.selectionDragNotifier
                    : null,
                passThroughInk:
                    isInkOrEraseTool &&
                    !widget.selectedObjectIds.contains(obj.id) &&
                    obj.objectType != CanvasObjectType.socraticNote,
                allowSingleTapEdit:
                    widget.toolMode == CanvasToolMode.pan ||
                    widget.toolMode == CanvasToolMode.lassoFreehand ||
                    widget.toolMode == CanvasToolMode.lassoRect ||
                    widget.toolMode == CanvasToolMode.latexBox,
                onUpdate: widget.onUpdateObject,
                onEdit: () => widget.onEditObject(obj),
                onDelete: () => widget.onDeleteObject(obj),
              ),

            // LAYER 3: Isolated 120 Hz Active Stroke / Selected Strokes GPU Translate / Laser / Freehand Lasso / Ruler
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  size: Size(pageW, pageH),
                  painter: _ActiveOverlayPainter(
                    controller: _overlayCtrl,
                    theme: k,
                    selectedStrokesPicture: _selectedStrokesPicture,
                    cachedSelectionDashedPath: _cachedSelectionDashedPath,
                    selectionBbox: widget.selectionBbox,
                    selectionPolygon: widget.selectionPolygon,
                    highlightBbox: widget.highlightBbox,
                    ruler: widget.ruler,
                  ),
                ),
              ),
            ),

            // LAYER 4: Outer Margin Bidirectional FSRS Mastery Indicators (always tappable!)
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

  // Dotted, Dashed, and Outline Pens use path metrics / layered strokes
  if (stroke.tool == InkToolKind.dottedPen ||
      stroke.tool == InkToolKind.dashedPen ||
      stroke.tool == InkToolKind.outlinePen) {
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

    if (stroke.tool == InkToolKind.outlinePen) {
      final outerW = (stroke.baseWidth * 2.2).clamp(3.0, 34.0);
      final innerW = (outerW * 0.54).clamp(1.2, 20.0);
      canvas.drawPath(path, paint..strokeWidth = outerW);
      final innerPaint = Paint()
        ..color = theme.surfaceRaised
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = innerW;
      canvas.drawPath(path, innerPaint);
      return;
    }

    if (stroke.tool == InkToolKind.dottedPen) {
      final radius = (stroke.baseWidth * 0.58).clamp(0.8, 12.0);
      final spacing = math.max(stroke.baseWidth * 2.5, 6.5);
      final dotPaint = Paint()
        ..color = paint.color
        ..style = PaintingStyle.fill;
      for (final metric in path.computeMetrics()) {
        for (double d = 0.0; d <= metric.length; d += spacing) {
          final tangent = metric.getTangentForOffset(d);
          if (tangent != null) {
            canvas.drawCircle(tangent.position, radius, dotPaint);
          }
        }
      }
      return;
    }

    // Dashed pen
    final dashLen = math.max(stroke.baseWidth * 3.2, 8.5);
    final gapLen = math.max(stroke.baseWidth * 2.4, 6.5);
    paint.strokeWidth = stroke.baseWidth.clamp(0.8, 24.0);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = math.min(d + dashLen, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d += dashLen + gapLen;
      }
    }
    return;
  }

  // Pencil graphite texture: soft translucent core + subtle organic grain specks
  if (stroke.tool == InkToolKind.pencil) {
    final pencilAlpha = (stroke.opacity * 0.78).clamp(0.18, 0.85);
    final corePaint = Paint()
      ..color = baseColor.withValues(alpha: pencilAlpha)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final grainPaint = Paint()
      ..color = baseColor.withValues(alpha: (pencilAlpha * 0.42).clamp(0.08, 0.42))
      ..style = PaintingStyle.fill;

    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[0] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[pts.length - 1];

      final c1x = p1.x + (p2.x - p0.x) / 6.0;
      final c1y = p1.y + (p2.y - p0.y) / 6.0;
      final c2x = p2.x - (p3.x - p1.x) / 6.0;
      final c2y = p2.y - (p3.y - p1.y) / 6.0;

      final w = computeEffectiveStrokeWidth(
        tool: stroke.tool,
        baseWidth: stroke.baseWidth,
        pressure: (p1.pressure + p2.pressure) * 0.5,
        tiltRadians: (p1.tilt + p2.tilt) * 0.5,
      );
      final segPath = Path()
        ..moveTo(p1.x, p1.y)
        ..cubicTo(c1x, c1y, c2x, c2y, p2.x, p2.y);
      canvas.drawPath(segPath, corePaint..strokeWidth = w);

      // Deterministic micro-stipple along segment for paper tooth
      final jitterX = (((i * 73 + pts.length * 19) % 11) - 5) * 0.22 * w;
      final jitterY = (((i * 41 + pts.length * 31) % 11) - 5) * 0.22 * w;
      canvas.drawCircle(
        Offset((p1.x + p2.x) * 0.5 + jitterX, (p1.y + p2.y) * 0.5 + jitterY),
        (w * 0.28).clamp(0.45, 2.2),
        grainPaint,
      );
    }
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
    required this.controller,
    required this.theme,
    required this.selectedStrokesPicture,
    required this.cachedSelectionDashedPath,
    required this.selectionBbox,
    required this.selectionPolygon,
    required this.highlightBbox,
    required this.ruler,
  }) : super(repaint: controller);

  final _ActiveOverlayController controller;
  final KandlyTheme theme;
  final ui.Picture? selectedStrokesPicture;
  final Path? cachedSelectionDashedPath;
  final Rect? selectionBbox;
  final List<Offset> selectionPolygon;
  final AnchorBBox? highlightBbox;
  final RulerOverlayState ruler;

  void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
    const dashLen = 7.0;
    const gapLen = 5.0;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final end = math.min(dist + dashLen, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += dashLen + gapLen;
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final accentColor = theme.accent;
    final snappedPreviewStrokes =
        controller.snappedMatch?.strokes ?? controller.editingAutoShape?.strokes;
    final snappedControlPoints =
        controller.snappedMatch?.controlPoints ??
        controller.editingAutoShape?.controlPoints ??
        const <Offset>[];
    final laserTrail = controller.laserTrail;
    final lassoPoly = controller.lassoPoly;
    final lassoRect =
        controller.lassoRectStart != null && controller.lassoRectEnd != null
            ? Rect.fromPoints(
                controller.lassoRectStart!,
                controller.lassoRectEnd!,
              )
            : null;
    final dragAccum = controller.selectionDragAccum;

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
    if (snappedPreviewStrokes != null && snappedPreviewStrokes.isNotEmpty) {
      for (final st in snappedPreviewStrokes) {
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
    } else if (controller.activeStrokeMeta != null &&
        controller.activePoints.isNotEmpty) {
      final liveStroke = controller.activeStrokeMeta!.copyWith(
        points: controller.activePoints,
      );
      _paintInkStroke(canvas, liveStroke, theme: theme);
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

    // 4. Live Lasso drawing contour (freehand dashed curve or rectangular marquee)
    if (lassoPoly.length >= 2) {
      final p = Path()..moveTo(lassoPoly.first.dx, lassoPoly.first.dy);
      for (var i = 1; i < lassoPoly.length; i++) {
        p.lineTo(lassoPoly[i].dx, lassoPoly[i].dy);
      }
      _drawDashedPath(
        canvas,
        p,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    } else if (lassoRect != null) {
      canvas.drawRect(
        lassoRect,
        Paint()..color = accentColor.withValues(alpha: 0.08),
      );
      canvas.drawRect(
        lassoRect,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // 5. Committed Lasso selection: GPU-translated selected strokes + precomputed dashed contour (120 FPS!)
    if (selectedStrokesPicture != null ||
        selectionPolygon.length >= 3 ||
        (selectionBbox != null && !selectionBbox!.isEmpty)) {
      canvas.save();
      canvas.translate(dragAccum.dx, dragAccum.dy);

      // Soft selection fill tint beneath the moving strokes
      if (selectionPolygon.length >= 3) {
        final fillPoly = Path()
          ..moveTo(selectionPolygon.first.dx, selectionPolygon.first.dy);
        for (var i = 1; i < selectionPolygon.length; i++) {
          fillPoly.lineTo(selectionPolygon[i].dx, selectionPolygon[i].dy);
        }
        fillPoly.close();
        canvas.drawPath(
          fillPoly,
          Paint()..color = accentColor.withValues(alpha: 0.08),
        );
      } else if (selectionBbox != null && !selectionBbox!.isEmpty) {
        final rr = RRect.fromRectAndRadius(
          selectionBbox!.inflate(6),
          const Radius.circular(8),
        );
        canvas.drawRRect(
          rr,
          Paint()..color = accentColor.withValues(alpha: 0.07),
        );
      }

      // Draw cached selected strokes picture in ONE O(1) GPU call!
      if (selectedStrokesPicture != null) {
        canvas.drawPicture(selectedStrokesPicture!);
      }

      // Draw precomputed dashed contour (zero computeMetrics() per frame!)
      if (cachedSelectionDashedPath != null) {
        canvas.drawPath(
          cachedSelectionDashedPath!,
          Paint()
            ..color = accentColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.restore();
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
    this.selectionDragOffset,
    this.passThroughInk = false,
    this.allowSingleTapEdit = false,
    required this.onUpdate,
    required this.onEdit,
    required this.onDelete,
  });

  final CanvasObject object;
  final double pageWidth;
  final double pageHeight;
  final bool isSelected;
  final ValueNotifier<Offset>? selectionDragOffset;
  final bool passThroughInk;
  final bool allowSingleTapEdit;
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
  final GlobalKey _latexMeasureKey = GlobalKey();
  String? _measuredForLatex;

  @override
  void initState() {
    super.initState();
    _syncImageBytesIfNeeded();
    _scheduleLatexMeasureIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _CanvasObjectOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.object != widget.object) {
      _dragDelta = Offset.zero;
      _resizeDelta = Offset.zero;
      _syncImageBytesIfNeeded();
      _scheduleLatexMeasureIfNeeded();
    }
  }

  void _scheduleLatexMeasureIfNeeded() {
    if (widget.object.objectType != CanvasObjectType.latex) return;
    if (widget.object.data['manual_size'] == true) return;
    final eq = widget.object.data['latex']?.toString() ?? '';
    if (eq == _measuredForLatex) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ro = _latexMeasureKey.currentContext?.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize) return;
      _measuredForLatex = eq;
      final natural = ro.size;
      final targetW = (natural.width + 8.0)
          .clamp(48.0, math.max(60.0, widget.pageWidth - 24.0))
          .toDouble();
      final targetH = (natural.height + 6.0)
          .clamp(28.0, math.max(36.0, widget.pageHeight - 24.0))
          .toDouble();
      if ((targetW - widget.object.width).abs() > 6.0 ||
          (targetH - widget.object.height).abs() > 6.0) {
        widget.onUpdate(
          widget.object.copyWith(width: targetW, height: targetH),
        );
      }
    });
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
    final isLatex = object.objectType == CanvasObjectType.latex;
    final minW = isLatex ? 44.0 : 60.0;
    final minH = isLatex ? 26.0 : 36.0;
    final maxW = math.max(minW, widget.pageWidth - 16.0);
    final maxH = math.max(minH, widget.pageHeight - 16.0);
    final width = (object.width + _resizeDelta.dx).clamp(minW, maxW);
    final height = (object.height + _resizeDelta.dy).clamp(minH, maxH);
    final maxLeft = math.max(0.0, widget.pageWidth - width);
    final maxTop = math.max(0.0, widget.pageHeight - height);
    final left = (object.x + _dragDelta.dx).clamp(0.0, maxLeft);
    final top = (object.y + _dragDelta.dy).clamp(0.0, maxTop);

    Widget inner;
    switch (object.objectType) {
      case CanvasObjectType.latex:
        final eq = object.data['latex']?.toString() ?? r'E = mc^2';
        inner = Container(
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isSelected
                ? Border.all(color: k.accent, width: 1.5)
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            child: Padding(
              key: _latexMeasureKey,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Math.tex(
                expandStudyMacros(eq),
                textStyle: textTheme.bodyLarge?.copyWith(
                  color: k.inkPrimary,
                  fontSize: 18,
                ),
                onErrorFallback: (_) => Text(
                  eq,
                  style: textTheme.bodyMedium?.copyWith(color: k.inkPrimary),
                ),
              ),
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
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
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
                    const SizedBox(width: 22),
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
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Text(
              txt,
              style: textTheme.bodyMedium?.copyWith(color: k.inkPrimary),
            ),
          ),
        );
    }

    final contentWidget = IgnorePointer(
        ignoring: widget.passThroughInk,
        child: Transform.rotate(
          angle: object.rotation,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap:
                      (isLatex && widget.allowSingleTapEdit) ? widget.onEdit : null,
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
                  child: inner,
                ),
              ),
              if (object.objectType == CanvasObjectType.socraticNote)
                Positioned(
                  right: 6,
                  top: 6,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onDelete,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 16,
                        color: k.inkMuted,
                      ),
                    ),
                  ),
                ),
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
                          object.copyWith(
                            width: width,
                            height: height,
                            data: isLatex
                                ? {...object.data, 'manual_size': true}
                                : object.data,
                          ),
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
      );

    final dragListenable = widget.selectionDragOffset;
    if (dragListenable != null) {
      return ValueListenableBuilder<Offset>(
        valueListenable: dragListenable,
        builder: (_, selDelta, child) => Positioned(
          left: (left + selDelta.dx).clamp(0.0, maxLeft),
          top: (top + selDelta.dy).clamp(0.0, maxTop),
          width: width,
          height: height,
          child: child!,
        ),
        child: contentWidget,
      );
    }

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: contentWidget,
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
