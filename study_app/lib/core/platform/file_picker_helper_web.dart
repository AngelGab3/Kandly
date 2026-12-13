import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'file_picker_helper.dart';

Future<PickedFileBytes?> pickPlatformFileBytes({
  required List<String> extensions,
}) async {
  final completer = Completer<PickedFileBytes?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = extensions.map((e) => e.startsWith('.') ? e : '.$e').join(',');

  input.addEventListener(
    'cancel',
    ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS,
  );

  input.onchange = ((web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    file.arrayBuffer().toDart.then((buf) {
      if (!completer.isCompleted) {
        completer.complete(
          PickedFileBytes(
            name: file.name,
            bytes: buf.toDart.asUint8List(),
          ),
        );
      }
    }).catchError((Object _) {
      if (!completer.isCompleted) completer.complete(null);
    });
  }).toJS;

  input.click();
  return completer.future;
}

Future<PickedFileBytes?> pastePlatformClipboardImageBytes() async {
  try {
    final items = (await web.window.navigator.clipboard.read().toDart).toDart;
    const preferredTypes = ['image/png', 'image/jpeg', 'image/webp'];
    for (final item in items) {
      final availableTypes = item.types.toDart.map((t) => t.toDart).toSet();
      for (final mime in preferredTypes) {
        if (availableTypes.contains(mime)) {
          final blob = await item.getType(mime).toDart;
          final buf = await blob.arrayBuffer().toDart;
          final bytes = buf.toDart.asUint8List();
          if (bytes.isNotEmpty) {
            final ext = mime == 'image/jpeg'
                ? 'jpg'
                : (mime == 'image/webp' ? 'webp' : 'png');
            return PickedFileBytes(name: 'clipboard.$ext', bytes: bytes);
          }
        }
      }
    }
  } catch (_) {
    // Clipboard permission denied or unsupported in insecure context
  }
  return null;
}
