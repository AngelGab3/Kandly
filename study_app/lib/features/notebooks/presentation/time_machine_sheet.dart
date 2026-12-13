import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../domain/notebook_models.dart';

/// Version History (Git Time Machine) panel backed by vault/.git commits.
Future<void> showTimeMachineSheet(
  BuildContext context, {
  required String notebookTitle,
  required int activePageIndex,
  required Future<List<VaultCommitInfo>> Function() loadHistory,
  required Future<void> Function(String commitHash, int? pageIndex) onRestore,
}) {
  final k = context.kandly;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: k.surfaceRaised,
    isScrollControlled: true,
    shape: const ContinuousRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (ctx) => _TimeMachineContent(
      notebookTitle: notebookTitle,
      activePageIndex: activePageIndex,
      loadHistory: loadHistory,
      onRestore: onRestore,
    ),
  );
}

class _TimeMachineContent extends StatefulWidget {
  const _TimeMachineContent({
    required this.notebookTitle,
    required this.activePageIndex,
    required this.loadHistory,
    required this.onRestore,
  });

  final String notebookTitle;
  final int activePageIndex;
  final Future<List<VaultCommitInfo>> Function() loadHistory;
  final Future<void> Function(String commitHash, int? pageIndex) onRestore;

  @override
  State<_TimeMachineContent> createState() => _TimeMachineContentState();
}

class _TimeMachineContentState extends State<_TimeMachineContent> {
  late Future<List<VaultCommitInfo>> _future;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _future = widget.loadHistory();
  }

  Future<void> _triggerRestore(VaultCommitInfo commit, int? pageIndex) async {
    setState(() => _restoring = true);
    try {
      await widget.onRestore(commit.commitHash, pageIndex);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al restaurar: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (_, scrollCtrl) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: k.borderStrong,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
            child: Row(
              children: [
                Icon(CupertinoIcons.clock, color: k.accentInk, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Historial de versiones',
                        style: textTheme.titleLarge,
                      ),
                      Text(
                        'Máquina del Tiempo Git aislada · se crea respaldo previo automático',
                        style: textTheme.bodySmall?.copyWith(
                          color: k.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: k.borderSubtle),
          Expanded(
            child: FutureBuilder<List<VaultCommitInfo>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: k.accent),
                  );
                }
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Conecta con tu Mac en red local para consultar el historial Git de tu bóveda.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: k.inkSecondary,
                        ),
                      ),
                    ),
                  );
                }
                final commits = snap.data ?? const [];
                if (commits.isEmpty) {
                  return Center(
                    child: Text(
                      'Sin puntos de restauración registrados aún.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: k.inkSecondary,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  itemCount: commits.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final c = commits[idx];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: k.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: k.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: k.accentSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  c.shortHash,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontFamily: AppTheme.fontMono,
                                    color: k.accentInk,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  c.timestamp,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: k.inkMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(c.message, style: textTheme.bodyMedium),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _restoring
                                    ? null
                                    : () {
                                        HapticFeedback.mediumImpact();
                                        _triggerRestore(
                                          c,
                                          widget.activePageIndex,
                                        );
                                      },
                                icon: const Icon(
                                  CupertinoIcons.doc,
                                  size: 14,
                                ),
                                label: Text(
                                  'Restaurar pág. ${widget.activePageIndex + 1}',
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _restoring
                                    ? null
                                    : () {
                                        HapticFeedback.mediumImpact();
                                        _triggerRestore(c, null);
                                      },
                                icon: const Icon(
                                  CupertinoIcons.arrow_counterclockwise,
                                  size: 14,
                                ),
                                label: const Text('Restaurar cuaderno'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
