import 'pencil_bridge_socket_stub.dart'
    if (dart.library.io) 'pencil_bridge_socket_io.dart' as impl;

abstract class PencilBridgeSocket {
  Stream<String> get messages;
  Future<void> sendText(String text);
  Future<void> close();
}

typedef PencilBridgeSocketConnector = Future<PencilBridgeSocket> Function(
  Uri uri,
);

Future<PencilBridgeSocket> connectPencilBridgeSocket(Uri uri) =>
    impl.connectPlatformBridgeSocket(uri);
