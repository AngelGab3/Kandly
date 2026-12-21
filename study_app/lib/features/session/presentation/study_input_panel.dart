import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/device_input_defaults.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../notebooks/data/lecture_audio_player.dart';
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
    this.onScratchpadDrawingChanged,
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
  final ValueChanged<bool>? onScratchpadDrawingChanged;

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

  late final LectureAudioPlayer _audioPlayer;
  StreamSubscription<int>? _audioPosSub;
  bool _isPlayingAudio = false;
  int _playbackPosMs = 0;
  int _playbackDurationMs = 0;

  @override
  void initState() {
    super.initState();
    _audioPlayer = LectureAudioPlayer.create();
    _audioPosSub = _audioPlayer.positionMsStream.listen((ms) {
      if (!mounted) return;
      setState(() {
        _playbackPosMs = ms;
        if (_audioPlayer.durationMs > 0) {
          _playbackDurationMs = _audioPlayer.durationMs;
        }
        _isPlayingAudio = _audioPlayer.isPlaying;
      });
    });
    widget.textController.addListener(_onInputChanged);
    widget.latexController.addListener(_onInputChanged);
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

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
    if (oldWidget.textController != widget.textController) {
      oldWidget.textController.removeListener(_onInputChanged);
      widget.textController.addListener(_onInputChanged);
    }
    if (oldWidget.latexController != widget.latexController) {
      oldWidget.latexController.removeListener(_onInputChanged);
      widget.latexController.addListener(_onInputChanged);
    }
    if (oldWidget.cardId != widget.cardId) {
      _resetAudioState();
      widget.onAudioChanged(null, null);
    }
  }

  void _resetAudioState() {
    _audioPlayer.pause();
    _recordedBytes = null;
    _recording = false;
    _elapsedSeconds = 0;
    _isPlayingAudio = false;
    _playbackPosMs = 0;
    _playbackDurationMs = 0;
    _recordTimer?.cancel();
  }

  @override
  void dispose() {
    widget.textController.removeListener(_onInputChanged);
    widget.latexController.removeListener(_onInputChanged);
    _recordTimer?.cancel();
    _audioPosSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _startRec({required bool viaHold}) async {
    final recorder = ref.read(voiceRecorderProvider);
    if (!recorder.isSupported || _recording) return;
    await _audioPlayer.pause();
    try {
      await recorder.start();
      if (!mounted) return;
      _recordTimer?.cancel();
      setState(() {
        _recording = true;
        _isPlayingAudio = false;
        _playbackPosMs = 0;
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
    final durationHintMs = math.max(_elapsedSeconds * 1000, 1000);
    setState(() {
      _recording = false;
      _pushToTalkHold = false;
      _recordedBytes = audio?.bytes;
      _isPlayingAudio = false;
      _playbackPosMs = 0;
      _playbackDurationMs = audio != null ? durationHintMs : 0;
    });
    widget.onAudioChanged(audio?.bytes, audio?.mimeType);
    if (audio != null) {
      await _audioPlayer.loadBytes(
        audio.bytes,
        audio.mimeType,
        durationMsHint: durationHintMs,
      );
      if (mounted && _audioPlayer.durationMs > 0) {
        setState(() => _playbackDurationMs = _audioPlayer.durationMs);
      }
    }
  }

  Future<void> _togglePlayAudio() async {
    if (_recordedBytes == null) return;
    if (_isPlayingAudio) {
      await _audioPlayer.pause();
      if (mounted) setState(() => _isPlayingAudio = false);
      return;
    }
    if (_playbackDurationMs > 0 && _playbackPosMs >= _playbackDurationMs - 80) {
      await _audioPlayer.seek(0);
    }
    await _audioPlayer.play();
    if (mounted) {
      setState(() {
        _isPlayingAudio = _audioPlayer.isPlaying;
        _playbackPosMs = _audioPlayer.currentPositionMs;
        if (_audioPlayer.durationMs > 0) {
          _playbackDurationMs = _audioPlayer.durationMs;
        }
      });
    }
  }

  Future<void> _seekAudio(int ms) async {
    await _audioPlayer.seek(ms);
    if (mounted) setState(() => _playbackPosMs = _audioPlayer.currentPositionMs);
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final compact = MediaQuery.sizeOf(context).width < 680;
    final hasPencil =
        widget.latexController.text.trim().isNotEmpty ||
        (widget.scratchpadKey.currentState?.hasStrokes ?? false);
    final hasVoice = _recordedBytes != null && _recordedBytes!.isNotEmpty;
    final hasText = widget.textController.text.trim().isNotEmpty;

    return KandlySurfaceCard(
      padding: EdgeInsets.all(compact ? 16 : 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SessionModeSelector(
            mode: _mode,
            confidence: widget.confidence,
            hasPencilContent: hasPencil,
            hasVoiceContent: hasVoice,
            hasTextContent: hasText,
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
                onStrokesChanged: _onInputChanged,
                onDrawingActiveChanged: widget.onScratchpadDrawingChanged,
              ),
              StudyVoicePane(
                recording: _recording,
                pushToTalkHold: _pushToTalkHold,
                elapsedSeconds: _elapsedSeconds,
                recordedBytes: _recordedBytes,
                isPlayingAudio: _isPlayingAudio,
                playbackPositionMs: _playbackPosMs,
                playbackDurationMs: _playbackDurationMs,
                onTogglePlayAudio: _togglePlayAudio,
                onSeekAudio: _seekAudio,
                onStartHold: () => _startRec(viaHold: true),
                onEndHold: _stopRec,
                onToggleTap: () =>
                    _recording ? _stopRec() : _startRec(viaHold: false),
                onClearAudio: () async {
                  await _audioPlayer.pause();
                  if (!mounted) return;
                  setState(() {
                    _recordedBytes = null;
                    _isPlayingAudio = false;
                    _playbackPosMs = 0;
                    _playbackDurationMs = 0;
                  });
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
