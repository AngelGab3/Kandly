import 'package:flutter/material.dart';

import '../../../core/widgets/editorial_svg_accent.dart';

class SessionEmptyQueueBody extends StatelessWidget {
  const SessionEmptyQueueBody({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const EditorialSvgAccent(
              assetPath: 'assets/illustrations/empty_desk_sketch.svg',
              width: 190,
              height: 140,
            ),
            const SizedBox(height: 16),
            Text('Cola FSRS al día', style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('No hay tarjetas vencidas en este momento.', style: textTheme.bodyMedium),
            const SizedBox(height: 20),
            FilledButton(onPressed: onBack, child: const Text('Volver a Hoy')),
          ],
        ),
      ),
    );
  }
}
