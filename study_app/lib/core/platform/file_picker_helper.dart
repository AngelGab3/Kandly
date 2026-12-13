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

/// Cross-platform file export / share (UIActivityViewController on iOS, NSSavePanel on macOS, download on Web).
Future<bool> saveExportFileBytes({
  required String filename,
  required Uint8List bytes,
  String mimeType = 'application/octet-stream',
}) =>
    savePlatformExportFileBytes(
      filename: filename,
      bytes: bytes,
      mimeType: mimeType,
    );

/// On-device native PDF page rasterizer via PDFKit (iOS/macOS); returns null on Web/unsupported platforms.
Future<Uint8List?> renderPdfPageLocally({
  required Uint8List pdfBytes,
  required int pageIndex,
  double width = 1224.0,
  double height = 1584.0,
}) =>
    renderPlatformPdfPageLocally(
      pdfBytes: pdfBytes,
      pageIndex: pageIndex,
      width: width,
      height: height,
    );
