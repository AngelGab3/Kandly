import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/core/platform/mac_local_discovery.dart';
import 'package:study_app/core/sync/pencil_bridge_client.dart';
import 'package:study_app/core/sync/pencil_bridge_socket.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/features/notebooks/presentation/mac_capture_sheet.dart';
import 'package:study_app/features/session/domain/study_models.dart';

class _FakeBridgeSocket implements PencilBridgeSocket {
  final StreamController<String> incoming = StreamController<String>.broadcast();
  final List<Map<String, dynamic>> sent = <Map<String, dynamic>>[];
  bool closed = false;

  @override
  Stream<String> get messages => incoming.stream;

  @override
  Future<void> sendText(String text) async {
    sent.add(jsonDecode(text) as Map<String, dynamic>);
  }

  @override
  Future<void> close() async {
    closed = true;
    await incoming.close();
  }
}

void main() {
  group('QR connection parsing with bridge token', () {
    test('parses url and token while staying backward compatible', () {
      final withTok = parseKandlyQrConnection(
        'kandly://connect?url=http://192.168.100.99:8765&token=AbCdEf123456',
      );
      expect(withTok, isNotNull);
      expect(withTok!.url, 'http://192.168.100.99:8765');
      expect(withTok.token, 'AbCdEf123456');

      expect(
        parseKandlyQrPayload(
          'kandly://connect?url=http://192.168.100.99:8765&token=AbCdEf123456',
        ),
        'http://192.168.100.99:8765',
      );

      final plain = parseKandlyQrConnection('192.168.1.42:8765');
      expect(plain, isNotNull);
      expect(plain!.url, 'http://192.168.1.42:8765');
      expect(plain.token, isNull);
    });
  });

  group('PencilBridgeClient', () {
    test('builds WS URI and handles request, submit, cancel, and lifecycle', () async {
      final wsUri = PencilBridgeClient.buildWebSocketUri(
        'http://192.168.1.10:8765/',
        'tok123',
      );
      expect(
        wsUri.toString(),
        'ws://192.168.1.10:8765/ws/pencil-bridge?role=ipad&token=tok123',
      );

      final fakeSock = _FakeBridgeSocket();
      Uri? connectedUri;
      final client = PencilBridgeClient(
        connector: (uri) async {
          connectedUri = uri;
          return fakeSock;
        },
        backoffSchedule: const [Duration(milliseconds: 50)],
      );

      final received = <PencilCaptureRequest>[];
      final sub = client.requests.listen(received.add);

      client.configure(
        config: const BackendConfig(
          mode: BackendMode.localMac,
          localBaseUrl: 'http://192.168.1.10:8765',
        ),
        token: 'tok123',
        forceAllowOnWeb: true,
      );
      await Future<void>.delayed(Duration.zero);

      expect(connectedUri?.host, '192.168.1.10');
      expect(client.isConnected, isTrue);

      fakeSock.incoming.add(
        jsonEncode({
          'type': 'request_capture',
          'capture_id': 'cap-42',
          'format': 'tikz',
          'hint': 'Diagrama de fase',
        }),
      );
      await Future<void>.delayed(Duration.zero);

      expect(received, hasLength(1));
      expect(received.first.captureId, 'cap-42');
      expect(received.first.format, 'tikz');
      expect(received.first.hint, 'Diagrama de fase');

      await client.submitCapture(
        captureId: 'cap-42',
        format: 'tikz',
        pngBytes: Uint8List(0),
        strokes: [
          {
            'width': 2.5,
            'points': [
              {'x': 10.0, 'y': 20.0, 'p': 1.0},
              {'x': 80.0, 'y': 20.0, 'p': 1.0},
            ],
          },
        ],
        canvasSize: const Size(400, 240),
      );
      expect(fakeSock.sent.last['type'], 'submit_capture');
      expect(fakeSock.sent.last['capture_id'], 'cap-42');
      expect(fakeSock.sent.last['format'], 'tikz');

      await client.cancelCapture('cap-42');
      expect(fakeSock.sent.last['type'], 'cancel_capture');

      // Moving to background disconnects cleanly.
      client.setForeground(false);
      await Future<void>.delayed(Duration.zero);
      expect(fakeSock.closed, isTrue);

      await sub.cancel();
      await client.dispose();
    });
  });

  group('MacCaptureSheet widget', () {
    testWidgets('draws stroke, toggles format, and submits via modal sheet', (tester) async {
      String? submittedFormat;
      List<Map<String, dynamic>>? submittedStrokes;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showMacCaptureSheet(
                  context,
                  request: const PencilCaptureRequest(
                    captureId: 'c1',
                    format: 'latex',
                    hint: 'Integral definida',
                  ),
                  onSubmit: (fmt, pngBytes, strokes, canvasSize) async {
                    submittedFormat = fmt;
                    submittedStrokes = strokes;
                  },
                  onCancel: () async {},
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Captura para Mac'), findsOneWidget);
      expect(find.text('Integral definida'), findsOneWidget);

      final canvasFinder = find.byKey(const Key('mac_capture_canvas'));
      final center = tester.getCenter(canvasFinder);
      await tester.dragFrom(center - const Offset(60, 0), const Offset(120, 30));
      await tester.pump();

      await tester.tap(find.text('TikZ'));
      await tester.pump();
      await tester.tap(find.text('Enviar al Mac'));
      await tester.pumpAndSettle();

      expect(submittedFormat, 'tikz');
      expect(submittedStrokes, isNotNull);
      expect(submittedStrokes, isNotEmpty);
      expect(find.text('Captura para Mac'), findsNothing);
    });

    testWidgets('cancel closes modal sheet and invokes onCancel', (tester) async {
      var cancelled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showMacCaptureSheet(
                  context,
                  request: const PencilCaptureRequest(captureId: 'c2', format: 'svg'),
                  onSubmit: (fmt, pngBytes, strokes, canvasSize) async {},
                  onCancel: () async {
                    cancelled = true;
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(cancelled, isTrue);
      expect(find.text('Captura para Mac'), findsNothing);
    });
  });
}
