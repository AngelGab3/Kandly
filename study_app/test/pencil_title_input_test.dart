import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/core/theme/kandly_theme.dart';
import 'package:study_app/features/notebooks/presentation/pencil_title_input.dart';

void main() {
  testWidgets(
    'PencilSideBySideTitleInput recognizes ink separately and keeps clear working',
    (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      Uint8List? capturedPng;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light().copyWith(
            extensions: const [KandlyTheme.light],
          ),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 560,
                child: PencilSideBySideTitleInput(
                  controller: ctrl,
                  labelText: 'Nombre de la carpeta',
                  hintText: 'Ej. Física…',
                  recognizerOverride: (png) async {
                    capturedPng = png;
                    return 'Álgebra   Lineal';
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Escribir con Pencil'), findsOneWidget);
      expect(find.text('Texto detectado'), findsOneWidget);

      final pad = find.byKey(const ValueKey('pencil-title-pad'));
      final start = tester.getCenter(pad) + const Offset(-40, 0);
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(35, -14));
      await gesture.moveBy(const Offset(35, 16));
      await gesture.up();
      await tester.pump();

      // Clear button appears once ink is drawn
      expect(find.byKey(const ValueKey('pencil-title-clear')), findsOneWidget);

      // Advance past debounce timer (550ms) and let async image encoding complete
      await tester.pump(const Duration(milliseconds: 650));
      await tester.runAsync(() async {
        for (var i = 0; i < 40 && capturedPng == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(capturedPng, isNotNull);
      expect(capturedPng!.isNotEmpty, isTrue);
      expect(ctrl.text, 'Álgebra Lineal');
      // Ink pad still has clear button (ink stays in its own area)
      expect(find.byKey(const ValueKey('pencil-title-clear')), findsOneWidget);

      // Tapping clear removes ink strokes without wiping the compiled text
      await tester.tap(find.byKey(const ValueKey('pencil-title-clear')));
      await tester.pump();
      expect(find.byKey(const ValueKey('pencil-title-clear')), findsNothing);
      expect(ctrl.text, 'Álgebra Lineal');

      // Direct keyboard editing still updates the controller
      await tester.enterText(find.byType(TextField), 'Geometría');
      await tester.pump();
      expect(ctrl.text, 'Geometría');
    },
  );
}
