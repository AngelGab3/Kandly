import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../scratchpad/presentation/math_scratchpad.dart';
import 'study_voice_text_card.dart';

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
  int _mobileTabIndex = 0;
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
        if (mounted && _recording) setState(() => _elapsedSeconds++);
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

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final voiceCard = StudyVoiceAndTextCard(
      textController: widget.textController,
      recording: _recording,
      pushToTalkHold: _pushToTalkHold,
      elapsedSeconds: _elapsedSeconds,
      recordedBytes: _recordedBytes,
      onStartHold: () => _startRec(viaHold: true),
      onEndHold: _stopRec,
      onToggleTap: () => _recording ? _stopRec() : _startRec(viaHold: false),
      onClearAudio: () => setState(() {
        _recordedBytes = null;
        _recordedMime = null;
      }),
    );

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
          if (_mobileTabIndex == 0) voiceCard else scratchpad,
        ] else ...[
          voiceCard,
          const SizedBox(height: 16),
          scratchpad,
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: widget.hasConfidence && !widget.submitting
              ? () => widget.onSubmit(_recordedBytes, _recordedMime)
              : null,
          icon: widget.submitting
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: k.onAccent,
                  ),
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
