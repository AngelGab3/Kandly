import 'dart:typed_data';

import 'file_picker_helper_stub.dart'
    if (dart.library.js_interop) 'file_picker_helper_web.dart';

class PickedFileBytes {
  const PickedFileBytes({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Zero-dependency cross-platform file picker for importing .cnote, .pdf, and images.
Future<PickedFileBytes?> pickFileBytes({required List<String> extensions}) =>
    pickPlatformFileBytes(extensions: extensions);

/// Cross-platform clipboard image paste (UIPasteboard on iPadOS, NSPasteboard on macOS, Clipboard API on Web).
Future<PickedFileBytes?> pasteClipboardImageBytes() =>
    pastePlatformClipboardImageBytes();
