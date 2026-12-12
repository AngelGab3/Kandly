import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/study_models.dart';
import '../services/backend_service.dart';
import '../services/voice_recorder.dart';
import '../theme/editorial_theme.dart';
import '../widgets/graphic_zoom_viewer.dart';
import '../widgets/math_markdown_text.dart';
import '../widgets/math_scratchpad.dart';
import 'settings_dialog.dart';

class StudySessionScreen extends StatefulWidget {
  const StudySessionScreen({
    super.key,
    required this.backend,
    this.voiceRecorder,
  });

  final StudyBackend backend;
  final VoiceRecorder? voiceRecorder;

  @override
  State<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends State<StudySessionScreen> {
  final TextEditingController _textCtrl = TextEditingController();
  final TextEditingController _latexCtrl = TextEditingController();
  final GlobalKey<MathScratchpadState> _scratchpadKey =
      GlobalKey<MathScratchpadState>();

  late final VoiceRecorder _recorder;

  List<StudyCard> _cards = [];
  int _currentIndex = 0;
  bool _loading = true;
  bool _isOffline = false;
  String? _loadError;

  int? _confidence;
  int _attemptCount = 1;
  bool _submitting = false;
  String? _evalError;
  EvaluationResult? _evaluation;
  String? _activeSocraticQuestion;
  int? _selectedRating;
  String? _nextDueText;

  bool _isRecording = false;
  Uint8List? _recordedAudioBytes;
  String? _recordedAudioMime;

  @override
  void initState() {
    super.initState();
    _recorder = widget.voiceRecorder ?? createVoiceRecorder();
    _loadCards();
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _latexCtrl.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _loadCards() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final res = await widget.backend.fetchCards();
      if (!mounted) return;
      setState(() {
        _cards = res.cards;
        _isOffline = res.isOffline;
        _currentIndex = 0;
        _loading = false;
      });
      _resetCardInteraction();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _resetCardInteraction() {
    _textCtrl.clear();
    _latexCtrl.clear();
    _scratchpadKey.currentState?.clear();
    setState(() {
      _confidence = null;
      _attemptCount = 1;
      _submitting = false;
      _evalError = null;
      _evaluation = null;
      _activeSocraticQuestion = null;
      _selectedRating = null;
      _nextDueText = null;
      _recordedAudioBytes = null;
      _recordedAudioMime = null;
    });
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final rec = await _recorder.stop();
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        if (rec != null) {
          _recordedAudioBytes = rec.bytes;
          _recordedAudioMime = rec.mimeType;
        }
      });
      return;
    }

    try {
      await _recorder.start();
      if (!mounted) return;
      setState(() {
        _isRecording = true;
        _evalError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        _evalError = 'Micrófono no disponible: $e';
      });
    }
  }

  bool get _canSubmit {
    if (_submitting || _confidence == null || _cards.isEmpty) return false;
    if (_evaluation?.isCompleted == true) return false;
    return _textCtrl.text.trim().isNotEmpty ||
        _latexCtrl.text.trim().isNotEmpty ||
        _recordedAudioBytes != null;
  }

  Future<void> _submitAnswer() async {
    if (!_canSubmit) return;
    final card = _cards[_currentIndex];
    setState(() {
      _submitting = true;
      _evalError = null;
    });

    try {
      final res = await widget.backend.evaluateAnswer(
        cardId: card.id,
        confidenceLevel: _confidence!,
        attemptCount: _attemptCount,
        studentText: _textCtrl.text.trim(),
        scratchpadLatex: _latexCtrl.text.trim(),
        audioBytes: _recordedAudioBytes,
        audioMimeType: _recordedAudioMime,
        priorSocraticQuestion: _activeSocraticQuestion,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _evaluation = res;
        if (res.isCompleted) {
          _selectedRating = res.suggestedRating;
          _nextDueText = res.nextDue;
        } else {
          _attemptCount = 2;
          _activeSocraticQuestion = res.socraticQuestion;
          _recordedAudioBytes = null;
          _recordedAudioMime = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _evalError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _overrideRating(int rating) async {
    if (_cards.isEmpty) return;
    final card = _cards[_currentIndex];
    setState(() => _selectedRating = rating);
    try {
      final updatedDue = await widget.backend.overrideRating(
        cardId: card.id,
        rating: rating,
      );
      if (!mounted) return;
      if (updatedDue != null) {
        setState(() => _nextDueText = updatedDue);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _evalError = 'No se pudo actualizar calificación FSRS: $e';
      });
    }
  }

  void _nextCard() {
    if (_cards.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex + 1) % _cards.length;
    });
    _resetCardInteraction();
  }

  Future<void> _openSettings() async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => SettingsDialog(backend: widget.backend),
    );
    if (changed == true) {
      await _loadCards();
    }
  }

  String _archetypeLabel(String archetype) {
    return switch (archetype) {
      'oral_synthesis' => 'Efecto Protégé',
      'hypothesis_breaker' => 'Ruptura de Hipótesis',
      'visual_prediction' => 'Predicción Gráfica',
      'semantic_bridge' => 'Puente Interdisciplinar',
      _ => archetype,
    };
  }

  String _subjectLabel(String subject) {
    return switch (subject) {
      'physics' => 'Física',
      'mathematics' => 'Matemáticas',
      'computer_science' => 'Computación',
      _ => 'Interdisciplinario',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isCloud = widget.backend.config.mode == BackendMode.supabaseCloud;
    final statusLabel = _isOffline
        ? 'Offline (caché)'
        : (isCloud ? 'Supabase 24/7' : 'Mac Local');
    final statusColor = _isOffline
        ? EditorialColors.grayMuted
        : (isCloud ? EditorialColors.navyAcc : EditorialColors.successGreen);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 10,
              height: 22,
              decoration: BoxDecoration(
                color: EditorialColors.orangeAcc,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Kandly',
              style: TextStyle(
                fontFamily: 'Georgia',
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
            const SizedBox(width: 12),
            if (_cards.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: EditorialColors.orangeBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: EditorialColors.orangeAcc.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  'Tarjeta ${_currentIndex + 1} de ${_cards.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: EditorialColors.orangeAcc,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 8, color: statusColor),
                const SizedBox(width: 6),
                Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sincronizar tarjetas',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _loadCards,
          ),
          IconButton(
            tooltip: 'Configuración de conexión',
            icon: const Icon(Icons.tune),
            onPressed: _openSettings,
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.5),
          child: Container(
            height: 1.5,
            color: EditorialColors.orangeAcc.withValues(alpha: 0.6),
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off,
                  size: 42, color: EditorialColors.grayMuted),
              const SizedBox(height: 12),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _loadCards,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_cards.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book_outlined,
                  size: 46, color: EditorialColors.orangeAcc),
              const SizedBox(height: 12),
              const Text(
                'No hay tarjetas activas cargadas todavía.',
                style: TextStyle(fontFamily: 'Georgia', fontSize: 18),
              ),
              const SizedBox(height: 8),
              const Text(
                'Inicia `studio_worker serve-local` en tu Mac o configura tu proyecto Supabase en Configuración.',
                textAlign: TextAlign.center,
                style: TextStyle(color: EditorialColors.grayMuted),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _openSettings,
                icon: const Icon(Icons.tune),
                label: const Text('Abrir Configuración'),
              ),
            ],
          ),
        ),
      );
    }

    final card = _cards[_currentIndex];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;
        if (wide) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1320),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: _buildPromptAndSynthesisColumn(card)),
                    const SizedBox(width: 20),
                    Expanded(flex: 10, child: _buildResponseColumn(card)),
                  ],
                ),
              ),
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPromptAndSynthesisColumn(card),
              const SizedBox(height: 16),
              _buildResponseColumn(card),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPromptAndSynthesisColumn(StudyCard card) {
    final eval = _evaluation;
    final showBack = eval?.isCompleted == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _pill(
                      _subjectLabel(card.subjectArea).toUpperCase(),
                      EditorialColors.orangeAcc,
                      EditorialColors.orangeBg,
                    ),
                    _pill(
                      _archetypeLabel(card.archetype),
                      EditorialColors.navyAcc,
                      EditorialColors.navyAcc.withValues(alpha: 0.08),
                    ),
                    _pill(
                      card.language.toUpperCase(),
                      EditorialColors.grayMuted,
                      EditorialColors.grayMuted.withValues(alpha: 0.12),
                    ),
                    if (card.notebookTitle.isNotEmpty)
                      Text(
                        '· ${card.notebookTitle}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: EditorialColors.grayMuted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  card.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Container(
                  height: 1.5,
                  color: EditorialColors.orangeAcc.withValues(alpha: 0.65),
                ),
                const SizedBox(height: 14),
                MathMarkdownText(card.promptLatex),
                if (card.preferredFrontGraphicUrl != null) ...[
                  const SizedBox(height: 14),
                  GraphicZoomViewer(
                    backend: widget.backend,
                    graphicUrl: card.preferredFrontGraphicUrl!,
                    engineLabel: card.graphicEngine,
                    caption: 'Planteamiento visual',
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showBack && eval != null) ...[
          const SizedBox(height: 16),
          if (eval.hypercorrectionTriggered) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: EditorialColors.dangerRed.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: EditorialColors.dangerRed.withValues(alpha: 0.45),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.bolt, color: EditorialColors.dangerRed, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hipercorrección activada (Confianza 3 con fallo conceptual): se agendará un contraejemplo visual específico para reforzar esta distinción.',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: EditorialColors.dangerRed,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          _buildRubricEvaluationCard(card, eval),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: EditorialColors.orangeBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: EditorialColors.orangeAcc.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Síntesis Formal',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: EditorialColors.orangeAcc,
                  ),
                ),
                const SizedBox(height: 8),
                MathMarkdownText(
                  eval.formalSynthesisLatex ?? card.formalSynthesisLatex,
                ),
              ],
            ),
          ),
          if (card.preferredBackGraphicUrl != null) ...[
            const SizedBox(height: 14),
            GraphicZoomViewer(
              backend: widget.backend,
              graphicUrl: card.preferredBackGraphicUrl!,
              engineLabel: card.graphicEngine,
              caption: 'Diagrama editorial de síntesis',
              maxHeight: 320,
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildRubricEvaluationCard(StudyCard card, EvaluationResult eval) {
    final byId = {for (final r in eval.propositionResults) r.id: r};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Desglose de Rúbrica Atómica',
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: EditorialColors.navyAcc,
              ),
            ),
            if (eval.feedback.isNotEmpty) ...[
              const SizedBox(height: 8),
              MathMarkdownText(
                eval.feedback,
                textStyle: const TextStyle(
                  fontSize: 14,
                  color: EditorialColors.blackMain,
                ),
              ),
            ],
            const SizedBox(height: 10),
            for (final prop in card.atomicRubric.propositions) ...[
              Builder(
                builder: (context) {
                  final res = byId[prop.id];
                  final st = res?.status ?? 'missing';
                  final (icon, color) = switch (st) {
                    'covered' => (
                      Icons.check_circle,
                      EditorialColors.successGreen,
                    ),
                    'partial' => (
                      Icons.timelapse,
                      EditorialColors.orangeAcc,
                    ),
                    _ => (Icons.cancel_outlined, EditorialColors.dangerRed),
                  };
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 18, color: color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              MathMarkdownText(
                                prop.statement,
                                textStyle: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (res != null && res.note.isNotEmpty)
                                Text(
                                  res.note,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: EditorialColors.grayMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResponseColumn(StudyCard card) {
    final eval = _evaluation;
    final completed = eval?.isCompleted == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '1. Calibración Metacognitiva',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: EditorialColors.navyAcc,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Antes de responder, indica qué tan seguro estás de dominar este concepto:',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: EditorialColors.grayMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final entry in const [
                      (1, '1 · Dudo'),
                      (2, '2 · Probable'),
                      (3, '3 · Seguro'),
                    ])
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: entry.$1 < 3 ? 8 : 0,
                          ),
                          child: ChoiceChip(
                            label: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(entry.$2),
                              ),
                            ),
                            selected: _confidence == entry.$1,
                            selectedColor: EditorialColors.orangeAcc
                                .withValues(alpha: 0.18),
                            side: BorderSide(
                              color: _confidence == entry.$1
                                  ? EditorialColors.orangeAcc
                                  : EditorialColors.grayMuted
                                      .withValues(alpha: 0.35),
                            ),
                            labelStyle: TextStyle(
                              fontWeight: _confidence == entry.$1
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _confidence == entry.$1
                                  ? EditorialColors.orangeAcc
                                  : EditorialColors.blackMain,
                            ),
                            onSelected: completed
                                ? null
                                : (_) => setState(() => _confidence = entry.$1),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (eval != null && !eval.isCompleted && _activeSocraticQuestion != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: EditorialColors.navyAcc.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: EditorialColors.navyAcc.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.psychology_alt,
                        size: 19, color: EditorialColors.navyAcc),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Repregunta Socrática (Intento 2 de 2)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: EditorialColors.navyAcc,
                        ),
                      ),
                    ),
                  ],
                ),
                if (eval.feedback.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    eval.feedback,
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ],
                const SizedBox(height: 8),
                MathMarkdownText(
                  _activeSocraticQuestion!,
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: EditorialColors.navyAcc,
                  ),
                ),
              ],
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '2. Tu Explicación (Voz, Texto o Trazos)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: EditorialColors.navyAcc,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _textCtrl,
                  enabled: !completed,
                  minLines: 2,
                  maxLines: 5,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText:
                        'Explica la definición o idea con tus palabras (español o inglés)...',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: completed ? null : _toggleRecording,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _isRecording
                            ? EditorialColors.dangerRed
                            : EditorialColors.navyAcc,
                        side: BorderSide(
                          color: _isRecording
                              ? EditorialColors.dangerRed
                              : EditorialColors.navyAcc.withValues(alpha: 0.45),
                        ),
                      ),
                      icon: Icon(_isRecording ? Icons.stop : Icons.mic),
                      label: Text(
                        _isRecording
                            ? 'Detener grabación'
                            : 'Grabar explicación oral',
                      ),
                    ),
                    if (_recordedAudioBytes != null)
                      Chip(
                        avatar: const Icon(Icons.graphic_eq, size: 16),
                        label: Text(
                          'Audio listo (${(_recordedAudioBytes!.length / 1024).toStringAsFixed(1)} KB)',
                        ),
                        onDeleted: completed
                            ? null
                            : () => setState(() {
                                  _recordedAudioBytes = null;
                                  _recordedAudioMime = null;
                                }),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        MathScratchpad(
          key: _scratchpadKey,
          backend: widget.backend,
          latexController: _latexCtrl,
          cardId: card.id,
          contextHint: card.title,
          onLatexRecognized: (_) => setState(() {}),
        ),
        if (_evalError != null) ...[
          const SizedBox(height: 10),
          Text(
            _evalError!,
            style: const TextStyle(
              color: EditorialColors.dangerRed,
              fontSize: 13,
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (!completed)
          ElevatedButton.icon(
            onPressed: _canSubmit ? _submitAnswer : null,
            icon: _submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded, size: 18),
            label: Text(
              _submitting
                  ? 'Evaluando con rúbrica atómica...'
                  : (_confidence == null
                      ? 'Selecciona Confianza [1 · 2 · 3] para evaluar'
                      : (_attemptCount == 1
                          ? 'Evaluar respuesta'
                          : 'Enviar segundo intento (2/2)')),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      const Text(
                        'Calificación FSRS',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: EditorialColors.navyAcc,
                        ),
                      ),
                      if (_nextDueText != null)
                        const Text(
                          'Próximo repaso programado',
                          style: TextStyle(
                            fontSize: 12,
                            color: EditorialColors.grayMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final opt in const [
                        (1, '1 · Otra vez'),
                        (2, '2 · Difícil'),
                        (3, '3 · Bien'),
                        (4, '4 · Fácil'),
                      ])
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: opt.$1 < 4 ? 6 : 0),
                            child: ChoiceChip(
                              label: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    opt.$2,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              selected: _selectedRating == opt.$1,
                              selectedColor: EditorialColors.orangeAcc
                                  .withValues(alpha: 0.2),
                              onSelected: (_) => _overrideRating(opt.$1),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _nextCard,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Siguiente tarjeta'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _pill(String label, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
