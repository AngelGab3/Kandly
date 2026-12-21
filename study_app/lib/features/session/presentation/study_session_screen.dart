import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../../core/widgets/paper_grain_overlay.dart';
import '../../review/presentation/confidence_stamp_bar.dart';
import '../../review/presentation/formal_synthesis_card.dart';
import '../../review/presentation/hypercorrection_banner.dart';
import '../../review/presentation/rubric_breakdown_card.dart';
import '../../scratchpad/presentation/math_scratchpad.dart';
import '../domain/study_models.dart';
import 'concept_prompt_card.dart';
import 'math_markdown_text.dart';
import 'session_bottom_bar.dart';
import 'session_controller.dart';
import 'session_empty_queue_body.dart';
import 'session_step.dart';
import 'session_step_indicator.dart';
import 'study_input_panel.dart';
import 'writing_pencil_loader.dart';

class StudySessionScreen extends ConsumerStatefulWidget {
  const StudySessionScreen({super.key, this.focusCardId});

  final String? focusCardId;

  @override
  ConsumerState<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends ConsumerState<StudySessionScreen> {
  final _textCtrl = TextEditingController();
  final _latexCtrl = TextEditingController();
  final _scratchpadKey = GlobalKey<MathScratchpadState>();

  String? _lastCardId;
  SessionStep _step = SessionStep.question;
  Uint8List? _audioBytes;
  String? _audioMime;
  bool _compactQuestionExpanded = false;
  bool _scratchpadDrawing = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(sessionControllerProvider.notifier)
          .loadQueue(focusCardId: widget.focusCardId);
    });
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _latexCtrl.dispose();
    super.dispose();
  }

  void _resetForCard(String cardId) {
    if (_lastCardId == cardId) return;
    _lastCardId = cardId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _textCtrl.clear();
      _latexCtrl.clear();
      _scratchpadKey.currentState?.clear();
      setState(() {
        _step = SessionStep.question;
        _audioBytes = null;
        _audioMime = null;
        _compactQuestionExpanded = false;
        _scratchpadDrawing = false;
      });
    });
  }

  void _submitCurrentAnswer() {
    ref.read(sessionControllerProvider.notifier).submitAnswer(
          studentText: _textCtrl.text,
          scratchpadLatex: _latexCtrl.text,
          audioBytes: _audioBytes,
          audioMimeType: _audioMime,
        );
  }

  KeyEventResult _handleKeyEvent(KeyEvent event, StudySessionState s) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final inEditable =
        FocusManager.instance.primaryFocus?.context?.widget is EditableText;
    final ctrl = ref.read(sessionControllerProvider.notifier);

    if (!inEditable && !s.isCardCompleted && s.currentCard != null) {
      final keyMap = {
        LogicalKeyboardKey.digit1: 1,
        LogicalKeyboardKey.digit2: 2,
        LogicalKeyboardKey.digit3: 3,
      };
      final conf = keyMap[event.logicalKey];
      if (conf != null) {
        HapticFeedback.selectionClick();
        ctrl.selectConfidence(conf);
        if (_step == SessionStep.question) {
          setState(() => _step = SessionStep.confidence);
        }
        return KeyEventResult.handled;
      }
    }

    final metaOrCtrl = HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed;
    if (metaOrCtrl &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        !s.isCardCompleted &&
        s.confidence != null &&
        !s.submitting) {
      _submitCurrentAnswer();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sessionControllerProvider);
    final ctrl = ref.read(sessionControllerProvider.notifier);
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    ref.listen<StudySessionState>(sessionControllerProvider, (prev, next) {
      if (!(prev?.completed ?? false) && next.completed) {
        context.go('/session/summary', extra: next.toOutcome());
        return;
      }
      if (!(prev?.isCardCompleted ?? false) && next.isCardCompleted) {
        setState(() => _step = SessionStep.result);
      } else if (!(prev?.isWaitingFollowup ?? false) &&
          next.isWaitingFollowup) {
        setState(() => _step = SessionStep.answer);
      }
    });

    final card = s.currentCard;
    if (card != null) _resetForCard(card.id);

    final effectiveStep = s.isCardCompleted ? SessionStep.result : _step;

    return PaperGrainOverlay(
      child: Focus(
        autofocus: true,
        onKeyEvent: (_, event) => _handleKeyEvent(event, s),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              SessionTopBar(
                currentIndex: s.currentIndex,
                totalCount: s.queue.length,
                step: effectiveStep,
                isOffline: s.isOffline,
                onBack: () => context.go('/'),
              ),
              Expanded(
                child: s.loading
                    ? const Center(child: CircularProgressIndicator())
                    : card == null
                        ? SessionEmptyQueueBody(onBack: () => context.go('/'))
                        : AnimatedSwitcher(
                            duration: disableMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeOutCubic,
                            child: KeyedSubtree(
                              key: ValueKey('${card.id}_${effectiveStep.name}'),
                              child: _SessionStepBody(
                                step: effectiveStep,
                                state: s,
                                card: card,
                                compactQuestionExpanded:
                                    _compactQuestionExpanded,
                                onToggleCompactQuestion: () => setState(
                                  () => _compactQuestionExpanded =
                                      !_compactQuestionExpanded,
                                ),
                                onSelectConfidence: ctrl.selectConfidence,
                                onChangeConfidence: () => setState(
                                  () => _step = SessionStep.confidence,
                                ),
                                textController: _textCtrl,
                                latexController: _latexCtrl,
                                scratchpadKey: _scratchpadKey,
                                onAudioChanged: (bytes, mime) {
                                  _audioBytes = bytes;
                                  _audioMime = mime;
                                },
                                onError: (msg) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(msg)),
                                  );
                                },
                                scratchpadDrawing: _scratchpadDrawing,
                                onScratchpadDrawingChanged: (v) {
                                  if (mounted && _scratchpadDrawing != v) {
                                    setState(() => _scratchpadDrawing = v);
                                  }
                                },
                              ),
                            ),
                          ),
              ),
            ],
          ),
          bottomNavigationBar: (!s.loading && card != null)
              ? SessionBottomBar(
                  step: effectiveStep,
                  state: s,
                  onContinueFromQuestion: () =>
                      setState(() => _step = SessionStep.confidence),
                  onBackToQuestion: () =>
                      setState(() => _step = SessionStep.question),
                  onContinueToAnswer: () =>
                      setState(() => _step = SessionStep.answer),
                  onBackToConfidence: () =>
                      setState(() => _step = SessionStep.confidence),
                  onSubmitAnswer: _submitCurrentAnswer,
                  onSkipToSelfReview: ctrl.skipToSelfReview,
                  onRate: ctrl.overrideRating,
                  onNextCard: ctrl.advanceOrFinish,
                )
              : null,
        ),
      ),
    );
  }
}

class _SessionStepBody extends StatelessWidget {
  const _SessionStepBody({
    required this.step,
    required this.state,
    required this.card,
    required this.compactQuestionExpanded,
    required this.onToggleCompactQuestion,
    required this.onSelectConfidence,
    required this.onChangeConfidence,
    required this.textController,
    required this.latexController,
    required this.scratchpadKey,
    required this.onAudioChanged,
    required this.onError,
    this.scratchpadDrawing = false,
    this.onScratchpadDrawingChanged,
  });

  final SessionStep step;
  final StudySessionState state;
  final StudyCard card;
  final bool compactQuestionExpanded;
  final VoidCallback onToggleCompactQuestion;
  final ValueChanged<int> onSelectConfidence;
  final VoidCallback onChangeConfidence;
  final TextEditingController textController;
  final TextEditingController latexController;
  final GlobalKey<MathScratchpadState> scratchpadKey;
  final void Function(Uint8List?, String?) onAudioChanged;
  final ValueChanged<String> onError;
  final bool scratchpadDrawing;
  final ValueChanged<bool>? onScratchpadDrawingChanged;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isRegular = constraints.maxWidth >= 900;
        final pad = isRegular ? 28.0 : 16.0;

        if (step == SessionStep.question) {
          return SingleChildScrollView(
            padding: EdgeInsets.all(pad),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: ConceptPromptCard(card: card),
              ),
            ),
          );
        }

        if (step == SessionStep.confidence) {
          final confCard = ConfidenceStampBar(
            selectedConfidence: state.confidence,
            enabled: !state.isCardCompleted,
            onSelect: onSelectConfidence,
          );
          if (isRegular) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1220),
                child: Padding(
                  padding: EdgeInsets.all(pad),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 48,
                        child: SingleChildScrollView(
                          child: ConceptPromptCard(card: card, compact: true),
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 52,
                        child: Center(
                          child: SingleChildScrollView(child: confCard),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return SingleChildScrollView(
            padding: EdgeInsets.all(pad),
            physics: scratchpadDrawing
                ? const NeverScrollableScrollPhysics()
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CompactQuestionSummary(
                  card: card,
                  expanded: compactQuestionExpanded,
                  onToggle: onToggleCompactQuestion,
                ),
                const SizedBox(height: 16),
                confCard,
              ],
            ),
          );
        }

        if (step == SessionStep.answer) {
          final answerColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.submitting) ...[
                const EvaluatingAnswerCard(),
                const SizedBox(height: 16),
              ],
              if (state.isWaitingFollowup && !state.submitting) ...[
                _SocraticFollowupCard(
                  question: state.evaluation!.socraticQuestion!,
                ),
                const SizedBox(height: 16),
              ],
              IgnorePointer(
                ignoring: state.submitting,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: state.submitting ? 0.45 : 1.0,
                  child: StudyInputPanel(
                    cardId: card.id,
                    cardTitle: card.title,
                    confidence: state.confidence,
                    textController: textController,
                    latexController: latexController,
                    scratchpadKey: scratchpadKey,
                    onChangeConfidence: onChangeConfidence,
                    onAudioChanged: onAudioChanged,
                    onError: onError,
                    onScratchpadDrawingChanged: onScratchpadDrawingChanged,
                  ),
                ),
              ),
              if (state.errorMsg != null) ...[
                const SizedBox(height: 12),
                Text(
                  state.errorMsg!,
                  style: textTheme.bodySmall?.copyWith(color: k.danger),
                ),
              ],
            ],
          );

          if (isRegular) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1260),
                child: Padding(
                  padding: EdgeInsets.all(pad),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 44,
                        child: SingleChildScrollView(
                          child: ConceptPromptCard(card: card, compact: true),
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 56,
                        child: SingleChildScrollView(
                          physics: scratchpadDrawing
                              ? const NeverScrollableScrollPhysics()
                              : null,
                          child: answerColumn,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.all(pad),
            physics: scratchpadDrawing
                ? const NeverScrollableScrollPhysics()
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CompactQuestionSummary(
                  card: card,
                  expanded: compactQuestionExpanded,
                  onToggle: onToggleCompactQuestion,
                ),
                const SizedBox(height: 14),
                answerColumn,
              ],
            ),
          );
        }

        // Step 4: Result
        final eval = state.evaluation!;
        final leftColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormalSynthesisCard(
              card: card,
              synthesisOverride: eval.formalSynthesisLatex,
            ),
            const SizedBox(height: 16),
            ConceptPromptCard(card: card, compact: true),
          ],
        );
        final rightColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (eval.hypercorrectionTriggered) ...[
              HypercorrectionBanner(detectedErrors: eval.detectedErrors),
              const SizedBox(height: 16),
            ],
            RubricBreakdownCard(evaluation: eval, card: card),
            if (state.errorMsg != null) ...[
              const SizedBox(height: 12),
              Text(
                state.errorMsg!,
                style: textTheme.bodySmall?.copyWith(color: k.danger),
              ),
            ],
          ],
        );

        if (isRegular) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1260),
              child: Padding(
                padding: EdgeInsets.all(pad),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 46,
                      child: SingleChildScrollView(child: leftColumn),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 54,
                      child: SingleChildScrollView(child: rightColumn),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (eval.hypercorrectionTriggered) ...[
                HypercorrectionBanner(detectedErrors: eval.detectedErrors),
                const SizedBox(height: 16),
              ],
              RubricBreakdownCard(evaluation: eval, card: card),
              const SizedBox(height: 16),
              FormalSynthesisCard(
                card: card,
                synthesisOverride: eval.formalSynthesisLatex,
              ),
              if (state.errorMsg != null) ...[
                const SizedBox(height: 12),
                Text(
                  state.errorMsg!,
                  style: textTheme.bodySmall?.copyWith(color: k.danger),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CompactQuestionSummary extends StatelessWidget {
  const _CompactQuestionSummary({
    required this.card,
    required this.expanded,
    required this.onToggle,
  });

  final StudyCard card;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return KandlySurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      card.title,
                      maxLines: expanded ? 3 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: k.inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    expanded ? 'Ocultar' : 'Ver pregunta',
                    style: textTheme.bodySmall?.copyWith(
                      color: k.accentInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    expanded
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    size: 14,
                    color: k.accentInk,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const SizedBox(height: 10),
            Divider(color: k.borderSubtle),
            const SizedBox(height: 10),
            MathMarkdownText(card.promptLatex),
          ],
        ],
      ),
    );
  }
}

class _SocraticFollowupCard extends StatelessWidget {
  const _SocraticFollowupCard({required this.question});

  final String question;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return KandlySurfaceCard(
      padding: const EdgeInsets.all(18),
      backgroundColor: k.accentSoft.withValues(alpha: 0.7),
      borderColor: k.accent.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.chat_bubble_text,
                size: 17,
                color: k.accentInk,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Profundiza un poco más (segundo intento)',
                  style: textTheme.titleSmall?.copyWith(color: k.accentInk),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          MathMarkdownText(question),
        ],
      ),
    );
  }
}
