import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/notebook_models.dart';
import 'notebook_repository.dart';

/// Parsed on-device `.cnote` / `.knote.json` bundle along with any optional embedded PDF bytes.
class LocalCnoteParseResult {
  const LocalCnoteParseResult({
    required this.notebook,
    this.embeddedPdfBytes,
  });

  final StudioNotebook notebook;
  final Uint8List? embeddedPdfBytes;
}

/// Pure-Dart, zero-dependency on-device importer for CollaNote (`.cnote`),
/// Kandly portable bundles (`.knote.json`), and PDF metadata.
/// Works 100% offline on iPadOS, macOS, and Web without a Mac LAN server.
class LocalCnoteParser {
  /// Parses a `.cnote` ZIP archive (or `.knote.json` bundle) directly on-device into a [StudioNotebook].
  static StudioNotebook parseCnoteOrBundle({
    required Uint8List bytes,
    required String filename,
    String? titleOverride,
    String? subjectAreaOverride,
    String? folderId,
    String folderName = '',
  }) {
    return parseCnoteWithAssets(
      bytes: bytes,
      filename: filename,
      titleOverride: titleOverride,
      subjectAreaOverride: subjectAreaOverride,
      folderId: folderId,
      folderName: folderName,
    ).notebook;
  }

  /// Parses a `.cnote` archive (or `.knote.json`) and also extracts any embedded PDF background bytes.
  static LocalCnoteParseResult parseCnoteWithAssets({
    required Uint8List bytes,
    required String filename,
    String? titleOverride,
    String? subjectAreaOverride,
    String? folderId,
    String folderName = '',
    String? embeddedPdfAssetRef,
  }) {
    // 1. Check if the uploaded file is a Kandly `.knote.json` portable bundle
    if (filename.toLowerCase().endsWith('.json') ||
        (bytes.isNotEmpty && bytes.first == 0x7B /* '{' */)) {
      try {
        final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        final parsed = StudioNotebook.fromJson(decoded);
        final nbId = generateStudioUuid();
        final nowIso = DateTime.now().toUtc().toIso8601String();
        final remappedPages = [
          for (var i = 0; i < parsed.pages.length; i++)
            parsed.pages[i].copyWith(
              id: generateStudioUuid(),
              notebookId: nbId,
              pageIndex: i,
              updatedAt: nowIso,
            ),
        ];
        return LocalCnoteParseResult(
          notebook: parsed.copyWith(
            id: nbId,
            title: (titleOverride != null && titleOverride.trim().isNotEmpty)
                ? titleOverride.trim()
                : parsed.title,
            subjectArea: subjectAreaOverride ?? parsed.subjectArea,
            folderId: folderId ?? parsed.folderId,
            folderName: folderName.isNotEmpty ? folderName : parsed.folderName,
            pages: remappedPages.isNotEmpty
                ? remappedPages
                : [
                    NotebookPage(
                      id: generateStudioUuid(),
                      notebookId: nbId,
                      pageIndex: 0,
                      updatedAt: nowIso,
                    ),
                  ],
            pageCount: math.max(1, remappedPages.length),
            updatedAt: nowIso,
          ),
        );
      } catch (_) {
        // Not JSON; fall through to ZIP/.cnote parser
      }
    }

    final entries = _readZipEntries(bytes);
    if (entries.isEmpty) {
      throw const FormatException(
        'El archivo no es un paquete .cnote (ZIP) válido o está vacío.',
      );
    }

    // Parse `.cnote` metadata JSON if present (either `<name>.cnote` or `metadata.json`)
    Map<String, dynamic> meta = const {};
    for (final entry in entries.entries) {
      final lowerKey = entry.key.toLowerCase();
      if (lowerKey.endsWith('.cnote') || lowerKey.endsWith('metadata.json')) {
        try {
          final parsed = jsonDecode(utf8.decode(entry.value, allowMalformed: true));
          if (parsed is Map<String, dynamic>) {
            meta = parsed;
            break;
          }
        } catch (_) {}
      }
    }

    final rawSize = meta['size'];
    double logicalW = 1050.0;
    double logicalH = 1485.0;
    if (rawSize is List && rawSize.length >= 2) {
      logicalW = (rawSize[0] as num?)?.toDouble() ?? 1050.0;
      logicalH = (rawSize[1] as num?)?.toDouble() ?? 1485.0;
    }
    if (logicalW <= 1) logicalW = 1050.0;
    if (logicalH <= 1) logicalH = 1485.0;

    final isLandscape = logicalW > logicalH;
    final orientation =
        isLandscape ? PageOrientation.landscape : PageOrientation.portrait;
    final targetW = orientation.width;
    final targetH = orientation.height;
    // Uniform fit-and-center transform onto exact US Letter dimensions (matches collanote_importer.py)
    final uniformScale = math.min(targetW / logicalW, targetH / logicalH);
    final offsetX = (targetW - logicalW * uniformScale) * 0.5;
    final offsetY = (targetH - logicalH * uniformScale) * 0.5;

    final embeddedPdf = _extractEmbeddedPdfBytes(meta);
    final embeddedPdfPages =
        embeddedPdf != null ? estimatePdfPageCount(embeddedPdf) : 0;
    final inferredTemplate = _inferPaperTemplate(meta['paperOrTemplate']);
    final bookmarkedSet = _parseBookmarkedIndices(meta['bookmarks']);

    final cpageNames = entries.keys
        .where((name) => name.toLowerCase().endsWith('.cpage'))
        .toList()
      ..sort((a, b) {
        final aBase = a.split('/').last;
        final bBase = b.split('/').last;
        final aStem = aBase.substring(0, aBase.length - 6);
        final bStem = bBase.substring(0, bBase.length - 6);
        final aNum = int.tryParse(aStem);
        final bNum = int.tryParse(bStem);
        if (aNum != null && bNum != null) return aNum.compareTo(bNum);
        if (aNum != null) return -1;
        if (bNum != null) return 1;
        return a.compareTo(b);
      });

    final nbId = generateStudioUuid();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final metaName = meta['name']?.toString().trim() ?? '';
    final inferredTitle = (titleOverride != null && titleOverride.trim().isNotEmpty)
        ? titleOverride.trim()
        : (metaName.isNotEmpty ? metaName : _cleanBaseTitle(filename));
    final inferredSubject =
        subjectAreaOverride ?? _inferSubjectArea(inferredTitle);

    final pages = <NotebookPage>[];
    var strokeSeq = 0;

    for (var i = 0; i < cpageNames.length; i++) {
      final rawBytes = entries[cpageNames[i]]!;
      final strokes = <InkStroke>[];
      try {
        final pageMap = jsonDecode(
          utf8.decode(rawBytes, allowMalformed: true),
        );
        if (pageMap is Map<String, dynamic>) {
          final dkList = (pageMap['_dkDrawing'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toList();
          final decodedStrokes = _decodeDkDrawing(
            dkList,
            scale: uniformScale,
            offsetX: offsetX,
            offsetY: offsetY,
            nextId: () => 'cn_${i}_${strokeSeq++}',
          );
          strokes.addAll(decodedStrokes);
        }
      } catch (_) {
        // Keep empty page if a specific cpage JSON is malformed
      }
      final hasPdfBg =
          embeddedPdf != null &&
          embeddedPdfAssetRef != null &&
          i < embeddedPdfPages;
      pages.add(
        NotebookPage(
          id: generateStudioUuid(),
          notebookId: nbId,
          pageIndex: i,
          orientation: orientation,
          template: hasPdfBg ? PaperTemplate.blank : inferredTemplate,
          isBookmarked: bookmarkedSet.contains(i),
          pdfAssetPath: hasPdfBg ? embeddedPdfAssetRef : null,
          pdfPageIndex: hasPdfBg ? i : null,
          strokes: strokes,
          updatedAt: nowIso,
        ),
      );
    }

    if (pages.isEmpty) {
      pages.add(
        NotebookPage(
          id: generateStudioUuid(),
          notebookId: nbId,
          pageIndex: 0,
          orientation: orientation,
          template: inferredTemplate,
          updatedAt: nowIso,
        ),
      );
    }

    return LocalCnoteParseResult(
      embeddedPdfBytes: embeddedPdf,
      notebook: StudioNotebook(
        id: nbId,
        title: inferredTitle,
        subjectArea: inferredSubject,
        language: 'es',
        sourceType: 'collanote',
        folderId: folderId,
        folderName: folderName,
        coverColor: '#3B82C4',
        defaultTemplate: inferredTemplate,
        pageCount: pages.length,
        updatedAt: nowIso,
        pages: pages,
      ),
    );
  }

  static Uint8List? _extractEmbeddedPdfBytes(Map<String, dynamic> meta) {
    final imp = meta['importedPdfDatas'];
    if (imp is! List) return null;
    for (final entry in imp) {
      String? rawB64;
      if (entry is String) {
        rawB64 = entry;
      } else if (entry is Map) {
        rawB64 = (entry['data'] ?? entry['pdfData'])?.toString();
      }
      if (rawB64 == null || rawB64.isEmpty) continue;
      try {
        final decoded = base64Decode(rawB64);
        if (decoded.length >= 4 &&
            decoded[0] == 0x25 && // '%'
            decoded[1] == 0x50 && // 'P'
            decoded[2] == 0x44 && // 'D'
            decoded[3] == 0x46) { // 'F'
          return decoded;
        }
      } catch (_) {}
    }
    return null;
  }

  /// Estimates the page count of a raw PDF binary in pure Dart without external dependencies.
  static int estimatePdfPageCount(Uint8List pdfBytes) {
    final text = latin1.decode(pdfBytes, allowInvalid: true);
    // 1. Prefer explicit /Type /Page leaf objects (excluding /Pages)
    final pageLeafMatches = RegExp(r'/Type\s*/Page(?![a-zA-Z])').allMatches(text);
    final leafCount = pageLeafMatches.length;
    if (leafCount > 0 && leafCount <= 2000) {
      return leafCount;
    }
    // 2. Fallback to max /Count N in /Pages dictionary
    var maxCount = 1;
    for (final m in RegExp(r'/Count\s+(\d+)').allMatches(text)) {
      final n = int.tryParse(m.group(1) ?? '');
      if (n != null && n > maxCount && n <= 2000) {
        maxCount = n;
      }
    }
    return maxCount;
  }

  static String _cleanBaseTitle(String filename) {
    var name = filename.split('/').last.split(r'\').last;
    for (final ext in const ['.cnote', '.knote.json', '.json', '.pdf', '.zip']) {
      if (name.toLowerCase().endsWith(ext)) {
        name = name.substring(0, name.length - ext.length);
        break;
      }
    }
    name = name.replaceAll('_', ' ').trim();
    return name.isEmpty ? 'Cuaderno importado' : name;
  }

  static PaperTemplate _inferPaperTemplate(Object? rawTemplate) {
    final s = rawTemplate?.toString().toLowerCase().trim() ?? '';
    if (s.isEmpty) return PaperTemplate.dotGrid;
    if (s.contains('cornell')) return PaperTemplate.cornell;
    if (s.contains('dot')) return PaperTemplate.dotGrid;
    if (s.contains('axis') || s.contains('axes') || s.contains('coord')) {
      return PaperTemplate.axes;
    }
    if (s.contains('grid') ||
        s.contains('graph') ||
        s.contains('square') ||
        s.contains('millimeter') ||
        s.contains('cuadr')) {
      if (s.contains(' s') || s.endsWith('s') || s.contains('small') || s.contains('fine')) {
        return PaperTemplate.gridFine;
      }
      return PaperTemplate.gridMedium;
    }
    if (s.contains('line') || s.contains('rule') || s.contains('rayad')) {
      return PaperTemplate.ruled;
    }
    if (s.contains('blank') || s.contains('empty') || s.contains('white') || s.contains('plain')) {
      return PaperTemplate.blank;
    }
    return PaperTemplate.dotGrid;
  }

  static Set<int> _parseBookmarkedIndices(Object? rawBookmarks) {
    final out = <int>{};
    if (rawBookmarks is! List) return out;
    for (final item in rawBookmarks) {
      if (item is num) {
        out.add(item.toInt());
      } else if (item is Map) {
        final idx = (item['pageIndex'] ?? item['page'] ?? item['index']) as num?;
        if (idx != null) out.add(idx.toInt());
      }
    }
    return out;
  }

  static String _inferSubjectArea(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('quant') ||
        lower.contains('fís') ||
        lower.contains('fis') ||
        lower.contains('phys') ||
        lower.contains('mecán') ||
        lower.contains('mecan') ||
        lower.contains('ópt') ||
        lower.contains('electro')) {
      return 'physics';
    }
    if (lower.contains('alg') ||
        lower.contains('cálc') ||
        lower.contains('calc') ||
        lower.contains('anál') ||
        lower.contains('anal') ||
        lower.contains('geom') ||
        lower.contains('diff') ||
        lower.contains('ecuac') ||
        lower.contains('mat')) {
      return 'mathematics';
    }
    if (lower.contains('comp') ||
        lower.contains('algo') ||
        lower.contains('code') ||
        lower.contains('signal') ||
        lower.contains('ml') ||
        lower.contains('data')) {
      return 'computer_science';
    }
    return 'interdisciplinary';
  }

  // ---------------- CollaNote Protobuf `_dkDrawing` Decoder ----------------

  static List<InkStroke> _decodeDkDrawing(
    List<String> b64Blobs, {
    required double scale,
    required double offsetX,
    required double offsetY,
    required String Function() nextId,
  }) {
    final strokes = <InkStroke>[];
    for (final blob in b64Blobs) {
      if (blob.trim().isEmpty) continue;
      Uint8List raw;
      try {
        raw = base64Decode(blob);
      } catch (_) {
        continue;
      }
      final top = _parseProtoFields(raw);
      for (final strokeRaw in top[(1, 2)] ?? const []) {
        if (strokeRaw is! Uint8List) continue;
        final sf = _parseProtoFields(strokeRaw);
        var strokeId = '';
        final uuidList = sf[(1, 2)];
        if (uuidList != null && uuidList.isNotEmpty && uuidList.first is Uint8List) {
          strokeId = utf8.decode(uuidList.first as Uint8List, allowMalformed: true).trim();
        }
        if (strokeId.isEmpty) strokeId = nextId();

        var baseWidth = 3.0;
        var toolType = 1;
        var r = 0.1;
        var g = 0.09;
        var b = 0.08;
        var a = 1.0;

        final brushList = sf[(3, 2)];
        if (brushList != null && brushList.isNotEmpty && brushList.first is Uint8List) {
          final bf = _parseProtoFields(brushList.first as Uint8List);
          if (bf[(1, 5)]?.isNotEmpty == true) {
            baseWidth = (bf[(1, 5)]!.first as num).toDouble();
          }
          if (bf[(3, 0)]?.isNotEmpty == true) {
            toolType = (bf[(3, 0)]!.first as num).toInt();
          }
          final colorList = bf[(2, 2)];
          if (colorList != null && colorList.isNotEmpty && colorList.first is Uint8List) {
            final cf = _parseProtoFields(colorList.first as Uint8List);
            r = ((cf[(1, 5)]?.firstOrNull as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
            g = ((cf[(2, 5)]?.firstOrNull as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
            b = ((cf[(3, 5)]?.firstOrNull as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
            a = ((cf[(4, 5)]?.firstOrNull as num?)?.toDouble() ?? 1.0).clamp(0.05, 1.0);
          }
        }

        final isHighlighter = toolType == 27 || a < 0.92;
        final scaledBaseWidth = (baseWidth * scale).clamp(0.8, 36.0);
        final points = <InkPoint>[];

        for (final ptRaw in sf[(2, 2)] ?? const []) {
          if (ptRaw is! Uint8List) continue;
          final pf = _parseProtoFields(ptRaw);
          final xVal = pf[(1, 5)]?.firstOrNull as num?;
          final yVal = pf[(2, 5)]?.firstOrNull as num?;
          if (xVal == null || yVal == null) continue;
          final wVal = (pf[(3, 5)]?.firstOrNull as num?)?.toDouble() ?? baseWidth;
          final tsVal = (pf[(4, 1)]?.firstOrNull as num?)?.toDouble() ?? 0.0;
          final pressure =
              baseWidth > 0.1 ? (wVal / baseWidth).clamp(0.4, 1.8) : 1.0;
          points.add(
            InkPoint(
              x: xVal.toDouble() * scale + offsetX,
              y: yVal.toDouble() * scale + offsetY,
              pressure: pressure,
              timestampMs: (tsVal * 1000).round(),
            ),
          );
        }

        if (points.isNotEmpty) {
          final argb =
              (0xFF << 24) |
              ((r * 255).round().clamp(0, 255) << 16) |
              ((g * 255).round().clamp(0, 255) << 8) |
              (b * 255).round().clamp(0, 255);
          strokes.add(
            InkStroke(
              id: strokeId,
              tool: isHighlighter
                  ? InkToolKind.highlighter
                  : InkToolKind.fountainPen,
              colorArgb: argb,
              baseWidth: scaledBaseWidth,
              opacity: isHighlighter ? a.clamp(0.22, 0.42) : 1.0,
              points: points,
            ),
          );
        }
      }
    }
    return strokes;
  }

  static Map<(int, int), List<Object>> _parseProtoFields(Uint8List buf) {
    final fields = <(int, int), List<Object>>{};
    final bd = ByteData.sublistView(buf);
    var pos = 0;
    final len = buf.length;
    while (pos < len) {
      final tagRes = _readVarint(buf, pos);
      if (tagRes == null) break;
      final tag = tagRes.$1;
      pos = tagRes.$2;
      final fieldNum = tag >> 3;
      final wireType = tag & 0x07;
      Object val;
      if (wireType == 0) {
        final vRes = _readVarint(buf, pos);
        if (vRes == null) break;
        val = vRes.$1;
        pos = vRes.$2;
      } else if (wireType == 1) {
        if (pos + 8 > len) break;
        val = bd.getFloat64(pos, Endian.little);
        pos += 8;
      } else if (wireType == 2) {
        final lRes = _readVarint(buf, pos);
        if (lRes == null) break;
        final subLen = lRes.$1;
        pos = lRes.$2;
        if (subLen < 0 || pos + subLen > len) break;
        val = Uint8List.sublistView(buf, pos, pos + subLen);
        pos += subLen;
      } else if (wireType == 5) {
        if (pos + 4 > len) break;
        val = bd.getFloat32(pos, Endian.little);
        pos += 4;
      } else {
        break;
      }
      fields.putIfAbsent((fieldNum, wireType), () => []).add(val);
    }
    return fields;
  }

  static (int, int)? _readVarint(Uint8List buf, int start) {
    var result = 0;
    var factor = 1;
    var pos = start;
    var count = 0;
    while (pos < buf.length && count < 10) {
      final b = buf[pos++];
      if (count < 7) {
        result += (b & 0x7F) * factor;
        factor *= 128;
      }
      if ((b & 0x80) == 0) return (result, pos);
      count++;
    }
    return null;
  }

  // ---------------- Pure-Dart ZIP + ZIP64 + RFC-1951 Raw Inflate Reader ----------------

  static int _readUint64LE(ByteData bd, int offset) {
    final lo = bd.getUint32(offset, Endian.little);
    final hi = bd.getUint32(offset + 4, Endian.little);
    return lo + (hi * 0x100000000);
  }

  /// Parses ZIP64 Extended Information Extra Field (Header ID 0x0001) when
  /// 32-bit Central Directory fields contain 0xFFFFFFFF sentinels.
  static ({int uncompSize, int compSize, int localHeaderOffset})
      _resolveZip64ExtraFields({
    required Uint8List data,
    required ByteData bd,
    required int extraStart,
    required int extraLen,
    required int uncompSize32,
    required int compSize32,
    required int localHeaderOffset32,
  }) {
    var uncomp = uncompSize32;
    var comp = compSize32;
    var localOff = localHeaderOffset32;
    final needsUncomp = uncompSize32 == 0xFFFFFFFF;
    final needsComp = compSize32 == 0xFFFFFFFF;
    final needsLocalOff = localHeaderOffset32 == 0xFFFFFFFF;
    if (!needsUncomp && !needsComp && !needsLocalOff) {
      return (uncompSize: uncomp, compSize: comp, localHeaderOffset: localOff);
    }

    final extraEnd = math.min(data.length, extraStart + extraLen);
    var pos = extraStart;
    while (pos + 4 <= extraEnd) {
      final headerId = bd.getUint16(pos, Endian.little);
      final fieldSize = bd.getUint16(pos + 2, Endian.little);
      pos += 4;
      if (pos + fieldSize > extraEnd) break;
      if (headerId == 0x0001) {
        var fPos = pos;
        final fEnd = pos + fieldSize;
        if (needsUncomp && fPos + 8 <= fEnd) {
          uncomp = _readUint64LE(bd, fPos);
          fPos += 8;
        }
        if (needsComp && fPos + 8 <= fEnd) {
          comp = _readUint64LE(bd, fPos);
          fPos += 8;
        }
        if (needsLocalOff && fPos + 8 <= fEnd) {
          localOff = _readUint64LE(bd, fPos);
          fPos += 8;
        }
        break;
      }
      pos += fieldSize;
    }
    return (uncompSize: uncomp, compSize: comp, localHeaderOffset: localOff);
  }

  static Map<String, Uint8List> _readZipEntries(Uint8List data) {
    final result = <String, Uint8List>{};
    if (data.length < 22) return result;
    final bd = ByteData.sublistView(data);

    // Find End of Central Directory (EOCD) signature 0x06054b50 from end
    var eocdOffset = -1;
    final minSearch = math.max(0, data.length - 65557);
    for (var i = data.length - 22; i >= minSearch; i--) {
      if (bd.getUint32(i, Endian.little) == 0x06054b50) {
        eocdOffset = i;
        break;
      }
    }

    if (eocdOffset >= 0) {
      var totalEntries = bd.getUint16(eocdOffset + 10, Endian.little);
      var cdOffset = bd.getUint32(eocdOffset + 16, Endian.little);

      // Resolve ZIP64 EOCD Locator (0x07064b50) + ZIP64 EOCD (0x06064b50) if present
      if ((totalEntries == 0xFFFF || cdOffset == 0xFFFFFFFF) &&
          eocdOffset >= 20) {
        final locOff = eocdOffset - 20;
        if (bd.getUint32(locOff, Endian.little) == 0x07064b50) {
          final z64EocdOff = _readUint64LE(bd, locOff + 8);
          if (z64EocdOff >= 0 &&
              z64EocdOff + 56 <= data.length &&
              bd.getUint32(z64EocdOff, Endian.little) == 0x06064b50) {
            totalEntries = _readUint64LE(bd, z64EocdOff + 32);
            cdOffset = _readUint64LE(bd, z64EocdOff + 48);
          }
        }
      }

      var cursor = cdOffset;
      for (var idx = 0; idx < totalEntries; idx++) {
        if (cursor + 46 > data.length) break;
        if (bd.getUint32(cursor, Endian.little) != 0x02014b50) break;
        final method = bd.getUint16(cursor + 10, Endian.little);
        final compSize32 = bd.getUint32(cursor + 20, Endian.little);
        final uncompSize32 = bd.getUint32(cursor + 24, Endian.little);
        final nameLen = bd.getUint16(cursor + 28, Endian.little);
        final extraLen = bd.getUint16(cursor + 30, Endian.little);
        final commentLen = bd.getUint16(cursor + 32, Endian.little);
        final localHeaderOffset32 = bd.getUint32(cursor + 42, Endian.little);

        if (cursor + 46 + nameLen > data.length) break;
        final name = utf8.decode(
          Uint8List.sublistView(data, cursor + 46, cursor + 46 + nameLen),
          allowMalformed: true,
        );
        final extraStart = cursor + 46 + nameLen;
        final resolved = _resolveZip64ExtraFields(
          data: data,
          bd: bd,
          extraStart: extraStart,
          extraLen: extraLen,
          uncompSize32: uncompSize32,
          compSize32: compSize32,
          localHeaderOffset32: localHeaderOffset32,
        );
        cursor += 46 + nameLen + extraLen + commentLen;

        if (name.endsWith('/')) continue;
        final localHeaderOffset = resolved.localHeaderOffset;
        final compSize = resolved.compSize;
        if (localHeaderOffset < 0 || localHeaderOffset + 30 > data.length) {
          continue;
        }
        if (bd.getUint32(localHeaderOffset, Endian.little) != 0x04034b50) {
          continue;
        }

        final localNameLen = bd.getUint16(localHeaderOffset + 26, Endian.little);
        final localExtraLen = bd.getUint16(localHeaderOffset + 28, Endian.little);
        final dataStart = localHeaderOffset + 30 + localNameLen + localExtraLen;
        if (compSize < 0 || dataStart + compSize > data.length) continue;

        final slice = Uint8List.sublistView(data, dataStart, dataStart + compSize);
        _storeExtractedEntry(result, name, method, slice);
      }
    }

    // Fallback: sequential Local File Header scanner (recovers archives with missing/truncated EOCD)
    if (result.isEmpty) {
      _scanLocalZipHeadersFallback(data, bd, result);
    }
    return result;
  }

  static void _storeExtractedEntry(
    Map<String, Uint8List> result,
    String name,
    int method,
    Uint8List slice,
  ) {
    if (method == 0) {
      result[name] = Uint8List.fromList(slice);
    } else if (method == 8) {
      try {
        result[name] = _RawInflate(slice).inflate();
      } catch (err) {
        if (name.toLowerCase().endsWith('.cpage')) {
          throw FormatException('Error descomprimiendo $name en .cnote: $err');
        }
      }
    }
  }

  static void _scanLocalZipHeadersFallback(
    Uint8List data,
    ByteData bd,
    Map<String, Uint8List> result,
  ) {
    var pos = 0;
    while (pos + 30 <= data.length) {
      if (bd.getUint32(pos, Endian.little) != 0x04034b50) break;
      final flags = bd.getUint16(pos + 6, Endian.little);
      final method = bd.getUint16(pos + 8, Endian.little);
      final compSize32 = bd.getUint32(pos + 18, Endian.little);
      final uncompSize32 = bd.getUint32(pos + 22, Endian.little);
      final nameLen = bd.getUint16(pos + 26, Endian.little);
      final extraLen = bd.getUint16(pos + 28, Endian.little);
      final dataStart = pos + 30 + nameLen + extraLen;
      if (dataStart > data.length) break;

      final name = utf8.decode(
        Uint8List.sublistView(data, pos + 30, pos + 30 + nameLen),
        allowMalformed: true,
      );
      final resolved = _resolveZip64ExtraFields(
        data: data,
        bd: bd,
        extraStart: pos + 30 + nameLen,
        extraLen: extraLen,
        uncompSize32: uncompSize32,
        compSize32: compSize32,
        localHeaderOffset32: pos,
      );
      var compSize = resolved.compSize;
      final hasDataDescriptor = (flags & 0x0008) != 0;

      if (hasDataDescriptor && (compSize == 0 || compSize == 0xFFFFFFFF)) {
        // Locate next PK header (data descriptor 0x08074b50 or next local header 0x04034b50 / CD 0x02014b50)
        var scan = dataStart;
        var foundEnd = -1;
        var descriptorBytes = 0;
        while (scan + 4 <= data.length) {
          final sig = bd.getUint32(scan, Endian.little);
          if (sig == 0x08074b50) {
            foundEnd = scan;
            // ZIP64 descriptor = 24 bytes (sig+crc+8+8), standard = 16 bytes (sig+crc+4+4)
            final nextAfter24 = scan + 24;
            final isZ64Desc = nextAfter24 + 4 <= data.length &&
                (bd.getUint32(nextAfter24, Endian.little) == 0x04034b50 ||
                    bd.getUint32(nextAfter24, Endian.little) == 0x02014b50);
            descriptorBytes = isZ64Desc ? 24 : 16;
            break;
          }
          if (sig == 0x04034b50 || sig == 0x02014b50) {
            foundEnd = scan;
            descriptorBytes = 0;
            break;
          }
          scan++;
        }
        if (foundEnd < dataStart) break;
        compSize = foundEnd - dataStart;
        if (!name.endsWith('/')) {
          _storeExtractedEntry(
            result,
            name,
            method,
            Uint8List.sublistView(data, dataStart, foundEnd),
          );
        }
        pos = foundEnd + descriptorBytes;
      } else {
        if (compSize < 0 || dataStart + compSize > data.length) break;
        if (!name.endsWith('/')) {
          _storeExtractedEntry(
            result,
            name,
            method,
            Uint8List.sublistView(data, dataStart, dataStart + compSize),
          );
        }
        pos = dataStart + compSize;
      }
    }
  }
}

/// Clean RFC 1951 raw DEFLATE (Inflate) decoder in pure Dart (works identically on iOS, macOS, and Web).
class _RawInflate {
  _RawInflate(this._src);

  final Uint8List _src;
  int _bytePos = 0;
  int _bitBuf = 0;
  int _bitCount = 0;

  static const _lengthBase = [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31,
    35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258,
  ];
  static const _lengthExtra = [
    0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2,
    3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0,
  ];
  static const _distBase = [
    1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193,
    257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193,
    12289, 16385, 24577,
  ];
  static const _distExtra = [
    0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6,
    7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13,
  ];
  static const _codeLengthOrder = [
    16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15,
  ];

  int _readBits(int count) {
    while (_bitCount < count) {
      if (_bytePos >= _src.length) {
        throw const FormatException('Unexpected EOF in deflate stream');
      }
      _bitBuf |= _src[_bytePos++] << _bitCount;
      _bitCount += 8;
    }
    final val = _bitBuf & ((1 << count) - 1);
    _bitBuf >>= count;
    _bitCount -= count;
    return val;
  }

  void _alignByte() {
    _bitBuf = 0;
    _bitCount = 0;
  }

  Uint8List inflate() {
    final out = <int>[];
    var isFinal = false;
    while (!isFinal) {
      isFinal = _readBits(1) == 1;
      final btype = _readBits(2);
      if (btype == 0) {
        _alignByte();
        if (_bytePos + 4 > _src.length) {
          throw const FormatException('Truncated stored deflate block');
        }
        final len = _src[_bytePos] | (_src[_bytePos + 1] << 8);
        _bytePos += 4; // skip len + nlen
        if (_bytePos + len > _src.length) {
          throw const FormatException('Truncated stored deflate payload');
        }
        out.addAll(Uint8List.sublistView(_src, _bytePos, _bytePos + len));
        _bytePos += len;
      } else if (btype == 1) {
        final litLens = List<int>.filled(288, 0);
        for (var i = 0; i <= 143; i++) {
          litLens[i] = 8;
        }
        for (var i = 144; i <= 255; i++) {
          litLens[i] = 9;
        }
        for (var i = 256; i <= 279; i++) {
          litLens[i] = 7;
        }
        for (var i = 280; i <= 287; i++) {
          litLens[i] = 8;
        }
        final distLens = List<int>.filled(32, 5);
        _inflateBlock(
          _HuffmanTable.fromLengths(litLens),
          _HuffmanTable.fromLengths(distLens),
          out,
        );
      } else if (btype == 2) {
        final hlit = _readBits(5) + 257;
        final hdist = _readBits(5) + 1;
        final hclen = _readBits(4) + 4;
        final clLens = List<int>.filled(19, 0);
        for (var i = 0; i < hclen; i++) {
          clLens[_codeLengthOrder[i]] = _readBits(3);
        }
        final clTable = _HuffmanTable.fromLengths(clLens);
        final allLens = List<int>.filled(hlit + hdist, 0);
        var idx = 0;
        while (idx < allLens.length) {
          final sym = _decodeSymbol(clTable);
          if (sym < 16) {
            allLens[idx++] = sym;
          } else if (sym == 16) {
            final rep = _readBits(2) + 3;
            final prev = idx > 0 ? allLens[idx - 1] : 0;
            for (var r = 0; r < rep && idx < allLens.length; r++) {
              allLens[idx++] = prev;
            }
          } else if (sym == 17) {
            final rep = _readBits(3) + 3;
            idx = math.min(allLens.length, idx + rep);
          } else if (sym == 18) {
            final rep = _readBits(7) + 11;
            idx = math.min(allLens.length, idx + rep);
          }
        }
        _inflateBlock(
          _HuffmanTable.fromLengths(allLens.sublist(0, hlit)),
          _HuffmanTable.fromLengths(allLens.sublist(hlit)),
          out,
        );
      } else {
        throw const FormatException('Invalid deflate block type 3');
      }
    }
    return Uint8List.fromList(out);
  }

  int _decodeSymbol(_HuffmanTable table) {
    var code = 0;
    for (var len = 1; len <= table.maxBits; len++) {
      code = (code << 1) | _readBits(1);
      final sym = table.lookup(len, code);
      if (sym >= 0) return sym;
    }
    throw const FormatException('Invalid Huffman code in deflate stream');
  }

  void _inflateBlock(
    _HuffmanTable litTable,
    _HuffmanTable distTable,
    List<int> out,
  ) {
    while (true) {
      final sym = _decodeSymbol(litTable);
      if (sym < 256) {
        out.add(sym);
      } else if (sym == 256) {
        return;
      } else {
        final lenIdx = sym - 257;
        if (lenIdx < 0 || lenIdx >= _lengthBase.length) {
          throw const FormatException('Invalid length symbol');
        }
        final length = _lengthBase[lenIdx] + _readBits(_lengthExtra[lenIdx]);
        final distSym = _decodeSymbol(distTable);
        if (distSym < 0 || distSym >= _distBase.length) {
          throw const FormatException('Invalid distance symbol');
        }
        final dist = _distBase[distSym] + _readBits(_distExtra[distSym]);
        var copyPos = out.length - dist;
        if (copyPos < 0) {
          throw const FormatException('Invalid back-reference distance');
        }
        for (var i = 0; i < length; i++) {
          out.add(out[copyPos++]);
        }
      }
    }
  }
}

class _HuffmanTable {
  _HuffmanTable(this._tables, this.maxBits);

  final Map<int, Map<int, int>> _tables;
  final int maxBits;

  factory _HuffmanTable.fromLengths(List<int> lengths) {
    var maxLen = 0;
    for (final l in lengths) {
      if (l > maxLen) maxLen = l;
    }
    final blCount = List<int>.filled(maxLen + 1, 0);
    for (final l in lengths) {
      if (l > 0) blCount[l]++;
    }
    final nextCode = List<int>.filled(maxLen + 1, 0);
    var code = 0;
    for (var bits = 1; bits <= maxLen; bits++) {
      code = (code + blCount[bits - 1]) << 1;
      nextCode[bits] = code;
    }
    final tables = <int, Map<int, int>>{};
    for (var sym = 0; sym < lengths.length; sym++) {
      final len = lengths[sym];
      if (len > 0) {
        final c = nextCode[len]++;
        tables.putIfAbsent(len, () => {})[c] = sym;
      }
    }
    return _HuffmanTable(tables, maxLen);
  }

  int lookup(int bitLen, int code) => _tables[bitLen]?[code] ?? -1;
}
