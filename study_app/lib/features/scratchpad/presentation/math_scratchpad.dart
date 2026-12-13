import 'dart:async';
import 'dart:ui' as ui;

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
  });

  final TextEditingController latexController;
  final String? cardId;
  final String contextHint;
  final bool? initialStylusOnly;
  final ValueChanged<String>? onLatexRecognized;

  @override
  ConsumerState<MathScratchpad> createState() => MathScratchpadState();
}

class MathScratchpadState extends ConsumerState<MathScratchpad> {
  final GlobalKey _canvasBoundaryKey = GlobalKey();
  final List<ScratchStroke> _strokes = [];
  ScratchStroke? _activeStroke;
  int _revision = 0;
  int _selectedColorIndex = 0;
  bool _autoConvert = true;
  late bool _stylusOnly;
  bool _recognizing = false;
  double? _lastConfidence;
  String? _errorMsg;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _stylusOnly =
        widget.initialStylusOnly ?? ref.read(defaultStylusOnlyProvider);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void clear() {
    _debounceTimer?.cancel();
    setState(() {
      _strokes.clear();
      _activeStroke = null;
      _revision++;
      _lastConfidence = null;
      _errorMsg = null;
    });
    widget.latexController.clear();
    widget.onLatexRecognized?.call('');
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    _debounceTimer?.cancel();
    setState(() {
      _strokes.removeLast();
      _revision++;
    });
    if (_autoConvert && _strokes.isNotEmpty) _scheduleAutoConvert();
  }

  void _scheduleAutoConvert() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted && _strokes.isNotEmpty && !_recognizing) convertToLatex();
    });
  }

  void _onDown(PointerDownEvent e, List<Color> palette) {
    if (!shouldAcceptPointer(e, stylusOnly: _stylusOnly)) return;
    _debounceTimer?.cancel();
    final stroke = ScratchStroke(
      color: palette[_selectedColorIndex % palette.length],
      baseWidth: 2.6,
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
  }

  void _onMove(PointerMoveEvent e) {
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

  void _onUp(PointerEvent _) {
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
    final palette = [k.inkPrimary, k.secondary, k.accent];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ScratchpadToolbar(
          palette: palette,
          selectedColorIndex: _selectedColorIndex,
          canUndoOrClear: _strokes.isNotEmpty,
          onSelectColor: (i) => setState(() => _selectedColorIndex = i),
          onUndo: _undo,
          onClear: clear,
        ),
        const SizedBox(height: 8),
        ScratchpadCanvasBox(
          boundaryKey: _canvasBoundaryKey,
          strokes: _strokes,
          revision: _revision,
          stylusOnly: _stylusOnly,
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
