import 'pencil_bridge_socket.dart';

Future<PencilBridgeSocket> connectPlatformBridgeSocket(Uri uri) {
  throw UnsupportedError('WebSocket bridge is not supported on Web.');
}
