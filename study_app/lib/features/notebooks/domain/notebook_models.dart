import 'dart:ui' show Color, Offset, Rect;

const double kLetterPortraitWidth = 816.0;
const double kLetterPortraitHeight = 1056.0;
const double kLetterLandscapeWidth = 1056.0;
const double kLetterLandscapeHeight = 816.0;

enum PageOrientation {
  portrait('portrait'),
  landscape('landscape');

  const PageOrientation(this.wire);
  final String wire;

  static PageOrientation fromWire(String? value) {
    return value == 'landscape'
        ? PageOrientation.landscape
        : PageOrientation.portrait;
  }

  double get width =>
      this == landscape ? kLetterLandscapeWidth : kLetterPortraitWidth;
  double get height =>
      this == landscape ? kLetterLandscapeHeight : kLetterPortraitHeight;
}

enum PaperTemplate {
  blank('blank', 'Blanco'),
  gridFine('grid_fine', 'Cuadrícula fina'),
  gridMedium('grid_medium', 'Cuadrícula media'),
  dotGrid('dot_grid', 'Puntos'),
  ruled('ruled', 'Rayado'),
  cornell('cornell', 'Cornell'),
  axes('axes', 'Ejes');

  const PaperTemplate(this.wire, this.label);
  final String wire;
  final String label;

  static PaperTemplate fromWire(String? value) {
    for (final t in PaperTemplate.values) {
      if (t.wire == value) return t;
    }
    return PaperTemplate.dotGrid;
  }
}

enum InkToolKind {
  fountainPen('fountain_pen', 'Estilográfica'),
  technicalPen('technical_pen', 'Técnico'),
  brush('brush', 'Pincel'),
  pencil('pencil', 'Lápiz grafito'),
  dottedPen('dotted_pen', 'Punteado'),
  dashedPen('dashed_pen', 'Guionado'),
  outlinePen('outline_pen', 'Contorno'),
  highlighter('highlighter', 'Resaltador'),
  autoShape('auto_shape', 'Auto-forma');

  const InkToolKind(this.wire, this.label);
  final String wire;
  final String label;

  static InkToolKind fromWire(String? value) {
    for (final t in InkToolKind.values) {
      if (t.wire == value) return t;
    }
    return InkToolKind.fountainPen;
  }
}

enum CanvasToolMode {
  pan,
  fountainPen,
  technicalPen,
  brush,
  pencil,
  dottedPen,
  dashedPen,
  outlinePen,
  highlighter,
  eraserVector,
  eraserPartial,
  lassoFreehand,
  lassoRect,
  textBox,
  latexBox,
  imageInsert,
  laser,
  eyedropper,
}

enum EditorialDocumentMode {
  localOnly(
    'local_only',
    'Local (sin IA)',
    'Convierte tus apuntes 100% en tu dispositivo con Apple Vision y el motor geométrico local, sin usar IA.',
  ),
  faithfulClean(
    'faithful_clean',
    'Fiel limpio',
    'Respeta 100% tus apuntes, jerarquía, ecuaciones y diagramas sin inventar texto.',
  ),
  enrichedStudy(
    'enriched_study',
    'Estudio enriquecido',
    'Mantiene tus notas fieles y añade aclaraciones en bloques "Nota de apoyo".',
  );

  const EditorialDocumentMode(this.wire, this.label, this.description);
  final String wire;
  final String label;
  final String description;

  static EditorialDocumentMode fromWire(String? raw) {
    for (final m in EditorialDocumentMode.values) {
      if (m.wire == raw || m.name == raw) return m;
    }
    return EditorialDocumentMode.faithfulClean;
  }
}

enum NotebookCoverStyle {
  classic('classic', 'Clásica'),
  geometric('geometric', 'Geométrica'),
  minimal('minimal', 'Minimal'),
  editorial('editorial', 'Editorial');

  const NotebookCoverStyle(this.wire, this.label);
  final String wire;
  final String label;

  static NotebookCoverStyle fromWire(String? value) {
    for (final s in NotebookCoverStyle.values) {
      if (s.wire == value) return s;
    }
    return NotebookCoverStyle.classic;
  }
}

class NotebookFolder {
  const NotebookFolder({
    required this.id,
    required this.name,
    this.subjectArea = 'interdisciplinary',
    this.coverColor = '#3B82C4',
    this.includeInFlashcards = true,
    this.sortOrder = 0,
    this.notebookCount = 0,
    this.createdAt = '',
    this.updatedAt = '',
  });

  final String id;
  final String name;
  final String subjectArea;
  final String coverColor;
  final bool includeInFlashcards;
  final int sortOrder;
  final int notebookCount;
  final String createdAt;
  final String updatedAt;

  NotebookFolder copyWith({
    String? id,
    String? name,
    String? subjectArea,
    String? coverColor,
    bool? includeInFlashcards,
    int? sortOrder,
    int? notebookCount,
    String? createdAt,
    String? updatedAt,
  }) => NotebookFolder(
    id: id ?? this.id,
    name: name ?? this.name,
    subjectArea: subjectArea ?? this.subjectArea,
    coverColor: coverColor ?? this.coverColor,
    includeInFlashcards: includeInFlashcards ?? this.includeInFlashcards,
    sortOrder: sortOrder ?? this.sortOrder,
    notebookCount: notebookCount ?? this.notebookCount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'subject_area': subjectArea,
    'cover_color': coverColor,
    'include_in_flashcards': includeInFlashcards,
    'sort_order': sortOrder,
    'notebook_count': notebookCount,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory NotebookFolder.fromJson(Map<String, dynamic> json) => NotebookFolder(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? 'Carpeta',
    subjectArea: json['subject_area']?.toString() ?? 'interdisciplinary',
    coverColor: json['cover_color']?.toString() ?? '#3B82C4',
    includeInFlashcards: json['include_in_flashcards'] != false,
    sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    notebookCount: (json['notebook_count'] as num?)?.toInt() ?? 0,
    createdAt: json['created_at']?.toString() ?? '',
    updatedAt: json['updated_at']?.toString() ?? '',
  );
}

enum CanvasObjectType {
  text('text'),
  latex('latex'),
  image('image'),
  svgGraphic('svg_graphic'),
  audioTrack('audio_track'),
  socraticNote('socratic_note');

  const CanvasObjectType(this.wire);
  final String wire;

  static CanvasObjectType fromWire(String? value) {
    for (final t in CanvasObjectType.values) {
      if (t.wire == value) return t;
    }
    return CanvasObjectType.text;
  }
}

enum AutoShapeKind {
  line,
  arrow,
  triangle,
  rectangle,
  circle,
  ellipse,
  arc,
  axes2D,
  axes3D,
}

class AnchorBBox {
  const AnchorBBox({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double width;
  final double height;

  Rect toRect() => Rect.fromLTWH(x, y, width, height);

  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'width': width,
    'height': height,
  };

  factory AnchorBBox.fromRect(Rect r) => AnchorBBox(
    x: r.left.clamp(0.0, double.infinity),
    y: r.top.clamp(0.0, double.infinity),
    width: r.width.clamp(1.0, double.infinity),
    height: r.height.clamp(1.0, double.infinity),
  );

  factory AnchorBBox.fromJson(Map<String, dynamic> json) => AnchorBBox(
    x: (json['x'] as num?)?.toDouble() ?? 0.0,
    y: (json['y'] as num?)?.toDouble() ?? 0.0,
    width: ((json['width'] as num?)?.toDouble() ?? 100.0).clamp(1.0, 4000.0),
    height: ((json['height'] as num?)?.toDouble() ?? 60.0).clamp(1.0, 4000.0),
  );

  static AnchorBBox? parseQueryParam(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.split(',');
    if (parts.length != 4) return null;
    final vals = parts.map((e) => double.tryParse(e.trim())).toList();
    if (vals.any((v) => v == null)) return null;
    return AnchorBBox(
      x: vals[0]!,
      y: vals[1]!,
      width: vals[2]!.clamp(1.0, 4000.0),
      height: vals[3]!.clamp(1.0, 4000.0),
    );
  }

  String toQueryParam() =>
      '${x.toStringAsFixed(1)},${y.toStringAsFixed(1)},${width.toStringAsFixed(1)},${height.toStringAsFixed(1)}';
}

class InkPoint {
  const InkPoint({
    required this.x,
    required this.y,
    this.pressure = 1.0,
    this.tilt = 0.0,
    this.timestampMs = 0,
    this.audioOffsetMs,
  });

  final double x;
  final double y;
  final double pressure;
  final double tilt;
  final int timestampMs;
  final int? audioOffsetMs;

  Offset get offset => Offset(x, y);

  InkPoint copyWith({
    double? x,
    double? y,
    double? pressure,
    double? tilt,
    int? timestampMs,
    int? audioOffsetMs,
  }) => InkPoint(
    x: x ?? this.x,
    y: y ?? this.y,
    pressure: pressure ?? this.pressure,
    tilt: tilt ?? this.tilt,
    timestampMs: timestampMs ?? this.timestampMs,
    audioOffsetMs: audioOffsetMs ?? this.audioOffsetMs,
  );

  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'p': pressure,
    'tilt': tilt,
    't': timestampMs,
    if (audioOffsetMs != null) 'audio_ms': audioOffsetMs,
  };

  factory InkPoint.fromJson(Map<String, dynamic> json) => InkPoint(
    x: (json['x'] as num?)?.toDouble() ?? 0.0,
    y: (json['y'] as num?)?.toDouble() ?? 0.0,
    pressure: (json['p'] as num?)?.toDouble() ?? 1.0,
    tilt: (json['tilt'] as num?)?.toDouble() ?? 0.0,
    timestampMs: (json['t'] as num?)?.toInt() ?? 0,
    audioOffsetMs: (json['audio_ms'] as num?)?.toInt(),
  );
}

class InkStroke {
  const InkStroke({
    required this.id,
    required this.tool,
    required this.colorArgb,
    required this.baseWidth,
    required this.points,
    this.opacity = 1.0,
    this.isStraightLine = false,
    this.groupId,
    this.audioStartMs,
  });

  final String id;
  final InkToolKind tool;
  final int colorArgb;
  final double baseWidth;
  final double opacity;
  final bool isStraightLine;
  final String? groupId;
  final int? audioStartMs;
  final List<InkPoint> points;

  Color get color => Color(colorArgb);
  bool get isHighlighter => tool == InkToolKind.highlighter;

  Rect get bounds {
    if (points.isEmpty) return Rect.zero;
    var minX = points.first.x;
    var maxX = points.first.x;
    var minY = points.first.y;
    var maxY = points.first.y;
    for (final p in points) {
      if (p.x < minX) minX = p.x;
      if (p.x > maxX) maxX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.y > maxY) maxY = p.y;
    }
    final pad = baseWidth * 1.2 + 2.0;
    return Rect.fromLTRB(minX - pad, minY - pad, maxX + pad, maxY + pad);
  }

  InkStroke copyWith({
    String? id,
    InkToolKind? tool,
    int? colorArgb,
    double? baseWidth,
    double? opacity,
    bool? isStraightLine,
    String? groupId,
    int? audioStartMs,
    List<InkPoint>? points,
  }) => InkStroke(
    id: id ?? this.id,
    tool: tool ?? this.tool,
    colorArgb: colorArgb ?? this.colorArgb,
    baseWidth: baseWidth ?? this.baseWidth,
    opacity: opacity ?? this.opacity,
    isStraightLine: isStraightLine ?? this.isStraightLine,
    groupId: groupId ?? this.groupId,
    audioStartMs: audioStartMs ?? this.audioStartMs,
    points: points ?? this.points,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'tool': tool.wire,
    'color': colorArgb,
    'base_width': baseWidth,
    'opacity': opacity,
    'is_straight_line': isStraightLine,
    if (groupId != null) 'group_id': groupId,
    if (audioStartMs != null) 'audio_start_ms': audioStartMs,
    'points': points.map((p) => p.toJson()).toList(),
  };

  factory InkStroke.fromJson(Map<String, dynamic> json) => InkStroke(
    id: json['id']?.toString() ?? '',
    tool: InkToolKind.fromWire(json['tool']?.toString()),
    colorArgb: (json['color'] as num?)?.toInt() ?? 0xFF1A1816,
    baseWidth: (json['base_width'] as num?)?.toDouble() ?? 2.6,
    opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
    isStraightLine: json['is_straight_line'] == true,
    groupId: json['group_id']?.toString(),
    audioStartMs: (json['audio_start_ms'] as num?)?.toInt(),
    points: (json['points'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(InkPoint.fromJson)
        .toList(),
  );
}

class CanvasObject {
  const CanvasObject({
    required this.id,
    required this.pageId,
    required this.objectType,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.rotation = 0.0,
    this.zIndex = 0,
    this.data = const {},
  });

  final String id;
  final String pageId;
  final CanvasObjectType objectType;
  final double x;
  final double y;
  final double width;
  final double height;
  final double rotation;
  final int zIndex;
  final Map<String, dynamic> data;

  Rect get rect => Rect.fromLTWH(x, y, width, height);

  CanvasObject copyWith({
    String? id,
    String? pageId,
    CanvasObjectType? objectType,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    int? zIndex,
    Map<String, dynamic>? data,
  }) => CanvasObject(
    id: id ?? this.id,
    pageId: pageId ?? this.pageId,
    objectType: objectType ?? this.objectType,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    rotation: rotation ?? this.rotation,
    zIndex: zIndex ?? this.zIndex,
    data: data ?? this.data,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'page_id': pageId,
    'object_type': objectType.wire,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation,
    'z_index': zIndex,
    'data': data,
  };

  factory CanvasObject.fromJson(Map<String, dynamic> json) => CanvasObject(
    id: json['id']?.toString() ?? '',
    pageId: json['page_id']?.toString() ?? '',
    objectType: CanvasObjectType.fromWire(json['object_type']?.toString()),
    x: (json['x'] as num?)?.toDouble() ?? 0.0,
    y: (json['y'] as num?)?.toDouble() ?? 0.0,
    width: (json['width'] as num?)?.toDouble() ?? 180.0,
    height: (json['height'] as num?)?.toDouble() ?? 64.0,
    rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
    zIndex: (json['z_index'] as num?)?.toInt() ?? 0,
    data: json['data'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(json['data'] as Map<String, dynamic>)
        : const {},
  );
}

class NotebookPage {
  const NotebookPage({
    required this.id,
    required this.notebookId,
    required this.pageIndex,
    this.orientation = PageOrientation.portrait,
    this.template = PaperTemplate.dotGrid,
    this.isBookmarked = false,
    this.pdfAssetPath,
    this.pdfPageIndex,
    this.audioAssetPath,
    this.audioDurationMs = 0,
    this.ocrMarkdown = '',
    this.structuredDocMarkdown = '',
    this.strokes = const [],
    this.objects = const [],
    this.updatedAt = '',
  });

  final String id;
  final String notebookId;
  final int pageIndex;
  final PageOrientation orientation;
  final PaperTemplate template;
  final bool isBookmarked;
  final String? pdfAssetPath;
  final int? pdfPageIndex;
  final String? audioAssetPath;
  final int audioDurationMs;
  final String ocrMarkdown;
  final String structuredDocMarkdown;
  final List<InkStroke> strokes;
  final List<CanvasObject> objects;
  final String updatedAt;

  double get width => orientation.width;
  double get height => orientation.height;

  NotebookPage copyWith({
    String? id,
    String? notebookId,
    int? pageIndex,
    PageOrientation? orientation,
    PaperTemplate? template,
    bool? isBookmarked,
    String? pdfAssetPath,
    int? pdfPageIndex,
    String? audioAssetPath,
    int? audioDurationMs,
    String? ocrMarkdown,
    String? structuredDocMarkdown,
    List<InkStroke>? strokes,
    List<CanvasObject>? objects,
    String? updatedAt,
  }) => NotebookPage(
    id: id ?? this.id,
    notebookId: notebookId ?? this.notebookId,
    pageIndex: pageIndex ?? this.pageIndex,
    orientation: orientation ?? this.orientation,
    template: template ?? this.template,
    isBookmarked: isBookmarked ?? this.isBookmarked,
    pdfAssetPath: pdfAssetPath ?? this.pdfAssetPath,
    pdfPageIndex: pdfPageIndex ?? this.pdfPageIndex,
    audioAssetPath: audioAssetPath ?? this.audioAssetPath,
    audioDurationMs: audioDurationMs ?? this.audioDurationMs,
    ocrMarkdown: ocrMarkdown ?? this.ocrMarkdown,
    structuredDocMarkdown:
        structuredDocMarkdown ?? this.structuredDocMarkdown,
    strokes: strokes ?? this.strokes,
    objects: objects ?? this.objects,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'notebook_id': notebookId,
    'page_index': pageIndex,
    'orientation': orientation.wire,
    'template': template.wire,
    'is_bookmarked': isBookmarked,
    'pdf_asset_path': pdfAssetPath,
    'pdf_page_index': pdfPageIndex,
    'page_width': width,
    'page_height': height,
    'audio_asset_path': audioAssetPath,
    'audio_duration_ms': audioDurationMs,
    'ocr_markdown': ocrMarkdown,
    'structured_doc_markdown': structuredDocMarkdown,
    'strokes': strokes.map((s) => s.toJson()).toList(),
    'objects': objects.map((o) => o.toJson()).toList(),
    'updated_at': updatedAt,
  };

  factory NotebookPage.fromJson(Map<String, dynamic> json) => NotebookPage(
    id: json['id']?.toString() ?? '',
    notebookId: json['notebook_id']?.toString() ?? '',
    pageIndex: (json['page_index'] as num?)?.toInt() ?? 0,
    orientation: PageOrientation.fromWire(json['orientation']?.toString()),
    template: PaperTemplate.fromWire(json['template']?.toString()),
    isBookmarked: json['is_bookmarked'] == true,
    pdfAssetPath: json['pdf_asset_path']?.toString(),
    pdfPageIndex: (json['pdf_page_index'] as num?)?.toInt(),
    audioAssetPath: json['audio_asset_path']?.toString(),
    audioDurationMs: (json['audio_duration_ms'] as num?)?.toInt() ?? 0,
    ocrMarkdown: json['ocr_markdown']?.toString() ?? '',
    structuredDocMarkdown: json['structured_doc_markdown']?.toString() ?? '',
    strokes: (json['strokes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(InkStroke.fromJson)
        .toList(),
    objects: (json['objects'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CanvasObject.fromJson)
        .toList(),
    updatedAt: json['updated_at']?.toString() ?? '',
  );
}

class StudioNotebook {
  const StudioNotebook({
    required this.id,
    required this.title,
    required this.subjectArea,
    this.language = 'es',
    this.sourceType = 'kandly_native',
    this.folderId,
    this.folderName = '',
    this.coverColor = '#E65C00',
    this.coverStyle = NotebookCoverStyle.classic,
    this.includeInFlashcards = true,
    this.structuredDocMarkdown = '',
    this.defaultTemplate = PaperTemplate.dotGrid,
    this.pageCount = 0,
    this.updatedAt = '',
    this.pages = const [],
    this.latestOpSeq = 0,
  });

  final String id;
  final String title;
  final String subjectArea;
  final String language;
  final String sourceType;
  final String? folderId;
  final String folderName;
  final String coverColor;
  final NotebookCoverStyle coverStyle;
  final bool includeInFlashcards;
  final String structuredDocMarkdown;
  final PaperTemplate defaultTemplate;
  final int pageCount;
  final String updatedAt;
  final List<NotebookPage> pages;
  final int latestOpSeq;

  StudioNotebook copyWith({
    String? id,
    String? title,
    String? subjectArea,
    String? language,
    String? sourceType,
    String? folderId,
    bool clearFolderId = false,
    String? folderName,
    String? coverColor,
    NotebookCoverStyle? coverStyle,
    bool? includeInFlashcards,
    String? structuredDocMarkdown,
    PaperTemplate? defaultTemplate,
    int? pageCount,
    String? updatedAt,
    List<NotebookPage>? pages,
    int? latestOpSeq,
  }) => StudioNotebook(
    id: id ?? this.id,
    title: title ?? this.title,
    subjectArea: subjectArea ?? this.subjectArea,
    language: language ?? this.language,
    sourceType: sourceType ?? this.sourceType,
    folderId: clearFolderId ? null : (folderId ?? this.folderId),
    folderName: folderName ?? this.folderName,
    coverColor: coverColor ?? this.coverColor,
    coverStyle: coverStyle ?? this.coverStyle,
    includeInFlashcards: includeInFlashcards ?? this.includeInFlashcards,
    structuredDocMarkdown:
        structuredDocMarkdown ?? this.structuredDocMarkdown,
    defaultTemplate: defaultTemplate ?? this.defaultTemplate,
    pageCount: pageCount ?? this.pageCount,
    updatedAt: updatedAt ?? this.updatedAt,
    pages: pages ?? this.pages,
    latestOpSeq: latestOpSeq ?? this.latestOpSeq,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subject_area': subjectArea,
    'language': language,
    'source_type': sourceType,
    'folder_id': folderId,
    'folder_name': folderName,
    'cover_color': coverColor,
    'cover_style': coverStyle.wire,
    'include_in_flashcards': includeInFlashcards,
    'structured_doc_markdown': structuredDocMarkdown,
    'default_template': defaultTemplate.wire,
    'page_count': pages.isNotEmpty ? pages.length : pageCount,
    'updated_at': updatedAt,
    'pages': pages.map((p) => p.toJson()).toList(),
    'latest_op_seq': latestOpSeq,
  };

  factory StudioNotebook.fromJson(Map<String, dynamic> json) {
    final parsedPages = (json['pages'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(NotebookPage.fromJson)
        .toList();
    return StudioNotebook(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Sin título',
      subjectArea: json['subject_area']?.toString() ?? 'mathematics',
      language: json['language']?.toString() ?? 'es',
      sourceType: json['source_type']?.toString() ?? 'kandly_native',
      folderId: json['folder_id']?.toString(),
      folderName: json['folder_name']?.toString() ?? '',
      coverColor: json['cover_color']?.toString() ?? '#E65C00',
      coverStyle: NotebookCoverStyle.fromWire(json['cover_style']?.toString()),
      includeInFlashcards: json['include_in_flashcards'] != false,
      structuredDocMarkdown: json['structured_doc_markdown']?.toString() ?? '',
      defaultTemplate: PaperTemplate.fromWire(
        json['default_template']?.toString(),
      ),
      pageCount: (json['page_count'] as num?)?.toInt() ?? parsedPages.length,
      updatedAt: json['updated_at']?.toString() ?? '',
      pages: parsedPages,
      latestOpSeq: (json['latest_op_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class GenerateStructuredDocResult {
  const GenerateStructuredDocResult({
    required this.markdown,
    required this.latexDocument,
    required this.updatedAt,
    this.source = 'local',
  });

  final String markdown;
  final String latexDocument;
  final String updatedAt;
  final String source;
}

class GenerateFlashcardsResult {
  const GenerateFlashcardsResult({
    required this.processedNotebooks,
    required this.createdCards,
    required this.cardIds,
    required this.message,
  });

  final int processedNotebooks;
  final int createdCards;
  final List<String> cardIds;
  final String message;
}

class NotebookOp {
  const NotebookOp({
    required this.clientOpId,
    required this.notebookId,
    required this.opType,
    required this.payload,
    this.pageId,
    this.createdAt,
  });

  final String clientOpId;
  final String notebookId;
  final String? pageId;
  final String opType;
  final Map<String, dynamic> payload;
  final String? createdAt;

  Map<String, dynamic> toApiJson() => {
    'client_op_id': clientOpId,
    if (pageId != null) 'page_id': pageId,
    'op_type': opType,
    'payload': payload,
    if (createdAt != null) 'created_at': createdAt,
  };
}

class PageAnchorMarker {
  const PageAnchorMarker({
    required this.cardId,
    required this.conceptId,
    required this.notebookId,
    required this.pageId,
    required this.pageIndex,
    required this.title,
    required this.archetype,
    this.anchorBbox,
    this.stability,
    this.difficulty,
    this.retrievability = 0.0,
    this.reps = 0,
    this.hasHypercorrection = false,
    this.due = '',
  });

  final String cardId;
  final String conceptId;
  final String notebookId;
  final String pageId;
  final int pageIndex;
  final String title;
  final String archetype;
  final AnchorBBox? anchorBbox;
  final double? stability;
  final double? difficulty;
  final double retrievability;
  final int reps;
  final bool hasHypercorrection;
  final String due;

  factory PageAnchorMarker.fromJson(Map<String, dynamic> json) =>
      PageAnchorMarker(
        cardId: json['card_id']?.toString() ?? '',
        conceptId: json['concept_id']?.toString() ?? '',
        notebookId: json['notebook_id']?.toString() ?? '',
        pageId: json['page_id']?.toString() ?? '',
        pageIndex: (json['page_index'] as num?)?.toInt() ?? 0,
        title: json['title']?.toString() ?? '',
        archetype: json['archetype']?.toString() ?? 'oral_synthesis',
        anchorBbox: json['anchor_bbox'] is Map<String, dynamic>
            ? AnchorBBox.fromJson(json['anchor_bbox'] as Map<String, dynamic>)
            : null,
        stability: (json['stability'] as num?)?.toDouble(),
        difficulty: (json['difficulty'] as num?)?.toDouble(),
        retrievability: (json['retrievability'] as num?)?.toDouble() ?? 0.0,
        reps: (json['reps'] as num?)?.toInt() ?? 0,
        hasHypercorrection: json['has_hypercorrection'] == true,
        due: json['due']?.toString() ?? '',
      );
}

class LassoAuditResult {
  const LassoAuditResult({
    required this.verdict,
    required this.marginalNote,
    required this.socraticQuestion,
    this.missingHypotheses = const [],
  });

  final String verdict;
  final String marginalNote;
  final String socraticQuestion;
  final List<String> missingHypotheses;

  factory LassoAuditResult.fromJson(Map<String, dynamic> json) =>
      LassoAuditResult(
        verdict: json['verdict']?.toString() ?? 'needs_hypothesis',
        marginalNote: json['marginal_note']?.toString() ?? '',
        socraticQuestion: json['socratic_question']?.toString() ?? '',
        missingHypotheses: (json['missing_hypotheses'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}

class LassoGraphicResult {
  const LassoGraphicResult({
    required this.ok,
    required this.engine,
    required this.svgContent,
    required this.assetUrl,
    required this.sourceCode,
    this.auditApproved = true,
    this.error,
  });

  final bool ok;
  final String engine;
  final String svgContent;
  final String assetUrl;
  final String sourceCode;
  final bool auditApproved;
  final String? error;

  factory LassoGraphicResult.fromJson(Map<String, dynamic> json) =>
      LassoGraphicResult(
        ok: json['ok'] == true,
        engine: json['engine']?.toString() ?? 'tikz',
        svgContent: json['svg_content']?.toString() ?? '',
        assetUrl: json['asset_url']?.toString() ?? '',
        sourceCode: json['source_code']?.toString() ?? '',
        auditApproved: json['audit_approved'] != false,
        error: json['error']?.toString(),
      );
}

class LassoDistillResult {
  const LassoDistillResult({
    required this.conceptId,
    required this.conceptTitle,
    required this.cardIds,
    this.anchors = const [],
  });

  final String conceptId;
  final String conceptTitle;
  final List<String> cardIds;
  final List<PageAnchorMarker> anchors;

  factory LassoDistillResult.fromJson(Map<String, dynamic> json) =>
      LassoDistillResult(
        conceptId: json['concept_id']?.toString() ?? '',
        conceptTitle: json['concept_title']?.toString() ?? '',
        cardIds: (json['card_ids'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        anchors: (json['anchors'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(PageAnchorMarker.fromJson)
            .toList(),
      );
}

class NotebookSearchHit {
  const NotebookSearchHit({
    required this.notebookId,
    required this.notebookTitle,
    required this.subjectArea,
    required this.pageId,
    required this.pageIndex,
    required this.snippet,
    required this.score,
    this.anchorBbox,
  });

  final String notebookId;
  final String notebookTitle;
  final String subjectArea;
  final String pageId;
  final int pageIndex;
  final String snippet;
  final double score;
  final AnchorBBox? anchorBbox;

  factory NotebookSearchHit.fromJson(Map<String, dynamic> json) =>
      NotebookSearchHit(
        notebookId: json['notebook_id']?.toString() ?? '',
        notebookTitle: json['notebook_title']?.toString() ?? '',
        subjectArea: json['subject_area']?.toString() ?? 'interdisciplinary',
        pageId: json['page_id']?.toString() ?? '',
        pageIndex: (json['page_index'] as num?)?.toInt() ?? 0,
        snippet: json['snippet']?.toString() ?? '',
        score: (json['score'] as num?)?.toDouble() ?? 0.0,
        anchorBbox: json['anchor_bbox'] is Map<String, dynamic>
            ? AnchorBBox.fromJson(json['anchor_bbox'] as Map<String, dynamic>)
            : null,
      );
}

class VaultCommitInfo {
  const VaultCommitInfo({
    required this.commitHash,
    required this.shortHash,
    required this.timestamp,
    required this.message,
    this.filesChanged = const [],
  });

  final String commitHash;
  final String shortHash;
  final String timestamp;
  final String message;
  final List<String> filesChanged;

  factory VaultCommitInfo.fromJson(Map<String, dynamic> json) =>
      VaultCommitInfo(
        commitHash: json['commit_hash']?.toString() ?? '',
        shortHash: json['short_hash']?.toString() ?? '',
        timestamp: json['timestamp']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        filesChanged: (json['files_changed'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}
