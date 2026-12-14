import 'dart:convert';
import 'dart:math' as math;

import '../../session/domain/study_models.dart';
import 'notebook_models.dart';

enum LocalStudyUnitKind {
  callout,
  equation,
  svgDiagram,
  bulletGroup,
  conditional,
  definition,
  paragraph,
}

class LocalStudyUnit {
  const LocalStudyUnit({
    required this.kind,
    required this.sectionTitle,
    required this.content,
    this.label = '',
    this.contextText = '',
    this.labels = const [],
    this.items = const [],
  });

  final LocalStudyUnitKind kind;
  final String sectionTitle;
  final String content;
  final String label;
  final String contextText;
  final List<String> labels;
  final List<String> items;
}

class LocalFlashcardEngine {
  const LocalFlashcardEngine._();

  static const Set<String> _stopwords = {
    // Spanish
    'a', 'al', 'algo', 'algunas', 'algunos', 'ante', 'antes', 'asi', 'aun',
    'bajo', 'bien', 'cada', 'casi', 'como', 'con', 'contra', 'cual', 'cuando',
    'de', 'del', 'desde', 'donde', 'dos', 'el', 'ella', 'ellas', 'ellos',
    'en', 'entre', 'era', 'es', 'esa', 'esas', 'ese', 'eso', 'esos', 'esta',
    'estan', 'estas', 'este', 'esto', 'estos', 'fue', 'ha', 'han', 'hasta',
    'hay', 'la', 'las', 'le', 'les', 'lo', 'los', 'mas', 'me', 'mi', 'mismo',
    'muy', 'ni', 'no', 'nos', 'nuestra', 'nuestro', 'o', 'otra', 'otro',
    'para', 'pero', 'por', 'porque', 'puede', 'que', 'quien', 'se', 'sea',
    'segun', 'ser', 'si', 'sin', 'sobre', 'solo', 'son', 'su', 'sus', 'tal',
    'tambien', 'tan', 'tanto', 'te', 'tiene', 'tienen', 'todo', 'todos',
    'tras', 'tu', 'un', 'una', 'unas', 'uno', 'unos', 'ya', 'y',
    // English
    'about', 'above', 'after', 'all', 'also', 'am', 'an', 'and', 'any',
    'are', 'as', 'at', 'be', 'been', 'before', 'being', 'below', 'between',
    'both', 'but', 'by', 'can', 'could', 'did', 'do', 'does', 'doing',
    'down', 'during', 'each', 'few', 'for', 'from', 'further', 'had', 'has',
    'have', 'having', 'he', 'her', 'here', 'hers', 'him', 'his', 'how',
    'if', 'in', 'into', 'is', 'it', 'its', 'itself', 'just', 'may',
    'more', 'most', 'my', 'nor', 'not', 'now', 'of', 'off', 'on',
    'once', 'only', 'or', 'other', 'our', 'out', 'over', 'own', 'same',
    'she', 'should', 'so', 'some', 'such', 'than', 'that', 'the', 'their',
    'them', 'then', 'there', 'these', 'they', 'this', 'those', 'through',
    'to', 'too', 'under', 'until', 'up', 'very', 'was', 'we', 'were',
    'what', 'when', 'where', 'which', 'while', 'who', 'whom', 'why', 'will',
    'with', 'would', 'you', 'your',
    // Generic boilerplate
    'pagina', 'page', 'nota', 'cuaderno', 'notebook', 'apunte', 'apuntes',
    'resumen', 'summary', 'estudio', 'study',
  };

  static String _stripAccents(String input) {
    const map = {
      'á': 'a',
      'à': 'a',
      'ä': 'a',
      'â': 'a',
      'é': 'e',
      'è': 'e',
      'ë': 'e',
      'ê': 'e',
      'í': 'i',
      'ì': 'i',
      'ï': 'i',
      'î': 'i',
      'ó': 'o',
      'ò': 'o',
      'ö': 'o',
      'ô': 'o',
      'ú': 'u',
      'ù': 'u',
      'ü': 'u',
      'û': 'u',
      'ñ': 'n',
    };
    final lower = input.toLowerCase();
    final sb = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }

  static List<String> _tokenize(String raw) {
    final cleaned = _stripAccents(raw)
        .replaceAll(RegExp(r'<svg[\s\S]*?</svg>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\\[a-zA-Z]+'), ' ')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    return cleaned
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 3 && !_stopwords.contains(t))
        .toList();
  }

  static Map<String, double> _char3GramVector(String raw) {
    final norm = _stripAccents(raw)
        .replaceAll(RegExp(r'<svg[\s\S]*?</svg>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (norm.length < 3) return const {};
    final counts = <String, double>{};
    for (var i = 0; i <= norm.length - 3; i++) {
      final gram = norm.substring(i, i + 3);
      if (gram.trim().length < 2) continue;
      counts[gram] = (counts[gram] ?? 0.0) + 1.0;
    }
    return counts;
  }

  static double _cosineMap(Map<String, double> a, Map<String, double> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;
    var dot = 0.0;
    var na = 0.0;
    var nb = 0.0;
    for (final v in a.values) {
      na += v * v;
    }
    for (final v in b.values) {
      nb += v * v;
    }
    if (na <= 0.0 || nb <= 0.0) return 0.0;
    for (final e in a.entries) {
      final bv = b[e.key];
      if (bv != null) dot += e.value * bv;
    }
    return dot / (math.sqrt(na) * math.sqrt(nb));
  }

  /// Combines token TF overlap and character 3-gram cosine similarity in [0.0, 1.0].
  static double hybridSemanticSimilarity(String a, String b) {
    final toksA = _tokenize(a);
    final toksB = _tokenize(b);
    var tokenSim = 0.0;
    if (toksA.isNotEmpty && toksB.isNotEmpty) {
      final setA = toksA.toSet();
      final setB = toksB.toSet();
      final inter = setA.intersection(setB).length;
      final union = setA.union(setB).length;
      tokenSim = union == 0 ? 0.0 : inter / union;
    }
    final gramSim = _cosineMap(_char3GramVector(a), _char3GramVector(b));
    return (0.55 * tokenSim + 0.45 * gramSim).clamp(0.0, 1.0);
  }

  /// Extracts top technical terms and symbolic LaTeX tokens for speech-to-text & rubric hints.
  static List<String> extractGlossaryTerms(String text, {int maxTerms = 6}) {
    final freq = <String, double>{};
    final displayForm = <String, String>{};

    // Prefer capitalized/technical terms and multi-char tokens
    final wordRe = RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñ]{3,}(?:-[A-Za-zÁÉÍÓÚáéíóúÑñ]{2,})?');
    for (final m in wordRe.allMatches(text)) {
      final rawWord = m.group(0)!;
      final key = _stripAccents(rawWord);
      if (_stopwords.contains(key) || key.length < 3) continue;
      final isProper = RegExp(r'^[A-ZÁÉÍÓÚÑ]').hasMatch(rawWord);
      final weight = (isProper ? 1.4 : 1.0) + math.min(key.length, 14) * 0.05;
      freq[key] = (freq[key] ?? 0.0) + weight;
      displayForm.putIfAbsent(key, () => rawWord);
    }

    // Include key LaTeX macros/symbols if present
    final texSymbols = <String>[];
    for (final m in RegExp(r'\\(?:frac|int|sum|nabla|partial|ket|bra|Delta|omega|psi|phi|theta|lambda)\b').allMatches(text)) {
      final sym = m.group(0)!;
      if (!texSymbols.contains(sym)) texSymbols.add(sym);
    }

    final ranked = freq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final out = <String>[];
    for (final e in ranked) {
      if (out.length >= maxTerms) break;
      out.add(displayForm[e.key] ?? e.key);
    }
    for (final s in texSymbols) {
      if (out.length >= maxTerms) break;
      out.add(s);
    }
    return out;
  }

  /// Strips YAML frontmatter and parses Markdown + LaTeX + inline `<svg>` into atomic study units.
  static List<LocalStudyUnit> parseDocumentUnits(String markdown) {
    final lines = markdown.replaceAll('\r\n', '\n').split('\n');
    var i = 0;
    if (lines.isNotEmpty && lines.first.trim() == '---') {
      i = 1;
      while (i < lines.length && lines[i].trim() != '---') {
        i++;
      }
      if (i < lines.length) i++;
    }

    final units = <LocalStudyUnit>[];
    var currentSection = '';
    var lastTextContext = '';

    bool isIgnoredBoilerplate(String s) {
      final low = _stripAccents(s);
      return low.contains('se detectaron') && low.contains('trazos manuscritos');
    }

    while (i < lines.length) {
      final raw = lines[i];
      final trimmed = raw.trim();

      if (trimmed.isEmpty || trimmed == '---' || trimmed == '***') {
        i++;
        continue;
      }
      if (trimmed.startsWith('```')) {
        i++;
        continue;
      }

      // Headings
      final headMatch = RegExp(r'^#{1,3}\s+(.+)$').firstMatch(trimmed);
      if (headMatch != null) {
        final heading = headMatch.group(1)!.trim();
        if (!RegExp(r'^(?:Página|Page)\s+\d+$', caseSensitive: false)
            .hasMatch(heading)) {
          currentSection = heading;
        }
        i++;
        continue;
      }

      // Inline <svg> diagram
      if (trimmed.startsWith('<svg')) {
        final buf = StringBuffer(raw);
        while (!buf.toString().contains('</svg>') && i + 1 < lines.length) {
          i++;
          buf.writeln();
          buf.write(lines[i]);
        }
        i++;
        final svg = buf.toString().trim();
        final labels = _extractSvgTextLabels(svg);
        units.add(
          LocalStudyUnit(
            kind: LocalStudyUnitKind.svgDiagram,
            sectionTitle: currentSection,
            content: svg,
            contextText: lastTextContext,
            labels: labels,
          ),
        );
        continue;
      }

      // Display math $$...$$
      if (trimmed.startsWith(r'$$')) {
        final eqBuf = StringBuffer();
        if (trimmed.length > 4 && trimmed.endsWith(r'$$')) {
          eqBuf.write(trimmed.substring(2, trimmed.length - 2).trim());
          i++;
        } else {
          final rest = trimmed.substring(2).trim();
          if (rest.isNotEmpty) eqBuf.writeln(rest);
          i++;
          while (i < lines.length && !lines[i].trim().endsWith(r'$$')) {
            eqBuf.writeln(lines[i].trim());
            i++;
          }
          if (i < lines.length) {
            final last = lines[i].trim();
            final before = last.substring(0, last.length - 2).trim();
            if (before.isNotEmpty) eqBuf.writeln(before);
            i++;
          }
        }
        final eq = eqBuf.toString().trim();
        if (eq.isNotEmpty) {
          // Peek ahead for immediate post-context if no pre-context exists
          var ctx = lastTextContext;
          if (ctx.isEmpty && i < lines.length) {
            final nextT = lines[i].trim();
            if (nextT.isNotEmpty &&
                !nextT.startsWith('#') &&
                !nextT.startsWith('<svg') &&
                !nextT.startsWith(r'$$')) {
              ctx = nextT;
            }
          }
          units.add(
            LocalStudyUnit(
              kind: LocalStudyUnitKind.equation,
              sectionTitle: currentSection,
              content: eq,
              contextText: ctx,
            ),
          );
        }
        continue;
      }

      // Blockquote callouts (> **Teorema:** ...)
      if (trimmed.startsWith('>')) {
        final qLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          var part = lines[i].trim().substring(1).trim();
          if (part.isNotEmpty) qLines.add(part);
          i++;
        }
        final joined = qLines.join(' ').trim();
        if (joined.isNotEmpty && !isIgnoredBoilerplate(joined)) {
          final labelMatch = RegExp(r'^\*\*([^*]+?)\*\*\s*(.*)$').firstMatch(joined);
          var label = '';
          var body = joined;
          if (labelMatch != null) {
            label = labelMatch.group(1)!.replaceAll(RegExp(r':\s*$'), '').trim();
            body = labelMatch.group(2)!.replaceFirst(RegExp(r'^:\s*'), '').trim();
          }
          units.add(
            LocalStudyUnit(
              kind: LocalStudyUnitKind.callout,
              sectionTitle: currentSection,
              content: body.isNotEmpty ? body : joined,
              label: label,
            ),
          );
          lastTextContext = body.isNotEmpty ? body : joined;
        }
        continue;
      }

      // Bullet / numbered list group
      if (RegExp(r'^\s*(?:[-*]|\d+\.)\s+').hasMatch(raw)) {
        final bulletItems = <String>[];
        while (i < lines.length &&
            RegExp(r'^\s*(?:[-*]|\d+\.)\s+').hasMatch(lines[i])) {
          final item = lines[i]
              .trim()
              .replaceFirst(RegExp(r'^(?:[-*]|\d+\.)\s+'), '')
              .trim();
          if (item.isNotEmpty) bulletItems.add(item);
          i++;
        }
        if (bulletItems.isNotEmpty) {
          units.add(
            LocalStudyUnit(
              kind: LocalStudyUnitKind.bulletGroup,
              sectionTitle: currentSection,
              content: bulletItems.join('\n'),
              items: bulletItems,
            ),
          );
          lastTextContext = bulletItems.join('. ');
        }
        continue;
      }

      // Regular paragraph block
      final pLines = <String>[];
      while (i < lines.length) {
        final cur = lines[i].trim();
        if (cur.isEmpty ||
            cur == '---' ||
            cur == '***' ||
            cur.startsWith('#') ||
            cur.startsWith('>') ||
            cur.startsWith('<svg') ||
            cur.startsWith(r'$$') ||
            cur.startsWith('```') ||
            RegExp(r'^(?:[-*]|\d+\.)\s+').hasMatch(cur)) {
          break;
        }
        pLines.add(cur);
        i++;
      }
      final para = pLines.join(' ').trim();
      if (para.isEmpty || isIgnoredBoilerplate(para)) continue;
      lastTextContext = para;

      final low = _stripAccents(para);
      final isConditional =
          RegExp(r'\b(si y solo si|si\b.*\bentonces|sea\b.*\btal que|cuando\b|bajo la condicion|if\b.*\bthen|iff|provided that)\b')
              .hasMatch(low) ||
          para.contains('⇒') ||
          para.contains(r'\Rightarrow');
      final isDefinition = RegExp(
        r'\b(se define como|es un|es una|consiste en|denominamos|llamamos|is defined as|refers to)\b',
      ).hasMatch(low);

      units.add(
        LocalStudyUnit(
          kind: isConditional
              ? LocalStudyUnitKind.conditional
              : (isDefinition
                    ? LocalStudyUnitKind.definition
                    : LocalStudyUnitKind.paragraph),
          sectionTitle: currentSection,
          content: para,
        ),
      );
    }

    return units;
  }

  static List<String> _extractSvgTextLabels(String svg) {
    final labels = <String>[];
    final re = RegExp(r'<text\b[^>]*>([\s\S]*?)</text>', caseSensitive: false);
    for (final m in re.allMatches(svg)) {
      final plain = m.group(1)!.replaceAll(RegExp(r'<[^>]+>'), '').trim();
      if (plain.isEmpty) continue;
      if (!labels.contains(plain)) labels.add(plain);
    }
    return labels;
  }

  /// Replaces 1–2 informative `<text>` labels inside [svg] with `[1?]`, `[2?]`
  /// for `visual_prediction` flashcards, returning both occluded front and full back SVGs.
  static ({String frontSvg, String backSvg, List<String> hiddenLabels})
  occludeSvgLabels(String svg, {int maxHidden = 2}) {
    final tagRe = RegExp(
      r'<text\b([^>]*)>([\s\S]*?)</text>',
      caseSensitive: false,
    );
    final matches = tagRe.allMatches(svg).toList();
    if (matches.isEmpty) {
      return (frontSvg: svg, backSvg: svg, hiddenLabels: const []);
    }

    final scored = <({int index, String plain, double score})>[];
    for (var idx = 0; idx < matches.length; idx++) {
      final plain = matches[idx]
          .group(2)!
          .replaceAll(RegExp(r'<[^>]+>'), '')
          .trim();
      if (plain.isEmpty || plain.startsWith('[')) continue;
      var score = plain.length.toDouble();
      if (plain.contains('=') || plain.contains('^') || plain.contains('/')) {
        score += 12.0;
      }
      if (plain.length == 1 && !RegExp(r'[a-zA-Z0-9]').hasMatch(plain)) {
        score -= 10.0;
      }
      scored.add((index: idx, plain: plain, score: score));
    }
    if (scored.isEmpty) {
      return (frontSvg: svg, backSvg: svg, hiddenLabels: const []);
    }
    scored.sort((a, b) => b.score.compareTo(a.score));

    final chosenIndices = <int, int>{};
    final hiddenLabels = <String>[];
    for (final cand in scored.take(maxHidden)) {
      hiddenLabels.add(cand.plain);
      chosenIndices[cand.index] = hiddenLabels.length;
    }

    var matchIdx = 0;
    final frontSvg = svg.replaceAllMapped(tagRe, (m) {
      final slot = chosenIndices[matchIdx];
      matchIdx++;
      if (slot == null) return m.group(0)!;
      var attrs = m.group(1) ?? '';
      if (RegExp(r'\bfill="[^"]*"').hasMatch(attrs)) {
        attrs = attrs.replaceFirst(RegExp(r'\bfill="[^"]*"'), 'fill="#C86D3B"');
      } else {
        attrs = '$attrs fill="#C86D3B"';
      }
      return '<text$attrs>[$slot?]</text>';
    });

    return (frontSvg: frontSvg, backSvg: svg, hiddenLabels: hiddenLabels);
  }

  static String _svgToDataUri(String svg) =>
      'data:image/svg+xml;base64,${base64Encode(utf8.encode(svg))}';

  /// Generates 1..[maxCards] structured multi-archetype flashcards purely offline.
  static List<StudyCard> generateFromNotebook({
    required StudioNotebook notebook,
    required String corpus,
    List<StudyCard> existingCards = const [],
    String? pageId,
    int pageIndex = 0,
    Map<String, double>? anchorBbox,
    int maxCards = 4,
    required String Function() idGenerator,
    String? nowIso,
  }) {
    final stamp = nowIso ?? DateTime.now().toUtc().toIso8601String();
    final units = parseDocumentUnits(corpus);
    final docGlossary = extractGlossaryTerms(corpus, maxTerms: 12);
    final isEn = notebook.language == 'en';

    // Compute corpus term frequency for unit salience
    final corpusTokens = _tokenize(corpus);
    final tf = <String, int>{};
    for (final t in corpusTokens) {
      tf[t] = (tf[t] ?? 0) + 1;
    }

    double scoreUnit(LocalStudyUnit u) {
      double base;
      switch (u.kind) {
        case LocalStudyUnitKind.callout:
          base = 10.0;
        case LocalStudyUnitKind.svgDiagram:
          base = u.labels.isNotEmpty ? 9.5 : 3.0;
        case LocalStudyUnitKind.equation:
          base = u.contextText.isNotEmpty ? 9.0 : 7.0;
        case LocalStudyUnitKind.conditional:
          base = 8.5;
        case LocalStudyUnitKind.definition:
          base = 8.0;
        case LocalStudyUnitKind.bulletGroup:
          base = u.items.length >= 2 ? 7.2 : 4.0;
        case LocalStudyUnitKind.paragraph:
          base = u.content.length >= 45 ? 5.5 : 2.0;
      }
      final toks = _tokenize('${u.sectionTitle} ${u.content} ${u.contextText}');
      var salience = 0.0;
      for (final t in toks.toSet()) {
        salience += math.min(3, tf[t] ?? 1) * 0.25;
      }
      return base + math.min(salience, 4.0);
    }

    final ranked = List<LocalStudyUnit>.from(units)
      ..sort((a, b) => scoreUnit(b).compareTo(scoreUnit(a)));

    final existingForNb = existingCards
        .where((c) => c.notebookId == notebook.id)
        .toList();
    final otherNotebookCards = existingCards
        .where(
          (c) =>
              c.notebookId != null &&
              c.notebookId!.isNotEmpty &&
              c.notebookId != notebook.id,
        )
        .toList();

    final generated = <StudyCard>[];
    var skippedDuplicateCount = 0;

    bool isDuplicate(StudyCard cand) {
      for (final pool in [existingForNb, generated]) {
        for (final ex in pool) {
          if (cand.title.toLowerCase().trim() == ex.title.toLowerCase().trim()) {
            return true;
          }
          if (hybridSemanticSimilarity(
                '${cand.title} ${cand.promptLatex}',
                '${ex.title} ${ex.promptLatex}',
              ) >=
              0.72) {
            return true;
          }
        }
      }
      return false;
    }

    for (final unit in ranked) {
      if (generated.length >= maxCards) break;
      final card = _synthesizeCardFromUnit(
        unit: unit,
        notebook: notebook,
        docGlossary: docGlossary,
        pageId: pageId ?? notebook.pages.firstOrNull?.id,
        pageIndex: pageIndex,
        anchorBbox: anchorBbox,
        idGenerator: idGenerator,
        nowIso: stamp,
        isEn: isEn,
      );
      if (card != null) {
        if (isDuplicate(card)) {
          skippedDuplicateCount++;
        } else {
          generated.add(card);
        }
      }
    }

    // Cross-notebook semantic_bridge when another notebook shares related structure
    if (maxCards >= 3 &&
        generated.length < maxCards &&
        otherNotebookCards.isNotEmpty &&
        units.isNotEmpty) {
      final anchorUnit = ranked.first;
      final anchorText =
          '${anchorUnit.sectionTitle} ${anchorUnit.content} ${anchorUnit.contextText}';
      StudyCard? bestBridge;
      var bestSim = 0.0;
      for (final other in otherNotebookCards) {
        final sim = hybridSemanticSimilarity(
          anchorText,
          '${other.title} ${other.promptLatex} ${other.formalSynthesisLatex}',
        );
        if (sim >= 0.20 && sim <= 0.72 && sim > bestSim) {
          bestSim = sim;
          bestBridge = other;
        }
      }
      if (bestBridge != null) {
        final localTopic = anchorUnit.sectionTitle.isNotEmpty
            ? anchorUnit.sectionTitle
            : notebook.title;
        final bridgeTitle = isEn
            ? 'Structural link: $localTopic & ${bestBridge.title}'
            : 'Vínculo estructural: $localTopic y ${bestBridge.title}';
        final bridgeCard = StudyCard(
          id: idGenerator(),
          title: bridgeTitle,
          archetype: 'semantic_bridge',
          language: notebook.language,
          subjectArea: notebook.subjectArea,
          notebookTitle: notebook.title,
          promptLatex: isEn
              ? 'Contrast the structural invariants of "$localTopic" (${notebook.title}) with "${bestBridge.title}" (${bestBridge.notebookTitle}). Which conditions carry over and where do they diverge?'
              : 'Contrasta las invariantes estructurales de "$localTopic" (${notebook.title}) con "${bestBridge.title}" (${bestBridge.notebookTitle}). ¿Qué condiciones se conservan y en qué punto divergen?',
          formalSynthesisLatex: isEn
              ? '${anchorUnit.content}\n\nConnection with ${bestBridge.title}: ${bestBridge.formalSynthesisLatex}'
              : '${anchorUnit.content}\n\nConexión con ${bestBridge.title}: ${bestBridge.formalSynthesisLatex}',
          atomicRubric: AtomicRubric(
            propositions: [
              RubricProposition(
                id: 'p1',
                statement: isEn
                    ? 'States the core property of $localTopic accurately.'
                    : 'Enuncia con precisión la propiedad central de $localTopic.',
                required: true,
                weight: 0.4,
              ),
              RubricProposition(
                id: 'p2',
                statement: isEn
                    ? 'Identifies the shared structural principle with ${bestBridge.title}.'
                    : 'Identifica el principio estructural compartido con ${bestBridge.title}.',
                required: true,
                weight: 0.35,
              ),
              RubricProposition(
                id: 'p3',
                statement: isEn
                    ? 'Specifies the boundary condition or difference between both domains.'
                    : 'Especifica la condición de frontera o diferencia entre ambos dominios.',
                required: false,
                weight: 0.25,
              ),
            ],
            commonMisconception: isEn
                ? 'Treating both concepts as identical without checking domain hypotheses.'
                : 'Equiparar ambos conceptos sin verificar sus hipótesis de validez.',
          ),
          glossaryTerms: extractGlossaryTerms(
            '$localTopic ${bestBridge.title} ${anchorUnit.content}',
          ),
          status: 'active',
          due: stamp,
          stability: 1.0,
          difficulty: 5.0,
          notebookId: notebook.id,
          pageId: pageId ?? notebook.pages.firstOrNull?.id,
          pageIndex: pageIndex,
          anchorBbox: anchorBbox,
        );
        if (isDuplicate(bridgeCard)) {
          skippedDuplicateCount++;
        } else {
          generated.add(bridgeCard);
        }
      }
    }

    if (generated.isNotEmpty || skippedDuplicateCount > 0) return generated;

    // Last-resort fallback only when corpus has no structured content at all
    final fallbackSynth = corpus.trim().isNotEmpty
        ? (corpus.trim().length > 500
              ? '${corpus.trim().substring(0, 500)}…'
              : corpus.trim())
        : notebook.title;
    final terms = docGlossary.isNotEmpty ? docGlossary : [notebook.title];
    return [
      StudyCard(
        id: idGenerator(),
        title: isEn
            ? 'Core structure · ${notebook.title}'
            : 'Estructura central · ${notebook.title}',
        archetype: 'oral_synthesis',
        language: notebook.language,
        subjectArea: notebook.subjectArea,
        notebookTitle: notebook.title,
        promptLatex: isEn
            ? 'Explain the core definitions, governing equations, and relationships in ${notebook.title}.'
            : 'Explica las definiciones, ecuaciones y relaciones principales desarrolladas en ${notebook.title}.',
        formalSynthesisLatex: fallbackSynth,
        atomicRubric: AtomicRubric(
          propositions: [
            RubricProposition(
              id: 'p1',
              statement: isEn
                  ? 'Defines the primary concepts of ${notebook.title} accurately.'
                  : 'Articula con precisión los conceptos centrales de ${notebook.title}.',
              required: true,
              weight: 0.6,
            ),
            RubricProposition(
              id: 'p2',
              statement: isEn
                  ? 'Connects key terms (${terms.take(3).join(", ")}) coherently.'
                  : 'Relaciona coherentemente los términos clave (${terms.take(3).join(", ")}).',
              required: false,
              weight: 0.4,
            ),
          ],
        ),
        glossaryTerms: terms,
        status: 'active',
        due: stamp,
        stability: 1.0,
        difficulty: 5.0,
        notebookId: notebook.id,
        pageId: pageId ?? notebook.pages.firstOrNull?.id,
        pageIndex: pageIndex,
        anchorBbox: anchorBbox,
      ),
    ];
  }

  /// Generates 1..2 anchored flashcards from a Lasso selection (text/LaTeX/SVG/OCR).
  static List<StudyCard> generateFromLasso({
    required StudioNotebook notebook,
    required String pageId,
    required int pageIndex,
    required Map<String, double> anchorBbox,
    required String snippet,
    int maxCards = 2,
    required String Function() idGenerator,
    String? nowIso,
  }) {
    final normalized = snippet.trim();
    if (normalized.isEmpty) {
      return generateFromNotebook(
        notebook: notebook,
        corpus: notebook.title,
        pageId: pageId,
        pageIndex: pageIndex,
        anchorBbox: anchorBbox,
        maxCards: 1,
        idGenerator: idGenerator,
        nowIso: nowIso,
      );
    }
    final isStandaloneEq =
        !normalized.contains(r'$$') &&
        !normalized.contains('\n') &&
        (normalized.contains('=') ||
            normalized.contains(r'\frac') ||
            normalized.contains(r'\int') ||
            normalized.contains(r'\sum'));
    final corpus = isStandaloneEq ? '\$\$\n$normalized\n\$\$' : normalized;
    return generateFromNotebook(
      notebook: notebook,
      corpus: corpus,
      pageId: pageId,
      pageIndex: pageIndex,
      anchorBbox: anchorBbox,
      maxCards: maxCards,
      idGenerator: idGenerator,
      nowIso: nowIso,
    );
  }

  static StudyCard? _synthesizeCardFromUnit({
    required LocalStudyUnit unit,
    required StudioNotebook notebook,
    required List<String> docGlossary,
    required String? pageId,
    required int pageIndex,
    required Map<String, double>? anchorBbox,
    required String Function() idGenerator,
    required String nowIso,
    required bool isEn,
  }) {
    final topic = unit.sectionTitle.isNotEmpty
        ? unit.sectionTitle
        : notebook.title;
    final unitTerms = extractGlossaryTerms(
      '${unit.sectionTitle} ${unit.label} ${unit.content} ${unit.contextText}',
    );
    final glossary = unitTerms.isNotEmpty ? unitTerms : docGlossary;

    switch (unit.kind) {
      case LocalStudyUnitKind.svgDiagram:
        if (unit.labels.isEmpty) return null;
        final occ = occludeSvgLabels(unit.content, maxHidden: 2);
        if (occ.hiddenLabels.isEmpty) return null;
        final slots = [
          for (var idx = 0; idx < occ.hiddenLabels.length; idx++) '[${idx + 1}?]',
        ].join(', ');
        final title = isEn
            ? 'Diagram analysis: $topic'
            : 'Predicción visual: $topic';
        final props = <RubricProposition>[
          for (var idx = 0; idx < occ.hiddenLabels.length; idx++)
            RubricProposition(
              id: 'p${idx + 1}',
              statement: isEn
                  ? 'Identifies hidden label [${idx + 1}?] as "${occ.hiddenLabels[idx]}".'
                  : 'Identifica la etiqueta oculta [${idx + 1}?] como "${occ.hiddenLabels[idx]}".',
              required: true,
              weight: occ.hiddenLabels.length == 1 ? 0.65 : 0.35,
            ),
          RubricProposition(
            id: 'p${occ.hiddenLabels.length + 1}',
            statement: isEn
                ? 'Explains the geometric/physical relationship depicted in the diagram.'
                : 'Explica la relación geométrica o física representada en el diagrama.',
            required: false,
            weight: occ.hiddenLabels.length == 1 ? 0.35 : 0.30,
          ),
        ];
        final ctxLine = unit.contextText.isNotEmpty
            ? '${unit.contextText}\n\n'
            : '';
        return StudyCard(
          id: idGenerator(),
          title: title,
          archetype: 'visual_prediction',
          language: notebook.language,
          subjectArea: notebook.subjectArea,
          notebookTitle: notebook.title,
          promptLatex: isEn
              ? 'Inspect the diagram for "$topic" and determine the occluded label(s) $slots. Explain how the visual geometry encodes the underlying relation.'
              : 'Observa el diagrama de "$topic" e identifica las etiquetas ocultas $slots. Explica cómo la geometría del esquema codifica la relación subyacente.',
          formalSynthesisLatex: isEn
              ? '${ctxLine}Complete diagram labels: ${occ.hiddenLabels.join(" · ")}'
              : '${ctxLine}Etiquetas completas del diagrama: ${occ.hiddenLabels.join(" · ")}',
          atomicRubric: AtomicRubric(
            propositions: props,
            commonMisconception: isEn
                ? 'Swapping axes, signs, or direction of arrows.'
                : 'Intercambiar ejes, signos o el sentido de las flechas.',
          ),
          glossaryTerms: {...glossary, ...occ.hiddenLabels}.take(6).toList(),
          frontSvgUrl: _svgToDataUri(occ.frontSvg),
          backSvgUrl: _svgToDataUri(occ.backSvg),
          graphicEngine: 'local_svg',
          status: 'active',
          due: nowIso,
          stability: 1.0,
          difficulty: 5.0,
          notebookId: notebook.id,
          pageId: pageId,
          pageIndex: pageIndex,
          anchorBbox: anchorBbox,
        );

      case LocalStudyUnitKind.callout:
        final lowLabel = _stripAccents(unit.label);
        final isHypotheses =
            lowLabel.contains('teorema') ||
            lowLabel.contains('theorem') ||
            lowLabel.contains('lema') ||
            lowLabel.contains('lemma') ||
            lowLabel.contains('proposicion') ||
            lowLabel.contains('proposition') ||
            lowLabel.contains('corolario') ||
            lowLabel.contains('corollary') ||
            lowLabel.contains('propiedad') ||
            lowLabel.contains('property');

        final split = _splitHypothesisConclusion(unit.content);
        final title = unit.label.isNotEmpty
            ? '${unit.label} · $topic'
            : topic;
        if (isHypotheses) {
          final hyp = split.hypothesis.isNotEmpty ? split.hypothesis : unit.content;
          final conc = split.conclusion.isNotEmpty ? split.conclusion : unit.content;
          return StudyCard(
            id: idGenerator(),
            title: title,
            archetype: 'hypothesis_breaker',
            language: notebook.language,
            subjectArea: notebook.subjectArea,
            notebookTitle: notebook.title,
            promptLatex: isEn
                ? 'For $title: state the exact hypotheses required and explain what conclusion fails if a boundary condition is relaxed.'
                : 'Para $title: enuncia las hipótesis exactas requeridas y explica qué parte de la conclusión falla si se relaja una condición.',
            formalSynthesisLatex: unit.content,
            atomicRubric: AtomicRubric(
              propositions: [
                RubricProposition(
                  id: 'p1',
                  statement: isEn
                      ? 'States the necessary hypotheses: $hyp'
                      : 'Enuncia las hipótesis necesarias: $hyp',
                  required: true,
                  weight: 0.4,
                ),
                RubricProposition(
                  id: 'p2',
                  statement: isEn
                      ? 'States the conclusion accurately: $conc'
                      : 'Formula la conclusión con precisión: $conc',
                  required: true,
                  weight: 0.35,
                ),
                RubricProposition(
                  id: 'p3',
                  statement: isEn
                      ? 'Identifies how violating a hypothesis breaks the result.'
                      : 'Identifica cómo la violación de una hipótesis invalida el resultado.',
                  required: false,
                  weight: 0.25,
                ),
              ],
              commonMisconception: isEn
                  ? 'Applying the theorem without verifying domain/regularity hypotheses.'
                  : 'Aplicar el resultado sin comprobar las hipótesis de dominio o regularidad.',
            ),
            glossaryTerms: glossary,
            status: 'active',
            due: nowIso,
            stability: 1.0,
            difficulty: 5.0,
            notebookId: notebook.id,
            pageId: pageId,
            pageIndex: pageIndex,
            anchorBbox: anchorBbox,
          );
        }

        // Definición / Ejemplo / Demostración callout -> oral_synthesis
        return StudyCard(
          id: idGenerator(),
          title: title,
          archetype: 'oral_synthesis',
          language: notebook.language,
          subjectArea: notebook.subjectArea,
          notebookTitle: notebook.title,
          promptLatex: isEn
              ? 'Formulate "$title" formally and explain the role of its key terms (${glossary.take(3).join(", ")}).'
              : 'Formula con rigor "$title" y explica el papel de sus términos clave (${glossary.take(3).join(", ")}).',
          formalSynthesisLatex: unit.content,
          atomicRubric: _buildPropositionsFromText(
            text: unit.content,
            glossary: glossary,
            isEn: isEn,
          ),
          glossaryTerms: glossary,
          status: 'active',
          due: nowIso,
          stability: 1.0,
          difficulty: 5.0,
          notebookId: notebook.id,
          pageId: pageId,
          pageIndex: pageIndex,
          anchorBbox: anchorBbox,
        );

      case LocalStudyUnitKind.equation:
        final eq = unit.content;
        final parts = eq.split('=');
        final lhs = parts.length >= 2 ? parts.first.trim() : '';
        final ctxNote = unit.contextText.isNotEmpty ? '${unit.contextText}\n\n' : '';
        final title = lhs.isNotEmpty
            ? (isEn ? 'Equation for $lhs ($topic)' : 'Ecuación de $lhs · $topic')
            : (isEn ? 'Governing relation · $topic' : 'Relación formal · $topic');
        final prompt = lhs.isNotEmpty
            ? (isEn
                  ? 'In "$topic", express $lhs = [?] and interpret each symbol and its regime of validity.'
                  : 'En "$topic", deduce y expresa $lhs = [?] e interpreta el significado de cada símbolo y su dominio de validez.')
            : (isEn
                  ? 'State the governing equation in "$topic" involving ${glossary.take(2).join(", ")} and explain its physical/mathematical meaning.'
                  : 'Enuncia la ecuación fundamental de "$topic" (${glossary.take(2).join(", ")}) y explica su significado formal.');
        return StudyCard(
          id: idGenerator(),
          title: title,
          archetype: 'oral_synthesis',
          language: notebook.language,
          subjectArea: notebook.subjectArea,
          notebookTitle: notebook.title,
          promptLatex: prompt,
          formalSynthesisLatex: '$ctxNote\$\$\n$eq\n\$\$',
          atomicRubric: AtomicRubric(
            propositions: [
              RubricProposition(
                id: 'p1',
                statement: isEn
                    ? 'Writes the exact relation: \$$eq\$'
                    : 'Escribe o enuncia la relación exacta: \$$eq\$',
                required: true,
                weight: 0.5,
              ),
              RubricProposition(
                id: 'p2',
                statement: isEn
                    ? 'Defines the variables and operators appearing in the expression.'
                    : 'Define las variables y operadores que intervienen en la expresión.',
                required: true,
                weight: 0.3,
              ),
              RubricProposition(
                id: 'p3',
                statement: isEn
                    ? 'Explains the conditions or units under which the equation holds.'
                    : 'Explica las condiciones o hipótesis bajo las cuales se cumple.',
                required: false,
                weight: 0.2,
              ),
            ],
            commonMisconception: isEn
                ? 'Omitting signs, normalization constants, or domain constraints.'
                : 'Omitir signos, constantes de normalización o restricciones del dominio.',
          ),
          glossaryTerms: glossary,
          status: 'active',
          due: nowIso,
          stability: 1.0,
          difficulty: 5.0,
          notebookId: notebook.id,
          pageId: pageId,
          pageIndex: pageIndex,
          anchorBbox: anchorBbox,
        );

      case LocalStudyUnitKind.conditional:
        final split = _splitHypothesisConclusion(unit.content);
        final keyHint = glossary.isNotEmpty ? glossary.first : topic;
        return StudyCard(
          id: idGenerator(),
          title: isEn
              ? 'Conditions for $keyHint'
              : 'Condiciones de $keyHint',
          archetype: 'hypothesis_breaker',
          language: notebook.language,
          subjectArea: notebook.subjectArea,
          notebookTitle: notebook.title,
          promptLatex: isEn
              ? 'What condition guarantees "${split.conclusion}" in $topic, and what happens when "${split.hypothesis}" fails?'
              : '¿Qué condición garantiza "${split.conclusion}" en $topic, y qué ocurre si falla "${split.hypothesis}"?',
          formalSynthesisLatex: unit.content,
          atomicRubric: AtomicRubric(
            propositions: [
              RubricProposition(
                id: 'p1',
                statement: split.hypothesis,
                required: true,
                weight: 0.45,
              ),
              RubricProposition(
                id: 'p2',
                statement: split.conclusion,
                required: true,
                weight: 0.35,
              ),
              RubricProposition(
                id: 'p3',
                statement: isEn
                    ? 'Describes the consequence of violating the condition.'
                    : 'Describe la consecuencia de incumplir la condición.',
                required: false,
                weight: 0.2,
              ),
            ],
            commonMisconception: isEn
                ? 'Confusing necessary with sufficient conditions.'
                : 'Confundir condición necesaria con condición suficiente.',
          ),
          glossaryTerms: glossary,
          status: 'active',
          due: nowIso,
          stability: 1.0,
          difficulty: 5.0,
          notebookId: notebook.id,
          pageId: pageId,
          pageIndex: pageIndex,
          anchorBbox: anchorBbox,
        );

      case LocalStudyUnitKind.bulletGroup:
        if (unit.items.isEmpty) return null;
        final previewItems = unit.items.take(4).toList();
        final props = <RubricProposition>[];
        final w = double.parse((1.0 / previewItems.length).toStringAsFixed(2));
        for (var idx = 0; idx < previewItems.length; idx++) {
          final isLast = idx == previewItems.length - 1;
          final adjustedW = isLast
              ? double.parse((1.0 - w * (previewItems.length - 1)).toStringAsFixed(2))
              : w;
          props.add(
            RubricProposition(
              id: 'p${idx + 1}',
              statement: previewItems[idx],
              required: idx < 2,
              weight: adjustedW,
            ),
          );
        }
        return StudyCard(
          id: idGenerator(),
          title: isEn
              ? 'Properties & structure: $topic'
              : 'Propiedades y estructura: $topic',
          archetype: 'oral_synthesis',
          language: notebook.language,
          subjectArea: notebook.subjectArea,
          notebookTitle: notebook.title,
          promptLatex: isEn
              ? 'Reconstruct the ${previewItems.length} key components/properties of "$topic" without omitting their ordering or dependencies.'
              : 'Reconstruye los ${previewItems.length} componentes o propiedades clave de "$topic" sin omitir sus dependencias.',
          formalSynthesisLatex: previewItems.map((it) => '- $it').join('\n'),
          atomicRubric: AtomicRubric(
            propositions: props,
            commonMisconception: isEn
                ? 'Missing one of the structural branches or criteria.'
                : 'Omitir alguna de las ramas o criterios estructurales.',
          ),
          glossaryTerms: glossary,
          status: 'active',
          due: nowIso,
          stability: 1.0,
          difficulty: 5.0,
          notebookId: notebook.id,
          pageId: pageId,
          pageIndex: pageIndex,
          anchorBbox: anchorBbox,
        );

      case LocalStudyUnitKind.definition:
      case LocalStudyUnitKind.paragraph:
        if (unit.content.length < 30) return null;
        final headTerm = glossary.isNotEmpty ? glossary.first : topic;
        return StudyCard(
          id: idGenerator(),
          title: isEn
              ? '$headTerm · $topic'
              : '$headTerm en $topic',
          archetype: 'oral_synthesis',
          language: notebook.language,
          subjectArea: notebook.subjectArea,
          notebookTitle: notebook.title,
          promptLatex: isEn
              ? 'Explain "$headTerm" in the context of $topic and summarize its formal role.'
              : 'Explica "$headTerm" en el contexto de $topic y sintetiza su papel formal.',
          formalSynthesisLatex: unit.content,
          atomicRubric: _buildPropositionsFromText(
            text: unit.content,
            glossary: glossary,
            isEn: isEn,
          ),
          glossaryTerms: glossary,
          status: 'active',
          due: nowIso,
          stability: 1.0,
          difficulty: 5.0,
          notebookId: notebook.id,
          pageId: pageId,
          pageIndex: pageIndex,
          anchorBbox: anchorBbox,
        );
    }
  }

  static ({String hypothesis, String conclusion}) _splitHypothesisConclusion(
    String text,
  ) {
    final mEs = RegExp(
      r'\b(?:si|cuando|sea|dadas?|bajo)\b\s+([^,.;]+?)\s*(?:,|entonces|se cumple que|implica|⇒)\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (mEs != null) {
      return (
        hypothesis: mEs.group(1)!.trim(),
        conclusion: mEs.group(2)!.trim(),
      );
    }
    final mEn = RegExp(
      r'\b(?:if|when|let|given|provided)\b\s+([^,.;]+?)\s*(?:,|then|implies|⇒)\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (mEn != null) {
      return (
        hypothesis: mEn.group(1)!.trim(),
        conclusion: mEn.group(2)!.trim(),
      );
    }
    final clauses = text
        .split(RegExp(r'[.;]\s+'))
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
    if (clauses.length >= 2) {
      return (hypothesis: clauses.first, conclusion: clauses.sublist(1).join('. '));
    }
    return (hypothesis: text, conclusion: text);
  }

  static AtomicRubric _buildPropositionsFromText({
    required String text,
    required List<String> glossary,
    required bool isEn,
  }) {
    final clauses = text
        .split(RegExp(r'(?<=[.;])\s+'))
        .map((c) => c.trim())
        .where((c) => c.length >= 12)
        .toList();
    if (clauses.length >= 2) {
      return AtomicRubric(
        propositions: [
          RubricProposition(
            id: 'p1',
            statement: clauses[0],
            required: true,
            weight: 0.45,
          ),
          RubricProposition(
            id: 'p2',
            statement: clauses[1],
            required: true,
            weight: 0.35,
          ),
          RubricProposition(
            id: 'p3',
            statement: clauses.length >= 3
                ? clauses[2]
                : (isEn
                      ? 'Uses exact domain terminology: ${glossary.take(3).join(", ")}.'
                      : 'Utiliza la terminología exacta: ${glossary.take(3).join(", ")}.'),
            required: false,
            weight: 0.20,
          ),
        ],
        commonMisconception: isEn
            ? 'Giving an informal intuition without stating the formal condition.'
            : 'Dar una intuición vaga sin precisar las condiciones formales.',
      );
    }
    return AtomicRubric(
      propositions: [
        RubricProposition(
          id: 'p1',
          statement: text,
          required: true,
          weight: 0.65,
        ),
        RubricProposition(
          id: 'p2',
          statement: isEn
              ? 'Integrates key terms (${glossary.take(3).join(", ")}) accurately.'
              : 'Integra con precisión los términos clave (${glossary.take(3).join(", ")}).',
          required: false,
          weight: 0.35,
        ),
      ],
      commonMisconception: isEn
          ? 'Omitting necessary scope or boundary constraints.'
          : 'Omitir el alcance o las restricciones de validez.',
    );
  }
}
