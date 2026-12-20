import 'dart:async';
import 'dart:io';

import 'pencil_bridge_socket.dart';

class _IoPencilBridgeSocket implements PencilBridgeSocket {
  _IoPencilBridgeSocket(this._ws)
    : _controller = StreamController<String>.broadcast() {
    _sub = _ws.listen(
      (event) {
        if (event is String && !_controller.isClosed) {
          _controller.add(event);
        }
      },
      onError: (_) {
        if (!_controller.isClosed) {
          _controller.close();
        }
      },
      onDone: () {
        if (!_controller.isClosed) {
          _controller.close();
        }
      },
      cancelOnError: false,
    );
  }

  final WebSocket _ws;
  final StreamController<String> _controller;
  late final StreamSubscription<dynamic> _sub;

  @override
  Stream<String> get messages => _controller.stream;

  @override
  Future<void> sendText(String text) async {
    if (_ws.readyState == WebSocket.open) {
      _ws.add(text);
    }
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    if (!_controller.isClosed) {
      await _controller.close();
    }
    try {
      await _ws.close();
    } catch (_) {}
  }
}

Future<PencilBridgeSocket> connectPlatformBridgeSocket(Uri uri) async {
  final ws = await WebSocket.connect(uri.toString()).timeout(
    const Duration(seconds: 6),
  );
  ws.pingInterval = const Duration(seconds: 25);
  return _IoPencilBridgeSocket(ws);
}
