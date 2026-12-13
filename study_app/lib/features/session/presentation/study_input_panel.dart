import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../scratchpad/presentation/math_scratchpad.dart';

class StudyInputPanel extends ConsumerStatefulWidget {
  const StudyInputPanel({
    super.key,
    required this.cardId,
    required this.cardTitle,
    required this.textController,
    required this.latexController,
    required this.scratchpadKey,
    required this.hasConfidence,
    required this.submitting,
    required this.attemptCount,
    this.isCompact = false,
    required this.onSubmit,
    required this.onError,
  });

  final String cardId;
  final String cardTitle;
  final TextEditingController textController;
  final TextEditingController latexController;
  final GlobalKey<MathScratchpadState> scratchpadKey;
  final bool hasConfidence;
  final bool submitting;
  final int attemptCount;
  final bool isCompact;
  final Future<void> Function(Uint8List? audioBytes, String? audioMimeType) onSubmit;
  final ValueChanged<String> onError;

  @override
  ConsumerState<StudyInputPanel> createState() => _StudyInputPanelState();
}

class _StudyInputPanelState extends ConsumerState<StudyInputPanel> {
  bool _recording = false;
  bool _pushToTalkHold = false;
  Uint8List? _recordedBytes;
  String? _recordedMime;
  int _mobileTabIndex = 0; // 0: Texto/Voz, 1: Pizarrón
  int _elapsedSeconds = 0;
  Timer? _recordTimer;

  @override
  void didUpdateWidget(covariant StudyInputPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cardId != widget.cardId) {
      _recordedBytes = null;
      _recordedMime = null;
      _recording = false;
      _elapsedSeconds = 0;
      _recordTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    super.dispose();
  }

  Future<void> _startRec({required bool viaHold}) async {
    final recorder = ref.read(voiceRecorderProvider);
    if (!recorder.isSupported || _recording) return;
    try {
      await recorder.start();
      if (!mounted) return;
      _recordTimer?.cancel();
      setState(() {
        _recording = true;
        _pushToTalkHold = viaHold;
        _elapsedSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && _recording) {
          setState(() => _elapsedSeconds++);
        }
      });
    } catch (e) {
      widget.onError('No se pudo activar el micrófono: $e');
    }
  }

  Future<void> _stopRec() async {
    final recorder = ref.read(voiceRecorderProvider);
    if (!_recording) return;
    _recordTimer?.cancel();
    final audio = await recorder.stop();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _pushToTalkHold = false;
      _recordedBytes = audio?.bytes;
      _recordedMime = audio?.mimeType;
    });
  }

  Widget _buildVoiceAndTextCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '2. Tu Explicación (Voz, Texto o Trazos)',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: widget.textController,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'Explica la definición o idea con tus palabras (español o inglés)...',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                GestureDetector(
                  onLongPressStart: (_) => _startRec(viaHold: true),
                  onLongPressEnd: (_) {
                    if (_pushToTalkHold) _stopRec();
                  },
                  child: Semantics(
                    button: true,
                    label: _recording
                        ? 'Detener grabación de voz'
                        : 'Grabar voz (toque o mantener pulsado)',
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _recording ? _stopRec() : _startRec(viaHold: false),
                      icon: Icon(_recording ? Icons.stop_circle : Icons.mic),
                      label: Text(
                        _recording
                            ? 'Detener (${_elapsedSeconds}s)'
                            : 'Mantén o toca para hablar',
                      ),
                    ),
                  ),
                ),
                if (_recordedBytes != null && !_recording)
                  Chip(
                    label: Text(
                      'Audio listo (${(_recordedBytes!.lengthInBytes / 1024).round()} KB)',
                    ),
                    onDeleted: () => setState(() {
                      _recordedBytes = null;
                      _recordedMime = null;
                    }),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scratchpad = MathScratchpad(
      key: widget.scratchpadKey,
      latexController: widget.latexController,
      cardId: widget.cardId,
      contextHint: widget.cardTitle,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.isCompact) ...[
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Texto / Voz'), icon: Icon(Icons.mic_none)),
              ButtonSegment(value: 1, label: Text('Pizarrón'), icon: Icon(Icons.draw_outlined)),
            ],
            selected: {_mobileTabIndex},
            onSelectionChanged: (s) => setState(() => _mobileTabIndex = s.first),
          ),
          const SizedBox(height: 12),
          if (_mobileTabIndex == 0) _buildVoiceAndTextCard(theme) else scratchpad,
        ] else ...[
          _buildVoiceAndTextCard(theme),
          const SizedBox(height: 14),
          scratchpad,
        ],
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: widget.hasConfidence && !widget.submitting
              ? () => widget.onSubmit(_recordedBytes, _recordedMime)
              : null,
          icon: widget.submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                )
              : const Icon(Icons.send_rounded),
          label: Text(
            !widget.hasConfidence
                ? 'Selecciona Confianza [1 · 2 · 3] para evaluar'
                : widget.attemptCount == 2
                    ? 'Enviar segundo intento'
                    : 'Evaluar explicación',
          ),
        ),
      ],
    );
  }
}
