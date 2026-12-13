import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../scratchpad/presentation/math_scratchpad.dart';
import 'session_controller.dart';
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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sessionControllerProvider);
    final ctrl = ref.read(sessionControllerProvider.notifier);
    final theme = Theme.of(context);

    ref.listen<StudySessionState>(sessionControllerProvider, (prev, next) {
      if (!(prev?.completed ?? false) && next.completed) {
        context.go('/session/summary', extra: next.toOutcome());
      }
    });

    final card = s.currentCard;
    if (card != null) {
      _resetInputsForCard(card.id);
    }

    return Scaffold(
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
                  Text('${s.currentIndex + 1}/${s.queue.length}'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (s.currentIndex + 1) / s.queue.length,
                        minHeight: 4,
                      ),
                    ),
                  ),
                ],
              ),
        actions: [
          Tooltip(
            message: s.isOffline ? 'Offline (caché local)' : 'Sincronizado',
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Icon(
                Icons.circle,
                size: 11,
                color: s.isOffline
                    ? theme.colorScheme.primary
                    : const Color(0xFF237052),
              ),
            ),
          ),
        ],
      ),
      body: s.loading
          ? const Center(child: CircularProgressIndicator())
          : card == null
              ? _EmptyQueueBody(onBack: () => context.go('/'))
              : SessionResponsiveBody(
                  state: s,
                  card: card,
                  controller: ctrl,
                  textController: _textCtrl,
                  latexController: _latexCtrl,
                  scratchpadKey: _scratchpadKey,
                ),
    );
  }
}

class _EmptyQueueBody extends StatelessWidget {
  const _EmptyQueueBody({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, size: 52, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text('Cola FSRS al día', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('No hay tarjetas vencidas en este momento.'),
            const SizedBox(height: 18),
            FilledButton(onPressed: onBack, child: const Text('Volver a Hoy')),
          ],
        ),
      ),
    );
  }
}
