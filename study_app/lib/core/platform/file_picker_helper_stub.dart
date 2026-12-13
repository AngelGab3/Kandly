import 'package:flutter/services.dart';

import 'file_picker_helper.dart';

const MethodChannel _kandlyNativeChannel = MethodChannel(
  'com.kandly.studio/native',
);

PickedFileBytes? _parsePickedMap(Map<Object?, Object?>? raw) {
  if (raw == null) return null;
  final name = raw['name']?.toString() ?? 'file';
  final bytesObj = raw['bytes'];
  if (bytesObj is Uint8List && bytesObj.isNotEmpty) {
    return PickedFileBytes(name: name, bytes: bytesObj);
  }
  return null;
}

Future<PickedFileBytes?> pickPlatformFileBytes({
  required List<String> extensions,
}) async {
  try {
    final res = await _kandlyNativeChannel.invokeMapMethod<Object?, Object?>(
      'pickFileBytes',
      {'extensions': extensions},
    );
    return _parsePickedMap(res);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

Future<PickedFileBytes?> pastePlatformClipboardImageBytes() async {
  try {
    final res = await _kandlyNativeChannel.invokeMapMethod<Object?, Object?>(
      'pasteClipboardImage',
    );
    return _parsePickedMap(res);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

Future<bool> savePlatformExportFileBytes({
  required String filename,
  required Uint8List bytes,
  required String mimeType,
}) async {
  try {
    final res = await _kandlyNativeChannel.invokeMethod<bool>(
      'saveExportFile',
      {
        'filename': filename,
        'bytes': bytes,
        'mimeType': mimeType,
      },
    );
    return res == true;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}

Future<Uint8List?> renderPlatformPdfPageLocally({
  required Uint8List pdfBytes,
  required int pageIndex,
  required double width,
  required double height,
}) async {
  try {
    final res = await _kandlyNativeChannel.invokeMethod<Uint8List>(
      'renderPdfPage',
      {
        'bytes': pdfBytes,
        'pageIndex': pageIndex,
        'width': width,
        'height': height,
      },
    );
    return res;
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}
