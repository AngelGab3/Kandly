import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart' show kIsWeb;

import '../../features/session/domain/study_models.dart';
import 'pencil_bridge_socket.dart';

class PencilCaptureRequest {
  const PencilCaptureRequest({
    required this.captureId,
    required this.format,
    this.hint = '',
  });

  final String captureId;
  final String format; // 'latex' | 'svg' | 'tikz'
  final String hint;

  factory PencilCaptureRequest.fromJson(Map<String, dynamic> json) {
    final rawFmt = json['format']?.toString().toLowerCase() ?? 'latex';
    final fmt = (rawFmt == 'svg' || rawFmt == 'tikz') ? rawFmt : 'latex';
    return PencilCaptureRequest(
      captureId: json['capture_id']?.toString() ?? '',
      format: fmt,
      hint: json['hint']?.toString() ?? '',
    );
  }
}

/// Lifecycle-aware WebSocket client connecting Kandly iPad to Mac's `/ws/pencil-bridge`.
///
/// Connects ONLY when:
///   - Not running on Web (unless an explicit test connector is injected)
///   - `config.mode == BackendMode.localMac`
///   - `config.localBaseUrl` and `token` are non-empty
///   - App is in foreground (`setForeground(true)`)
class PencilBridgeClient {
  PencilBridgeClient({
    PencilBridgeSocketConnector? connector,
    List<Duration>? backoffSchedule,
  }) : _connector = connector ?? connectPencilBridgeSocket,
       _backoffSchedule = backoffSchedule ??
           const [
             Duration(seconds: 2),
             Duration(seconds: 5),
             Duration(seconds: 15),
             Duration(seconds: 30),
           ];

  final PencilBridgeSocketConnector _connector;
  final List<Duration> _backoffSchedule;

  final StreamController<PencilCaptureRequest> _requestsCtrl =
      StreamController<PencilCaptureRequest>.broadcast();

  Stream<PencilCaptureRequest> get requests => _requestsCtrl.stream;

  PencilBridgeSocket? _socket;
  StreamSubscription<String>? _msgSub;
  Timer? _reconnectTimer;

  String _baseUrl = '';
  String _token = '';
  bool _enabled = false;
  bool _foreground = true;
  bool _disposed = false;
  bool _connecting = false;
  int _backoffIdx = 0;

  bool get isConnected => _socket != null;

  static Uri? buildWebSocketUri(String baseUrl, String token) {
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final cleanTok = token.trim();
    if (cleanBase.isEmpty || cleanTok.isEmpty) return null;
    final parsed = Uri.tryParse(cleanBase);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) return null;
    final wsScheme = parsed.scheme == 'https' ? 'wss' : 'ws';
    return Uri(
      scheme: wsScheme,
      host: parsed.host,
      port: parsed.hasPort ? parsed.port : null,
      path: '/ws/pencil-bridge',
      queryParameters: {
        'role': 'ipad',
        'token': cleanTok,
      },
    );
  }

  void configure({
    required BackendConfig config,
    required String token,
    bool forceAllowOnWeb = false,
  }) {
    if (_disposed) return;
    final shouldEnable =
        (forceAllowOnWeb || !kIsWeb) &&
        config.mode == BackendMode.localMac &&
        config.localBaseUrl.trim().isNotEmpty &&
        token.trim().isNotEmpty;

    final changed =
        _baseUrl != config.localBaseUrl.trim() ||
        _token != token.trim() ||
        _enabled != shouldEnable;

    _baseUrl = config.localBaseUrl.trim();
    _token = token.trim();
    _enabled = shouldEnable;

    if (!shouldEnable || !_foreground) {
      _disconnect();
      return;
    }

    if (changed || (_socket == null && !_connecting)) {
      _backoffIdx = 0;
      unawaited(_connect());
    }
  }

  void setForeground(bool inForeground) {
    if (_disposed || _foreground == inForeground) return;
    _foreground = inForeground;
    if (!_foreground) {
      _disconnect();
    } else if (_enabled) {
      _backoffIdx = 0;
      unawaited(_connect());
    }
  }

  Future<void> _connect() async {
    if (_disposed || !_enabled || !_foreground || _connecting) return;
    final uri = buildWebSocketUri(_baseUrl, _token);
    if (uri == null) return;

    _connecting = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeSocketOnly();

    try {
      final sock = await _connector(uri);
      if (_disposed || !_enabled || !_foreground) {
        await sock.close();
        _connecting = false;
        return;
      }
      _socket = sock;
      _backoffIdx = 0;
      _msgSub = sock.messages.listen(
        _onRawMessage,
        onDone: _handleSocketClosed,
        onError: (_) => _handleSocketClosed(),
        cancelOnError: false,
      );
    } catch (_) {
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  void _onRawMessage(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      if (decoded['type'] == 'request_capture') {
        final req = PencilCaptureRequest.fromJson(decoded);
        if (req.captureId.isNotEmpty && !_requestsCtrl.isClosed) {
          _requestsCtrl.add(req);
        }
      }
    } catch (_) {}
  }

  void _handleSocketClosed() {
    _socket = null;
    _msgSub?.cancel();
    _msgSub = null;
    if (!_disposed && _enabled && _foreground) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed || !_enabled || !_foreground) return;
    _reconnectTimer?.cancel();
    final idx = _backoffIdx.clamp(0, _backoffSchedule.length - 1);
    final delay = _backoffSchedule[idx];
    if (_backoffIdx < _backoffSchedule.length - 1) {
      _backoffIdx += 1;
    }
    _reconnectTimer = Timer(delay, () {
      unawaited(_connect());
    });
  }

  Future<void> submitCapture({
    required String captureId,
    required String format,
    required Uint8List pngBytes,
    required List<Map<String, dynamic>> strokes,
    required Size canvasSize,
    String hint = '',
  }) async {
    final sock = _socket;
    if (sock == null) return;
    final payload = jsonEncode({
      'type': 'submit_capture',
      'capture_id': captureId,
      'format': format,
      if (format == 'latex') 'image_base64': base64Encode(pngBytes),
      'strokes': strokes,
      'canvas_width': canvasSize.width,
      'canvas_height': canvasSize.height,
      'hint': hint,
    });
    await sock.sendText(payload);
  }

  Future<void> cancelCapture(
    String captureId, {
    String reason = 'cancelled',
  }) async {
    final sock = _socket;
    if (sock == null) return;
    await sock.sendText(
      jsonEncode({
        'type': 'cancel_capture',
        'capture_id': captureId,
        'reason': reason,
      }),
    );
  }

  Future<void> _closeSocketOnly() async {
    final sub = _msgSub;
    _msgSub = null;
    await sub?.cancel();
    final sock = _socket;
    _socket = null;
    if (sock != null) {
      await sock.close();
    }
  }

  void _disconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    unawaited(_closeSocketOnly());
  }

  Future<void> dispose() async {
    _disposed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeSocketOnly();
    await _requestsCtrl.close();
  }
}
