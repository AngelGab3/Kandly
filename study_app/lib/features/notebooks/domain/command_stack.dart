import 'notebook_models.dart';

/// Encapsulates a reversible page mutation and the incremental delta ops it emits for sync.
class PageEditCommand {
  const PageEditCommand({
    required this.description,
    required this.apply,
    required this.revert,
    required this.forwardOps,
    required this.backwardOps,
  });

  final String description;
  final NotebookPage Function(NotebookPage page) apply;
  final NotebookPage Function(NotebookPage page) revert;
  final List<NotebookOp> forwardOps;
  final List<NotebookOp> backwardOps;
}

/// Deep per-page Undo / Redo command stack.
class PageCommandStack {
  PageCommandStack({this.maxDepth = 150});

  final int maxDepth;
  final List<PageEditCommand> _undoStack = [];
  final List<PageEditCommand> _redoStack = [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  int get undoDepth => _undoStack.length;
  int get redoDepth => _redoStack.length;

  int _dispatchCounter = 0;

  List<NotebookOp> _mintFreshOps(List<NotebookOp> templateOps, String phase) {
    final ts = DateTime.now().microsecondsSinceEpoch;
    return [
      for (final op in templateOps)
        NotebookOp(
          clientOpId: '${op.clientOpId}_${phase}_${ts}_${_dispatchCounter++}',
          notebookId: op.notebookId,
          pageId: op.pageId,
          opType: op.opType,
          payload: op.payload,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
    ];
  }

  ({NotebookPage page, List<NotebookOp> ops}) execute(
    NotebookPage current,
    PageEditCommand command,
  ) {
    final nextPage = command.apply(current);
    _undoStack.add(command);
    if (_undoStack.length > maxDepth) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
    return (page: nextPage, ops: _mintFreshOps(command.forwardOps, 'do'));
  }

  ({NotebookPage page, List<NotebookOp> ops})? undo(NotebookPage current) {
    if (_undoStack.isEmpty) return null;
    final cmd = _undoStack.removeLast();
    final prevPage = cmd.revert(current);
    _redoStack.add(cmd);
    return (page: prevPage, ops: _mintFreshOps(cmd.backwardOps, 'undo'));
  }

  ({NotebookPage page, List<NotebookOp> ops})? redo(NotebookPage current) {
    if (_redoStack.isEmpty) return null;
    final cmd = _redoStack.removeLast();
    final nextPage = cmd.apply(current);
    _undoStack.add(cmd);
    return (page: nextPage, ops: _mintFreshOps(cmd.forwardOps, 'redo'));
  }

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }
}

/// Helper constructors for standard reversible page commands.
class PageCommands {
  static int _seq = 0;

  static String _opId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  static PageEditCommand batch({
    required String description,
    required List<PageEditCommand> commands,
  }) {
    return PageEditCommand(
      description: description,
      apply: (page) {
        var cur = page;
        for (final c in commands) {
          cur = c.apply(cur);
        }
        return cur;
      },
      revert: (page) {
        var cur = page;
        for (final c in commands.reversed) {
          cur = c.revert(cur);
        }
        return cur;
      },
      forwardOps: [for (final c in commands) ...c.forwardOps],
      backwardOps: [for (final c in commands.reversed) ...c.backwardOps],
    );
  }

  static PageEditCommand addStroke(
    String notebookId,
    String pageId,
    InkStroke stroke,
  ) {
    return PageEditCommand(
      description: 'Añadir trazo',
      apply: (p) => p.copyWith(strokes: [...p.strokes, stroke]),
      revert: (p) =>
          p.copyWith(strokes: p.strokes.where((s) => s.id != stroke.id).toList()),
      forwardOps: [
        NotebookOp(
          clientOpId: _opId('add_st'),
          notebookId: notebookId,
          pageId: pageId,
          opType: 'add_stroke',
          payload: {'stroke': stroke.toJson()},
        ),
      ],
      backwardOps: [
        NotebookOp(
          clientOpId: _opId('del_st'),
          notebookId: notebookId,
          pageId: pageId,
          opType: 'delete_stroke',
          payload: {'stroke_id': stroke.id},
        ),
      ],
    );
  }

  static PageEditCommand replaceStrokes({
    required String notebookId,
    required String pageId,
    required List<InkStroke> removed,
    required List<InkStroke> added,
    String description = 'Editar trazos',
  }) {
    final removedIds = removed.map((s) => s.id).toSet();
    final addedIds = added.map((s) => s.id).toSet();
    return PageEditCommand(
      description: description,
      apply: (p) => p.copyWith(
        strokes: [
          ...p.strokes.where((s) => !removedIds.contains(s.id)),
          ...added,
        ],
      ),
      revert: (p) => p.copyWith(
        strokes: [
          ...p.strokes.where((s) => !addedIds.contains(s.id)),
          ...removed,
        ],
      ),
      forwardOps: [
        NotebookOp(
          clientOpId: _opId('rep_f'),
          notebookId: notebookId,
          pageId: pageId,
          opType: 'replace_strokes',
          payload: {
            'remove_ids': removedIds.toList(),
            'add_strokes': added.map((s) => s.toJson()).toList(),
          },
        ),
      ],
      backwardOps: [
        NotebookOp(
          clientOpId: _opId('rep_b'),
          notebookId: notebookId,
          pageId: pageId,
          opType: 'replace_strokes',
          payload: {
            'remove_ids': addedIds.toList(),
            'add_strokes': removed.map((s) => s.toJson()).toList(),
          },
        ),
      ],
    );
  }

  static PageEditCommand upsertObject({
    required String notebookId,
    required String pageId,
    required CanvasObject nextObject,
    CanvasObject? previousObject,
  }) {
    return PageEditCommand(
      description: previousObject == null ? 'Insertar objeto' : 'Editar objeto',
      apply: (p) => p.copyWith(
        objects: [
          ...p.objects.where((o) => o.id != nextObject.id),
          nextObject,
        ],
      ),
      revert: (p) => p.copyWith(
        objects: [
          ...p.objects.where((o) => o.id != nextObject.id),
          ?previousObject,
        ],
      ),
      forwardOps: [
        NotebookOp(
          clientOpId: _opId('obj_up'),
          notebookId: notebookId,
          pageId: pageId,
          opType: 'upsert_object',
          payload: {'object': nextObject.toJson()},
        ),
      ],
      backwardOps: previousObject != null
          ? [
              NotebookOp(
                clientOpId: _opId('obj_rev'),
                notebookId: notebookId,
                pageId: pageId,
                opType: 'upsert_object',
                payload: {'object': previousObject.toJson()},
              ),
            ]
          : [
              NotebookOp(
                clientOpId: _opId('obj_del'),
                notebookId: notebookId,
                pageId: pageId,
                opType: 'delete_object',
                payload: {'object_id': nextObject.id},
              ),
            ],
    );
  }

  static PageEditCommand deleteObject({
    required String notebookId,
    required String pageId,
    required CanvasObject object,
  }) {
    return PageEditCommand(
      description: 'Eliminar objeto',
      apply: (p) =>
          p.copyWith(objects: p.objects.where((o) => o.id != object.id).toList()),
      revert: (p) => p.copyWith(objects: [...p.objects, object]),
      forwardOps: [
        NotebookOp(
          clientOpId: _opId('obj_rm'),
          notebookId: notebookId,
          pageId: pageId,
          opType: 'delete_object',
          payload: {'object_id': object.id},
        ),
      ],
      backwardOps: [
        NotebookOp(
          clientOpId: _opId('obj_rs'),
          notebookId: notebookId,
          pageId: pageId,
          opType: 'upsert_object',
          payload: {'object': object.toJson()},
        ),
      ],
    );
  }
}
