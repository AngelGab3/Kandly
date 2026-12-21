import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/platform/focus_sound_engine.dart';
import 'package:study_app/core/platform/writing_sound_engine.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/core/theme/appearance_prefs.dart';
import 'package:study_app/core/theme/kandly_theme.dart';
import 'package:study_app/core/widgets/kandly_icons.dart';
import 'package:study_app/features/notebooks/domain/notebook_models.dart';
import 'package:study_app/features/pomodoro/pomodoro_controller.dart';
import 'package:study_app/features/pomodoro/pomodoro_widgets.dart';

void main() {
  testWidgets('All 18 KandlyGlyph custom stationery icons render cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forThemeId(KandlyThemeId.paperLight),
        home: Scaffold(
          body: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final glyph in KandlyGlyph.values)
                KandlyGlyphIcon(
                  glyph: glyph,
                  size: 24,
                  color: const Color(0xFF26384B),
                  accentColor: const Color(0xFFD9826C),
                  filled: true,
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(KandlyGlyphIcon), findsNWidgets(18));
    expect(tester.takeException(), isNull);
  });

  test('WritingSoundEngine maps every tool mode to its acoustic profile', () {
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.pencil),
      'pencil',
    );
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.technicalPen),
      'technical_pen',
    );
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.brush),
      'brush',
    );
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.highlighter),
      'highlighter',
    );
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.eraserVector),
      'eraser',
    );
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.eraserPartial),
      'eraser',
    );
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.lassoFreehand),
      'lasso',
    );
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.lassoRect),
      'lasso',
    );
    expect(
      WritingSoundEngine.toolProfileForMode(CanvasToolMode.fountainPen),
      'fountain_pen',
    );
  });

  test('Writing sound volume & paper texture persist in SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    expect(container.read(writingSoundVolumeProvider), 0.75);
    expect(container.read(writingSoundTextureProvider), PaperSoundTexture.cotton);

    await container.read(writingSoundVolumeProvider.notifier).setVolume(0.45);
    await container
        .read(writingSoundTextureProvider.notifier)
        .setTexture(PaperSoundTexture.notebook);

    // Reload from a fresh container backed by the same SharedPreferences
    final container2 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container2.dispose);
    expect(container2.read(writingSoundVolumeProvider), closeTo(0.45, 0.001));
    expect(
      container2.read(writingSoundTextureProvider),
      PaperSoundTexture.notebook,
    );
  });

  test('PomodoroNotifier persists focus/break chimes and ambient sound', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final initial = container.read(pomodoroProvider);
    expect(initial.focusEndChime, FocusChimeId.zenBowl);
    expect(initial.breakEndChime, FocusChimeId.softHarp);
    expect(initial.ambientSound, FocusAmbientSound.none);
    expect(FocusChimeId.values.length, 8);
    expect(FocusAmbientSound.values.length, 4);

    final notifier = container.read(pomodoroProvider.notifier);
    notifier.setFocusEndChime(FocusChimeId.warmMarimba, preview: false);
    notifier.setBreakEndChime(FocusChimeId.crystalDrop, preview: false);
    notifier.setAmbientSound(FocusAmbientSound.gentleRain);

    final container2 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container2.dispose);
    final restored = container2.read(pomodoroProvider);
    expect(restored.focusEndChime, FocusChimeId.warmMarimba);
    expect(restored.breakEndChime, FocusChimeId.crystalDrop);
    expect(restored.ambientSound, FocusAmbientSound.gentleRain);
  });

  testWidgets('Pomodoro popover expands 8-sound library and ambient beds', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.forThemeId(KandlyThemeId.paperLight),
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showPomodoroPopover(context),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Sonidos · Cuenco Zen'), findsOneWidget);
    await tester.tap(find.text('Sonidos · Cuenco Zen'));
    await tester.pumpAndSettle();

    expect(find.text('Fin de foco'), findsOneWidget);
    expect(find.text('Fin de descanso'), findsOneWidget);
    expect(find.text('Fondo de concentración'), findsOneWidget);
    expect(find.text('Lluvia tenue'), findsOneWidget);
    expect(find.text('Madera japonesa'), findsWidgets);
  });
}
