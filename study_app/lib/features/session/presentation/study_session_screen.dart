import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/paper_grain_overlay.dart';
import '../../scratchpad/presentation/math_scratchpad.dart';
import 'session_controller.dart';
import 'session_empty_queue_body.dart';
import 'session_responsive_body.dart';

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

  void _resetInputsForCard(String cardId) {
    if (_lastCardId == cardId) return;
    _lastCardId = cardId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _textCtrl.clear();
      _latexCtrl.clear();
      _scratchpadKey.currentState?.clear();
    });
  }

  KeyEventResult _handleKeyEvent(KeyEvent event, StudySessionState s) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final inEditable = FocusManager.instance.primaryFocus?.context?.widget is EditableText;
    final ctrl = ref.read(sessionControllerProvider.notifier);

    if (!inEditable && !s.isCardCompleted && s.currentCard != null) {
      final keyMap = {
        LogicalKeyboardKey.digit1: 1,
        LogicalKeyboardKey.digit2: 2,
        LogicalKeyboardKey.digit3: 3,
      };
      final conf = keyMap[event.logicalKey];
      if (conf != null) {
        ctrl.selectConfidence(conf);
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
      ctrl.submitAnswer(studentText: _textCtrl.text, scratchpadLatex: _latexCtrl.text);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sessionControllerProvider);
    final ctrl = ref.read(sessionControllerProvider.notifier);
    final k = context.kandly;

    ref.listen<StudySessionState>(sessionControllerProvider, (prev, next) {
      if (!(prev?.completed ?? false) && next.completed) {
        context.go('/session/summary', extra: next.toOutcome());
      }
    });

    final card = s.currentCard;
    if (card != null) _resetInputsForCard(card.id);

    return PaperGrainOverlay(
      child: Focus(
        autofocus: true,
        onKeyEvent: (_, event) => _handleKeyEvent(event, s),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Volver a Hoy',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.go('/'),
            ),
            title: card == null
                ? const Text('Sesión de Consolidación')
                : Row(
                    children: [
                      Text(
                        'CONCEPTO ${s.currentIndex + 1} DE ${s.queue.length}',
                        style: AppTheme.labelMeta(context, color: k.inkPrimary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (s.currentIndex + 1) / s.queue.length,
                            minHeight: 5,
                            backgroundColor: k.surfaceSunken,
                            valueColor: AlwaysStoppedAnimation(k.accent),
                          ),
                        ),
                      ),
                    ],
                  ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 2.5,
                      height: 10,
                      decoration: BoxDecoration(
                        color: s.isOffline ? k.warning : k.success,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.isOffline ? 'LOCAL' : 'ONLINE',
                      style: AppTheme.microMeta(context, color: s.isOffline ? k.warning : k.success),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: s.loading
              ? const Center(child: CircularProgressIndicator())
              : card == null
                  ? SessionEmptyQueueBody(onBack: () => context.go('/'))
                  : SessionResponsiveBody(
                      state: s,
                      card: card,
                      controller: ctrl,
                      textController: _textCtrl,
                      latexController: _latexCtrl,
                      scratchpadKey: _scratchpadKey,
                    ),
        ),
      ),
    );
  }
}
