String humanSubjectLabel(String rawArea) {
  final s = rawArea.trim().toLowerCase();
  if (s.contains('phys') || s.contains('fís') || s.contains('fis') || s.contains('mech') || s.contains('quant')) {
    return 'Física';
  }
  if (s.contains('math') || s.contains('mat') || s.contains('alg') || s.contains('geom') || s.contains('calc')) {
    return 'Matemáticas';
  }
  if (s.contains('comp') || s.contains('cs') || s.contains('algo') || s.contains('prog') || s.contains('ml')) {
    return 'Computación';
  }
  if (s.isEmpty || s == 'general' || s == 'interdisciplinary') {
    return 'Interdisciplinario';
  }
  return rawArea[0].toUpperCase() + rawArea.substring(1).replaceAll('_', ' ');
}

String humanArchetypeLabel(String rawArchetype) {
  return switch (rawArchetype.trim().toLowerCase()) {
    'oral_synthesis' => 'Síntesis Oral',
    'hypothesis_breaker' => 'Ruptura de Hipótesis',
    'visual_prediction' => 'Predicción Visual',
    'semantic_bridge' => 'Puente Semántico',
    'conceptual_intuition' => 'Intuición Conceptual',
    'formal_proof_derivation' || 'formal_derivation' => 'Derivación Formal',
    'counterexample_edge_case' || 'boundary_case' => 'Caso Límite',
    'mathematical_physics' => 'Física Matemática',
    _ => _fallbackTitle(rawArchetype),
  };
}

String _fallbackTitle(String raw) {
  final clean = raw.trim().replaceAll('_', ' ');
  if (clean.isEmpty) return 'Concepto Nuclear';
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
