import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/core/theme/kandly_theme.dart';
import 'package:study_app/features/home/presentation/home_kpi_strip.dart';
import 'package:study_app/features/review/presentation/confidence_stamp_bar.dart';
import 'package:study_app/features/review/presentation/hypercorrection_banner.dart';
import 'package:study_app/features/session/domain/study_models.dart';
import 'package:study_app/features/session/presentation/concept_prompt_card.dart';

Future<void> _loadBundledFontFamily(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final rel in paths) {
    final file = File(rel);
    if (!file.existsSync()) {
      throw StateError('Missing bundled font: $rel');
    }
    final bytes = file.readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Widget _goldenHost({
  required ThemeData theme,
  required Size size,
  required Widget child,
}) {
  final k = theme.extension<KandlyTheme>() ?? KandlyTheme.light;
  return ProviderScope(
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: true),
        child: Material(
          color: k.surface,
          child: Center(
            child: SizedBox(
              width: size.width,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadBundledFontFamily('Fraunces', [
      'assets/fonts/Fraunces-Regular.ttf',
      'assets/fonts/Fraunces-Italic.ttf',
      'assets/fonts/Fraunces-Medium.ttf',
      'assets/fonts/Fraunces-SemiBold.ttf',
      'assets/fonts/Fraunces-Bold.ttf',
    ]);
    await _loadBundledFontFamily('Inter', [
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
      'assets/fonts/Inter-Bold.ttf',
    ]);
    await _loadBundledFontFamily('JetBrainsMono', [
      'assets/fonts/JetBrainsMono-Regular.ttf',
      'assets/fonts/JetBrainsMono-Medium.ttf',
      'assets/fonts/JetBrainsMono-SemiBold.ttf',
    ]);
  });

  const sampleCard = StudyCard(
    id: 'card-golden-1',
    title: 'Invariancia de la Métrica bajo Transformaciones Ortogonales',
    archetype: 'formal_proof_derivation',
    language: 'es',
    subjectArea: 'mathematics',
    notebookTitle: 'Álgebra Lineal',
    promptLatex:
        'Demuestra que la preservación del producto interno implica ortogonalidad matricial.',
  );

  testWidgets('HomeKpiStrip renders crisp Light Papel golden', (tester) async {
    tester.view.physicalSize = const Size(760, 220);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.light(),
        size: const Size(760, 220),
        child: const HomeKpiStrip(
          dueCount: 4,
          streakDays: 12,
          precisionPct: 88,
          compact: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/home_kpi_strip_light.png'),
    );
  });

  testWidgets('HomeKpiStrip renders crisp Dark Tinta golden', (tester) async {
    tester.view.physicalSize = const Size(760, 220);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.dark(),
        size: const Size(760, 220),
        child: const HomeKpiStrip(
          dueCount: 4,
          streakDays: 12,
          precisionPct: 88,
          compact: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/home_kpi_strip_dark.png'),
    );
  });

  testWidgets('ConfidenceStampBar Light selected=3 golden', (tester) async {
    tester.view.physicalSize = const Size(640, 240);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.light(),
        size: const Size(640, 240),
        child: ConfidenceStampBar(
          selectedConfidence: 3,
          onSelect: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/confidence_stamp_bar_light.png'),
    );
  });

  testWidgets('HypercorrectionBanner Light golden', (tester) async {
    tester.view.physicalSize = const Size(640, 260);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.light(),
        size: const Size(640, 260),
        child: const HypercorrectionBanner(
          detectedErrors: [
            'Todo operador lineal finito es unitario sin verificar preservación de norma.',
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/hypercorrection_banner_light.png'),
    );
  });

  testWidgets('ConceptPromptCard Dark Tinta golden', (tester) async {
    tester.view.physicalSize = const Size(680, 340);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.dark(),
        size: const Size(680, 340),
        child: const ConceptPromptCard(card: sampleCard),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/concept_prompt_card_dark.png'),
    );
  });
}
