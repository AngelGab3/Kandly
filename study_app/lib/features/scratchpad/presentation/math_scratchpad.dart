import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import 'scratch_models.dart';
import 'scratchpad_canvas_box.dart';
import 'scratchpad_latex_bar.dart';
import 'scratchpad_toolbar.dart';
import 'stroke_painter.dart';

class MathScratchpad extends ConsumerStatefulWidget {
  const MathScratchpad({
    super.key,
    required this.latexController,
    this.cardId,
    this.contextHint = '',
    this.initialStylusOnly,
    this.onLatexRecognized,
    this.onStrokesChanged,
    this.onDrawingActiveChanged,
  });

  final TextEditingController latexController;
  final String? cardId;
  final String contextHint;
  final bool? initialStylusOnly;
  final ValueChanged<String>? onLatexRecognized;
  final VoidCallback? onStrokesChanged;
  final ValueChanged<bool>? onDrawingActiveChanged;

  @override
  ConsumerState<MathScratchpad> createState() => MathScratchpadState();
}

class MathScratchpadState extends ConsumerState<MathScratchpad> {
  static const int _maxHistory = 30;
  static const List<double> _penWidths = [1.8, 2.8, 4.4];
  static const List<double> _highlighterWidths = [12.0, 18.0, 24.0];
  static const List<double> _eraserRadii = [14.0, 22.0, 32.0];

  final GlobalKey _canvasBoundaryKey = GlobalKey();
  List<ScratchStroke> _strokes = [];
  final List<List<ScratchStroke>> _undoStack = [];
  final List<List<ScratchStroke>> _redoStack = [];
  ScratchStroke? _activeStroke;
  int? _activePointerId;
  List<ScratchStroke>? _preEraseSnapshot;
  bool _erasedInGesture = false;
  bool _erasingGesture = false;
  Offset? _eraserCursor;

  ScratchTool _tool = ScratchTool.pen;
  ScratchPaperPattern _paperPattern = ScratchPaperPattern.grid;
  bool _expanded = false;
  int _selectedColorIndex = 0;
  int _selectedWidthIndex = 1;
  int _revision = 0;
  bool _autoConvert = true;
  late bool _stylusOnly;
  bool _recognizing = false;
  double? _lastConfidence;
  String? _errorMsg;
  Timer? _debounceTimer;

  bool get hasStrokes => _strokes.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _stylusOnly =
        widget.initialStylusOnly ?? ref.read(defaultStylusOnlyProvider);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    if (_activePointerId != null) {
      _activePointerId = null;
      widget.onDrawingActiveChanged?.call(false);
    }
    super.dispose();
  }

  List<ScratchStroke> _cloneStrokes(List<ScratchStroke> src) =>
      src.map((s) => s.clone()).toList();

  void _pushUndoSnapshot(List<ScratchStroke> snapshot) {
    _undoStack.add(snapshot);
    if (_undoStack.length > _maxHistory) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  void clear() {
    _debounceTimer?.cancel();
    final wasDrawing = _activePointerId != null;
    setState(() {
      _strokes = [];
      _undoStack.clear();
      _redoStack.clear();
      _activeStroke = null;
      _activePointerId = null;
      _erasingGesture = false;
      _erasedInGesture = false;
      _preEraseSnapshot = null;
      _eraserCursor = null;
      _revision++;
      _lastConfidence = null;
      _errorMsg = null;
    });
    if (wasDrawing) {
      widget.onDrawingActiveChanged?.call(false);
    }
    widget.latexController.clear();
    widget.onLatexRecognized?.call('');
    widget.onStrokesChanged?.call();
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _debounceTimer?.cancel();
    setState(() {
      _redoStack.add(_cloneStrokes(_strokes));
      _strokes = _undoStack.removeLast();
      _revision++;
    });
    widget.onStrokesChanged?.call();
    if (_autoConvert && _strokes.isNotEmpty) _scheduleAutoConvert();
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _debounceTimer?.cancel();
    setState(() {
      _undoStack.add(_cloneStrokes(_strokes));
      _strokes = _redoStack.removeLast();
      _revision++;
    });
    widget.onStrokesChanged?.call();
    if (_autoConvert && _strokes.isNotEmpty) _scheduleAutoConvert();
  }

  void _cyclePaperPattern() {
    const order = ScratchPaperPattern.values;
    final nextIdx = (order.indexOf(_paperPattern) + 1) % order.length;
    setState(() => _paperPattern = order[nextIdx]);
  }

  void _scheduleAutoConvert() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted && _strokes.isNotEmpty && !_recognizing) convertToLatex();
    });
  }

  double get _currentEraserRadius =>
      _eraserRadii[_selectedWidthIndex % _eraserRadii.length];

  void _eraseAt(Offset position) {
    final radius = _currentEraserRadius;
    final beforeLen = _strokes.length;
    _strokes.removeWhere((s) => strokeIntersectsPoint(s, position, radius));
    if (_strokes.length != beforeLen) {
      _erasedInGesture = true;
      _revision++;
    }
  }

  void _onDown(PointerDownEvent e, List<Color> palette) {
    if (!shouldAcceptPointer(e, stylusOnly: _stylusOnly)) return;
    if (_activePointerId != null) return;
    _debounceTimer?.cancel();
    _activePointerId = e.pointer;
    widget.onDrawingActiveChanged?.call(true);

    final isInvertedEraser = e.kind == PointerDeviceKind.invertedStylus;
    if (isInvertedEraser || _tool == ScratchTool.eraser) {
      _erasingGesture = true;
      _erasedInGesture = false;
      _preEraseSnapshot = _cloneStrokes(_strokes);
      setState(() {
        _eraserCursor = e.localPosition;
        _eraseAt(e.localPosition);
        _errorMsg = null;
      });
      return;
    }

    _pushUndoSnapshot(_cloneStrokes(_strokes));
    final isHighlighter = _tool == ScratchTool.highlighter;
    final baseWidth = isHighlighter
        ? _highlighterWidths[_selectedWidthIndex % _highlighterWidths.length]
        : _penWidths[_selectedWidthIndex % _penWidths.length];

    final stroke = ScratchStroke(
      color: palette[_selectedColorIndex % palette.length],
      baseWidth: baseWidth,
      opacity: isHighlighter ? 0.32 : 1.0,
      isHighlighter: isHighlighter,
      points: [
        ScratchPoint(
          x: e.localPosition.dx,
          y: e.localPosition.dy,
          pressure: extractPointerPressure(e),
        ),
      ],
    );
    setState(() {
      _activeStroke = stroke;
      _strokes.add(stroke);
      _revision++;
      _errorMsg = null;
    });
    widget.onStrokesChanged?.call();
  }

  void _onMove(PointerMoveEvent e) {
    if (_activePointerId != e.pointer) return;
    if (_erasingGesture) {
      setState(() {
        _eraserCursor = e.localPosition;
        _eraseAt(e.localPosition);
      });
      return;
    }
    final active = _activeStroke;
    if (active == null) return;
    setState(() {
      active.points.add(
        ScratchPoint(
          x: e.localPosition.dx,
          y: e.localPosition.dy,
          pressure: extractPointerPressure(e),
        ),
      );
      _revision++;
    });
  }

  void _onUp(PointerEvent e) {
    if (_activePointerId != e.pointer) return;
    _activePointerId = null;
    widget.onDrawingActiveChanged?.call(false);
    if (_erasingGesture) {
      if (_erasedInGesture && _preEraseSnapshot != null) {
        _pushUndoSnapshot(_preEraseSnapshot!);
        widget.onStrokesChanged?.call();
        if (_autoConvert && _strokes.isNotEmpty) _scheduleAutoConvert();
      }
      _erasingGesture = false;
      _erasedInGesture = false;
      _preEraseSnapshot = null;
      setState(() => _eraserCursor = null);
      return;
    }
    if (_activeStroke == null) return;
    _activeStroke = null;
    if (_autoConvert && _strokes.isNotEmpty) _scheduleAutoConvert();
  }

  Future<void> convertToLatex() async {
    if (_strokes.isEmpty || _recognizing) return;
    setState(() {
      _recognizing = true;
      _errorMsg = null;
    });
    try {
      final ctx = _canvasBoundaryKey.currentContext;
      final boundary = ctx?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('El lienzo aún no está listo para exportar.');
      }
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('No se pudo codificar el trazo en PNG.');
      }
      final result = await ref.read(backendRepositoryProvider).recognizePencil(
            pngBytes: byteData.buffer.asUint8List(),
            contextHint: widget.contextHint,
            cardId: widget.cardId,
            strokesJson: _strokes.map((s) => s.toJson()).toList(),
          );
      if (!mounted) return;
      widget.latexController.text = result.latex;
      widget.onLatexRecognized?.call(result.latex);
      setState(() {
        _lastConfidence = result.confidence;
        _recognizing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _recognizing = false;
        _errorMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final palette = [
      k.inkPrimary,
      k.secondary,
      k.accent,
      k.success,
      k.danger,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ScratchpadToolbar(
          activeTool: _tool,
          palette: palette,
          selectedColorIndex: _selectedColorIndex,
          selectedWidthIndex: _selectedWidthIndex,
          paperPattern: _paperPattern,
          expanded: _expanded,
          canUndo: _undoStack.isNotEmpty,
          canRedo: _redoStack.isNotEmpty,
          canClear: _strokes.isNotEmpty,
          onSelectTool: (t) => setState(() => _tool = t),
          onSelectColor: (i) => setState(() {
            _selectedColorIndex = i;
            if (_tool == ScratchTool.eraser) {
              _tool = ScratchTool.pen;
            }
          }),
          onSelectWidth: (w) => setState(() => _selectedWidthIndex = w),
          onCyclePaperPattern: _cyclePaperPattern,
          onToggleExpanded: () => setState(() => _expanded = !_expanded),
          onUndo: _undo,
          onRedo: _redo,
          onClear: clear,
        ),
        const SizedBox(height: 8),
        ScratchpadCanvasBox(
          boundaryKey: _canvasBoundaryKey,
          strokes: _strokes,
          revision: _revision,
          stylusOnly: _stylusOnly,
          paperPattern: _paperPattern,
          expanded: _expanded,
          activeTool: _tool,
          eraserCursor: _eraserCursor,
          eraserRadius: _currentEraserRadius,
          onPointerDown: (e) => _onDown(e, palette),
          onPointerMove: _onMove,
          onPointerEnd: _onUp,
        ),
        const SizedBox(height: 12),
        ScratchpadLatexBar(
          autoConvert: _autoConvert,
          stylusOnly: _stylusOnly,
          hasStrokes: _strokes.isNotEmpty,
          recognizing: _recognizing,
          lastConfidence: _lastConfidence,
          errorMsg: _errorMsg,
          latexController: widget.latexController,
          onToggleAutoConvert: (v) => setState(() => _autoConvert = v),
          onToggleStylusOnly: (v) => setState(() => _stylusOnly = v),
          onConvert: convertToLatex,
          onLatexEdited: () => setState(() {}),
        ),
      ],
    );
  }
}
