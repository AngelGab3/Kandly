import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/core/theme/kandly_theme.dart';
import 'package:study_app/features/home/presentation/home_hero_cta_card.dart';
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
    await _loadBundledFontFamily('Nunito', [
      'assets/fonts/Nunito-Regular.ttf',
      'assets/fonts/Nunito-Medium.ttf',
      'assets/fonts/Nunito-SemiBold.ttf',
      'assets/fonts/Nunito-Bold.ttf',
      'assets/fonts/Nunito-ExtraBold.ttf',
    ]);
    await _loadBundledFontFamily('PlusJakartaSans', [
      'assets/fonts/PlusJakartaSans-Regular.ttf',
      'assets/fonts/PlusJakartaSans-Medium.ttf',
      'assets/fonts/PlusJakartaSans-SemiBold.ttf',
      'assets/fonts/PlusJakartaSans-Bold.ttf',
    ]);
    await _loadBundledFontFamily('JetBrainsMono', [
      'assets/fonts/JetBrainsMono-Regular.ttf',
      'assets/fonts/JetBrainsMono-Medium.ttf',
      'assets/fonts/JetBrainsMono-SemiBold.ttf',
    ]);
    final cupertinoBytes = await rootBundle.load(
      'packages/cupertino_icons/assets/CupertinoIcons.ttf',
    );
    final cupertinoLoader = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(Future.value(cupertinoBytes));
    await cupertinoLoader.load();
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

  testWidgets('HomeHeroCtaCard renders crisp Light Papel golden', (tester) async {
    tester.view.physicalSize = const Size(780, 340);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.light(),
        size: const Size(780, 340),
        child: const HomeHeroCtaCard(
          nextCard: sampleCard,
          dueCount: 5,
          backlogCount: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/home_hero_cta_light.png'),
    );
  });

  testWidgets('HomeHeroCtaCard renders crisp Dark Tinta golden', (tester) async {
    tester.view.physicalSize = const Size(780, 340);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.dark(),
        size: const Size(780, 340),
        child: const HomeHeroCtaCard(
          nextCard: sampleCard,
          dueCount: 5,
          backlogCount: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/home_hero_cta_dark.png'),
    );
  });

  testWidgets('ConfidenceStampBar Light selected=3 golden', (tester) async {
    tester.view.physicalSize = const Size(640, 350);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.light(),
        size: const Size(640, 350),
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
    tester.view.physicalSize = const Size(680, 300);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _goldenHost(
        theme: AppTheme.dark(),
        size: const Size(680, 300),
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
