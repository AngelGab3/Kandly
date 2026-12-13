import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';

class SessionEmptyQueueBody extends StatelessWidget {
  const SessionEmptyQueueBody({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: k.successSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.checkmark_circle_fill,
                  size: 30,
                  color: k.success,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Estás al día',
                style: textTheme.headlineLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'No tienes conceptos pendientes de repaso en este momento.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onBack,
                child: const Text('Volver a Hoy'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
