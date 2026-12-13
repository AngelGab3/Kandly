String humanSubjectLabel(String rawArea) {
  final s = rawArea.trim().toLowerCase();
  if (s.contains('phys') ||
      s.contains('fís') ||
      s.contains('fis') ||
      s.contains('mech') ||
      s.contains('quant')) {
    return 'Física';
  }
  if (s.contains('math') ||
      s.contains('mat') ||
      s.contains('alg') ||
      s.contains('geom') ||
      s.contains('calc')) {
    return 'Matemáticas';
  }
  if (s.contains('comp') ||
      s.contains('cs') ||
      s.contains('algo') ||
      s.contains('prog') ||
      s.contains('ml')) {
    return 'Computación';
  }
  if (s.isEmpty || s == 'general' || s == 'interdisciplinary') {
    return 'Interdisciplinario';
  }
  return rawArea[0].toUpperCase() + rawArea.substring(1).replaceAll('_', ' ');
}

String humanArchetypeLabel(String rawArchetype) {
  return switch (rawArchetype.trim().toLowerCase()) {
    'oral_synthesis' => 'Síntesis oral',
    'hypothesis_breaker' => 'Ruptura de hipótesis',
    'visual_prediction' => 'Predicción visual',
    'semantic_bridge' => 'Puente semántico',
    'conceptual_intuition' => 'Intuición conceptual',
    'formal_proof_derivation' || 'formal_derivation' => 'Derivación formal',
    'counterexample_edge_case' || 'boundary_case' => 'Caso límite',
    'mathematical_physics' => 'Física matemática',
    _ => _fallbackTitle(rawArchetype),
  };
}

String _fallbackTitle(String raw) {
  final clean = raw.trim().replaceAll('_', ' ');
  if (clean.isEmpty) return 'Concepto nuclear';
  return clean[0].toUpperCase() + clean.substring(1);
}

String formatDueShort(String? iso) {
  if (iso == null || iso.isEmpty) return 'Ahora';
  final dt = DateTime.tryParse(iso);
  if (dt == null) return iso;
  final now = DateTime.now().toUtc();
  final diff = dt.toUtc().difference(now);
  if (diff.inMinutes <= 5) return 'Ahora';
  if (diff.inHours < 24) return 'en ${diff.inHours.clamp(1, 23)} h';
  return 'en ${diff.inDays} d';
}

String formatLongSpanishDate(DateTime dt) {
  const weekdays = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];
  const months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  return '${weekdays[dt.weekday - 1]}, ${dt.day} de ${months[dt.month - 1]}';
}

String formatSessionEstimate(int dueCount) {
  if (dueCount <= 0) return 'Sin conceptos pendientes hoy';
  final mins = (dueCount * 3).clamp(3, 90);
  final word = dueCount == 1 ? 'concepto' : 'conceptos';
  return '$dueCount $word para hoy · ~$mins min';
}

String humanRatingLabel(int rating) {
  return switch (rating) {
    1 => 'Otra vez',
    2 => 'Difícil',
    3 => 'Bien',
    4 => 'Fácil',
    _ => 'Bien',
  };
}
