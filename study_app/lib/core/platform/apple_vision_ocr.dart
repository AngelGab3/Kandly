import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

class VisionOcrBlock {
  const VisionOcrBlock({
    required this.text,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.confidence = 0.0,
  });

  /// Recognized text string.
  final String text;

  /// Normalized [0.0, 1.0] top-left X coordinate.
  final double x;

  /// Normalized [0.0, 1.0] top-left Y coordinate.
  final double y;

  /// Normalized [0.0, 1.0] width.
  final double width;

  /// Normalized [0.0, 1.0] height.
  final double height;

  final double confidence;

  double get centerX => x + width * 0.5;
  double get centerY => y + height * 0.5;

  factory VisionOcrBlock.fromMap(Map<Object?, Object?> map) => VisionOcrBlock(
    text: map['text']?.toString().trim() ?? '',
    x: (map['x'] as num?)?.toDouble() ?? 0.0,
    y: (map['y'] as num?)?.toDouble() ?? 0.0,
    width: (map['w'] as num?)?.toDouble() ?? 0.0,
    height: (map['h'] as num?)?.toDouble() ?? 0.0,
    confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
  );
}

class VisionOcrResult {
  const VisionOcrResult({
    required this.text,
    required this.lines,
    required this.confidence,
    this.blocks = const [],
  });

  final String text;
  final List<String> lines;
  final double confidence;
  final List<VisionOcrBlock> blocks;

  bool get isNotEmpty => text.trim().isNotEmpty;
}

/// On-device Apple Vision (`VNRecognizeTextRequest`) handwriting OCR bridge.
/// Runs 100% locally on iPadOS & macOS with zero API calls and zero network latency.
class AppleVisionOcrService {
  static const MethodChannel _channel = MethodChannel(
    'com.kandly.studio/native',
  );

  /// Recognizes handwritten/printed text from PNG image bytes using Apple Vision on-device.
  /// Returns `null` on unsupported platforms (Web/Linux/test harnesses without native handler).
  Future<VisionOcrResult?> recognizePngBytes(
    Uint8List pngBytes, {
    List<String> languages = const ['es-ES', 'en-US'],
  }) async {
    if (kIsWeb || pngBytes.isEmpty) return null;
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'recognizeHandwritingVision',
        {
          'bytes': pngBytes,
          'languages': languages,
        },
      );
      if (raw == null) return null;
      final text = raw['text']?.toString().trim() ?? '';
      final lines = (raw['lines'] as List<dynamic>? ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final blocks = (raw['blocks'] as List<dynamic>? ?? const [])
          .whereType<Map<Object?, Object?>>()
          .map(VisionOcrBlock.fromMap)
          .where((b) => b.text.isNotEmpty)
          .toList();
      final conf = (raw['confidence'] as num?)?.toDouble() ?? 0.0;
      if (text.isEmpty && lines.isEmpty) return null;
      return VisionOcrResult(
        text: text.isNotEmpty ? text : lines.join('\n'),
        lines: lines.isNotEmpty ? lines : text.split('\n'),
        confidence: conf.clamp(0.0, 1.0),
        blocks: blocks,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
