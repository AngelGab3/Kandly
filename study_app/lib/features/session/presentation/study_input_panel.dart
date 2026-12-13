import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/device_input_defaults.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../scratchpad/presentation/math_scratchpad.dart';
import 'session_mode_selector.dart';
import 'session_step.dart';
import 'study_voice_text_card.dart';

class StudyInputPanel extends ConsumerStatefulWidget {
  const StudyInputPanel({
    super.key,
    required this.cardId,
    required this.cardTitle,
    required this.confidence,
    required this.textController,
    required this.latexController,
    required this.scratchpadKey,
    required this.onChangeConfidence,
    required this.onAudioChanged,
    required this.onError,
  });

  final String cardId;
  final String cardTitle;
  final int? confidence;
  final TextEditingController textController;
  final TextEditingController latexController;
  final GlobalKey<MathScratchpadState> scratchpadKey;
  final VoidCallback onChangeConfidence;
  final void Function(Uint8List? audioBytes, String? audioMimeType)
      onAudioChanged;
  final ValueChanged<String> onError;

  @override
  ConsumerState<StudyInputPanel> createState() => _StudyInputPanelState();
}

class _StudyInputPanelState extends ConsumerState<StudyInputPanel> {
  AnswerInputMode _mode = AnswerInputMode.text;
  bool _modeInitialized = false;
  bool _recording = false;
  bool _pushToTalkHold = false;
  Uint8List? _recordedBytes;
  int _elapsedSeconds = 0;
  Timer? _recordTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_modeInitialized) {
      _modeInitialized = true;
      _mode = shouldDefaultToPencil(context)
          ? AnswerInputMode.pencil
          : AnswerInputMode.text;
    }
  }

  @override
  void didUpdateWidget(covariant StudyInputPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cardId != widget.cardId) {
      _recordedBytes = null;
      _recording = false;
      _elapsedSeconds = 0;
      _recordTimer?.cancel();
      widget.onAudioChanged(null, null);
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
    });
    widget.onAudioChanged(audio?.bytes, audio?.mimeType);
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final compact = MediaQuery.sizeOf(context).width < 680;

    return KandlySurfaceCard(
      padding: EdgeInsets.all(compact ? 16 : 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SessionModeSelector(
            mode: _mode,
            confidence: widget.confidence,
            onModeChanged: (m) => setState(() => _mode = m),
            onChangeConfidence: widget.onChangeConfidence,
          ),
          const SizedBox(height: 16),
          Divider(color: k.borderSubtle),
          const SizedBox(height: 16),
          IndexedStack(
            index: _mode.index,
            children: [
              MathScratchpad(
                key: widget.scratchpadKey,
                latexController: widget.latexController,
                cardId: widget.cardId,
                contextHint: widget.cardTitle,
              ),
              StudyVoicePane(
                recording: _recording,
                pushToTalkHold: _pushToTalkHold,
                elapsedSeconds: _elapsedSeconds,
                recordedBytes: _recordedBytes,
                onStartHold: () => _startRec(viaHold: true),
                onEndHold: _stopRec,
                onToggleTap: () =>
                    _recording ? _stopRec() : _startRec(viaHold: false),
                onClearAudio: () {
                  setState(() => _recordedBytes = null);
                  widget.onAudioChanged(null, null);
                },
              ),
              StudyTextPane(textController: widget.textController),
            ],
          ),
        ],
      ),
    );
  }
}
