enum MathSegmentKind { text, inlineMath, displayMath }

class MathSegment {
  const MathSegment(this.kind, this.content);

  final MathSegmentKind kind;
  final String content;
}

/// Reads a balanced `{...}` argument starting at [openBraceIndex].
/// Returns `(innerContent, indexAfterClosingBrace)` or `null` if unbalanced.
({String content, int nextIndex})? _readBraceGroup(
  String input,
  int openBraceIndex,
) {
  if (openBraceIndex >= input.length || input[openBraceIndex] != '{') {
    return null;
  }
  var depth = 0;
  for (var i = openBraceIndex; i < input.length; i++) {
    final ch = input[i];
    if (ch == '\\' && i + 1 < input.length) {
      i++;
      continue;
    }
    if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      depth--;
      if (depth == 0) {
        return (
          content: input.substring(openBraceIndex + 1, i),
          nextIndex: i + 1,
        );
      }
    }
  }
  return null;
}

int _skipWhitespace(String input, int index) {
  var i = index;
  while (i < input.length &&
      (input[i] == ' ' || input[i] == '\t' || input[i] == '\n')) {
    i++;
  }
  return i;
}

bool _isBoundaryAfterMacro(String input, int indexAfterName) {
  if (indexAfterName >= input.length) return true;
  final code = input.codeUnitAt(indexAfterName);
  final isAlpha =
      (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  return !isAlpha;
}

String _expandParametricMacros(String tex) {
  var out = tex;
  const macros = <String, int>{
    r'\ketbra': 2,
    r'\braket': 2,
    r'\ket': 1,
    r'\bra': 1,
  };

  var changed = true;
  var guard = 0;
  while (changed && guard < 12) {
    changed = false;
    guard++;
    final buf = StringBuffer();
    var i = 0;
    while (i < out.length) {
      String? matchedName;
      int arity = 0;
      for (final entry in macros.entries) {
        if (out.startsWith(entry.key, i) &&
            _isBoundaryAfterMacro(out, i + entry.key.length)) {
          matchedName = entry.key;
          arity = entry.value;
          break;
        }
      }

      if (matchedName == null) {
        buf.write(out[i]);
        i++;
        continue;
      }

      final pos1 = _skipWhitespace(out, i + matchedName.length);
      final arg1 = _readBraceGroup(out, pos1);
      if (arg1 == null) {
        buf.write(out[i]);
        i++;
        continue;
      }

      if (arity == 1) {
        if (matchedName == r'\ket') {
          buf.write('\\lvert ${arg1.content}\\rangle');
        } else {
          buf.write('\\langle ${arg1.content}\\rvert');
        }
        i = arg1.nextIndex;
        changed = true;
      } else {
        final pos2 = _skipWhitespace(out, arg1.nextIndex);
        final arg2 = _readBraceGroup(out, pos2);
        if (arg2 == null) {
          buf.write(out[i]);
          i++;
          continue;
        }
        if (matchedName == r'\braket') {
          buf.write('\\langle ${arg1.content} \\mid ${arg2.content} \\rangle');
        } else {
          buf.write(
            '\\lvert ${arg1.content} \\rangle\\langle ${arg2.content} \\rvert',
          );
        }
        i = arg2.nextIndex;
        changed = true;
      }
    }
    out = buf.toString();
  }
  return out;
}

const Map<String, String> _simpleStudyMacros = {
  r'\PhaseSpace': r'\mathcal{P}',
  r'\Manifold': r'\mathcal{M}',
  r'\Hilb': r'\mathcal{H}',
  r'\Lie': r'\mathcal{L}',
  r'\extd': r'\mathrm{d}',
  r'\iprod': r'\iota',
  r'\hodge': r'\star',
  r'\Orth': r'\mathrm{O}',
  r'\Span': r'\operatorname{span}',
  r'\pauliX': r'\sigma_x',
  r'\pauliY': r'\sigma_y',
  r'\pauliZ': r'\sigma_z',
  r'\SU': r'\mathrm{SU}',
  r'\SO': r'\mathrm{SO}',
  r'\GL': r'\mathrm{GL}',
  r'\SL': r'\mathrm{SL}',
  r'\Tr': r'\operatorname{Tr}',
  r'\ox': r'\otimes',
  r'\id': r'\operatorname{id}',
  r'\R': r'\mathbb{R}',
  r'\C': r'\mathbb{C}',
  r'\Z': r'\mathbb{Z}',
  r'\N': r'\mathbb{N}',
  r'\Q': r'\mathbb{Q}',
  r'\U': r'\mathrm{U}',
};

/// Expands custom Geometry_and_Physics macros from study_graphics.sty into standard LaTeX.
String expandStudyMacros(String tex) {
  var result = _expandParametricMacros(tex);
  final keys = _simpleStudyMacros.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final macro in keys) {
    final replacement = _simpleStudyMacros[macro]!;
    final pattern = RegExp('${RegExp.escape(macro)}(?![A-Za-z])');
    result = result.replaceAll(pattern, replacement);
  }
  return result;
}

const Map<String, String> _unicodeToLatexReplacements = {
  'ℝ': r'\mathbb{R}',
  'ℂ': r'\mathbb{C}',
  'ℤ': r'\mathbb{Z}',
  'ℕ': r'\mathbb{N}',
  'ℚ': r'\mathbb{Q}',
  '‖': r'\|',
  '⟨': r'\langle ',
  '⟩': r'\rangle ',
  '×': r'\times ',
  '·': r'\cdot ',
  '≠': r'\neq ',
  '≤': r'\leq ',
  '≥': r'\geq ',
  '±': r'\pm ',
  '∓': r'\mp ',
  '∈': r'\in ',
  '∉': r'\notin ',
  '⊂': r'\subset ',
  '⊆': r'\subseteq ',
  '∀': r'\forall ',
  '∃': r'\exists ',
  '→': r'\to ',
  '⇒': r'\Rightarrow ',
  '⇔': r'\Leftrightarrow ',
  '∞': r'\infty ',
  '∂': r'\partial ',
  '∇': r'\nabla ',
  '∑': r'\sum ',
  '∫': r'\int ',
  'α': r'\alpha ',
  'β': r'\beta ',
  'γ': r'\gamma ',
  'δ': r'\delta ',
  'ε': r'\varepsilon ',
  'ζ': r'\zeta ',
  'η': r'\eta ',
  'θ': r'\theta ',
  'κ': r'\kappa ',
  'λ': r'\lambda ',
  'μ': r'\mu ',
  'ν': r'\nu ',
  'ξ': r'\xi ',
  'π': r'\pi ',
  'ρ': r'\rho ',
  'σ': r'\sigma ',
  'τ': r'\tau ',
  'φ': r'\varphi ',
  'χ': r'\chi ',
  'ψ': r'\psi ',
  'ω': r'\omega ',
  'Γ': r'\Gamma ',
  'Δ': r'\Delta ',
  'Θ': r'\Theta ',
  'Λ': r'\Lambda ',
  'Π': r'\Pi ',
  'Σ': r'\Sigma ',
  'Φ': r'\Phi ',
  'Ψ': r'\Psi ',
  'Ω': r'\Omega ',
};

/// Expands study macros and normalizes Unicode math symbols and ASCII `||` norms
/// so `flutter_math_fork` renders expressions cleanly without fallback errors.
String normalizeTexForRender(String tex) {
  var result = expandStudyMacros(tex);
  _unicodeToLatexReplacements.forEach((uni, cmd) {
    if (result.contains(uni)) {
      result = result.replaceAll(uni, cmd);
    }
  });
  // Replace balanced ASCII norm delimiters `||...||` with proper LaTeX `\|...\|`.
  final doublePipeCount = '||'.allMatches(result).length;
  if (doublePipeCount >= 2 && doublePipeCount.isEven) {
    result = result.replaceAll('||', r'\|');
  }
  return result.trim();
}

final RegExp _bareCmdNameRe = RegExp(r'^\\[A-Za-z]+');
final RegExp _wordCharRe = RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñÜü0-9]');
final RegExp _mathRelOpRe = RegExp(
  r'^\s*(?:=|!=|≠|\\neq\b|≤|\\leq\b|\\le\b|≥|\\geq\b|\\ge\b|<|>|\\in\b|\\to\b|\\Rightarrow\b|\\Leftrightarrow\b)\s*',
);

int _consumeScriptsAndArgs(String s, int start) {
  var i = start;
  while (i < s.length) {
    final ch = s[i];
    if (ch == '{') {
      final grp = _readBraceGroup(s, i);
      if (grp == null) break;
      i = grp.nextIndex;
      continue;
    }
    if (ch == '^' || ch == '_') {
      if (i + 1 < s.length && s[i + 1] == '{') {
        final grp = _readBraceGroup(s, i + 1);
        if (grp == null) break;
        i = grp.nextIndex;
        continue;
      }
      if (i + 1 < s.length && RegExp(r'[A-Za-z0-9]').hasMatch(s[i + 1])) {
        i += 2;
        continue;
      }
      break;
    }
    break;
  }
  return i;
}

int _consumeNormSpan(String s, int start) {
  String delim;
  if (s.startsWith(r'\|', start)) {
    delim = r'\|';
  } else if (s.startsWith('||', start)) {
    delim = '||';
  } else {
    return -1;
  }
  final close = s.indexOf(delim, start + delim.length);
  if (close == -1 || close == start + delim.length) return -1;
  final inner = s.substring(start + delim.length, close);
  if (inner.length > 64 || inner.contains('\n\n')) return -1;
  // Guard against unrelated prose between double pipes
  if (RegExp(r'[áéíóúñ]{2,}|\s[a-z]{4,}\s', caseSensitive: false).hasMatch(inner)) {
    return -1;
  }
  return close + delim.length;
}

int _consumeBareAtom(String s, int start) {
  if (start >= s.length) return -1;
  final normEnd = _consumeNormSpan(s, start);
  if (normEnd != -1) {
    return _consumeScriptsAndArgs(s, normEnd);
  }
  final cmdMatch = _bareCmdNameRe.firstMatch(s.substring(start));
  if (cmdMatch != null) {
    return _consumeScriptsAndArgs(s, start + cmdMatch.end);
  }
  // Single math symbol/variable optionally with scripts (e.g. R^{2×2}, M, 0)
  if (RegExp(r'^[A-Za-z0-9]').hasMatch(s.substring(start))) {
    // Do not swallow multi-letter prose words unless directly attached to scripts
    var end = start + 1;
    while (end < s.length && RegExp(r'[A-Za-z0-9]').hasMatch(s[end])) {
      end++;
    }
    final afterWord = _consumeScriptsAndArgs(s, end);
    if (afterWord > end || (end - start) <= 2) {
      return afterWord;
    }
  }
  return -1;
}

void _appendTextWithBareMath(List<MathSegment> out, String text) {
  if (text.isEmpty) return;
  if (!text.contains(r'\') &&
      !text.contains('^{') &&
      !text.contains('_{') &&
      !text.contains('||')) {
    out.add(MathSegment(MathSegmentKind.text, text));
    return;
  }

  final textBuf = StringBuffer();
  void flushPlain() {
    if (textBuf.isEmpty) return;
    out.add(MathSegment(MathSegmentKind.text, textBuf.toString()));
    textBuf.clear();
  }

  var i = 0;
  while (i < text.length) {
    final prevChar = i > 0 ? text[i - 1] : '';
    final atWordBoundary = prevChar.isEmpty || !_wordCharRe.hasMatch(prevChar);

    // 1. Bare norm expressions like `||M\vec{v}|| = ||\vec{v}||`, `||Mv|| = ||v||`, `\|\cdot\|`
    final normEnd = (text.startsWith('||', i) || text.startsWith(r'\|', i))
        ? _consumeNormSpan(text, i)
        : -1;
    if (normEnd != -1) {
      var end = _consumeScriptsAndArgs(text, normEnd);
      while (end < text.length) {
        final opMatch = _mathRelOpRe.firstMatch(text.substring(end));
        if (opMatch == null) break;
        final rhsStart = end + opMatch.end;
        final rhsEnd = _consumeBareAtom(text, rhsStart);
        if (rhsEnd == -1) break;
        end = rhsEnd;
      }
      flushPlain();
      out.add(MathSegment(MathSegmentKind.inlineMath, text.substring(i, end).trim()));
      i = end;
      continue;
    }

    // 2. Bare scripted token like `R^{2×2}`, `e_{i}`, `M^{T}`
    if (atWordBoundary && RegExp(r'^[A-Za-z]').hasMatch(text.substring(i))) {
      var j = i + 1;
      if (j < text.length &&
          (text.startsWith('^{', j) || text.startsWith('_{', j))) {
        final end = _consumeScriptsAndArgs(text, j);
        if (end > j) {
          flushPlain();
          out.add(MathSegment(MathSegmentKind.inlineMath, text.substring(i, end)));
          i = end;
          continue;
        }
      }
    }

    // 3. Bare LaTeX command like `\vec{v}`, `\delta_{ij}`, `\langle e_i, e_j \rangle`
    if (atWordBoundary && text[i] == '\\' && i + 1 < text.length) {
      final cmdMatch = _bareCmdNameRe.firstMatch(text.substring(i));
      if (cmdMatch != null && prevChar != '/' && prevChar != ':') {
        final cmdName = cmdMatch.group(0)!;
        var end = _consumeScriptsAndArgs(text, i + cmdName.length);
        // Handle balanced `\langle ... \rangle`
        if (cmdName == r'\langle') {
          final closeIdx = text.indexOf(r'\rangle', end);
          if (closeIdx != -1 && closeIdx - i <= 64) {
            end = _consumeScriptsAndArgs(text, closeIdx + r'\rangle'.length);
          }
        }
        // Only chain across explicit mathematical relations (never bare prose connectors like `y`, `o`, `a`)
        while (end < text.length) {
          final opMatch = _mathRelOpRe.firstMatch(text.substring(end));
          if (opMatch == null) break;
          final rhsStart = end + opMatch.end;
          final rhsEnd = _consumeBareAtom(text, rhsStart);
          if (rhsEnd == -1) break;
          end = rhsEnd;
        }
        flushPlain();
        out.add(
          MathSegment(MathSegmentKind.inlineMath, text.substring(i, end).trim()),
        );
        i = end;
        continue;
      }
    }

    textBuf.write(text[i]);
    i++;
  }
  flushPlain();
}

/// Splits text containing `$$...$$`, `\[...\]`, `$...$`, and `\(...\)` into ordered renderable segments.
List<MathSegment> splitMathSegments(String input) {
  final segments = <MathSegment>[];
  final textBuf = StringBuffer();
  var i = 0;

  void flushText() {
    if (textBuf.isEmpty) return;
    final cleaned = textBuf
        .toString()
        .replaceAll(r'\\ \\', '\n\n')
        .replaceAll(r'\\', '\n');
    _appendTextWithBareMath(segments, cleaned);
    textBuf.clear();
  }

  while (i < input.length) {
    if (input[i] == '\\' && i + 1 < input.length && input[i + 1] == r'$') {
      textBuf.write(r'$');
      i += 2;
      continue;
    }

    if (input.startsWith(r'\[', i)) {
      final end = input.indexOf(r'\]', i + 2);
      if (end != -1) {
        final content = input.substring(i + 2, end).trim();
        if (content.isNotEmpty) {
          flushText();
          segments.add(MathSegment(MathSegmentKind.displayMath, content));
          i = end + 2;
          continue;
        }
      }
    }

    if (input.startsWith(r'\(', i)) {
      final end = input.indexOf(r'\)', i + 2);
      if (end != -1) {
        final content = input.substring(i + 2, end).trim();
        if (content.isNotEmpty) {
          flushText();
          segments.add(MathSegment(MathSegmentKind.inlineMath, content));
          i = end + 2;
          continue;
        }
      }
    }

    if (input.startsWith(r'$$', i)) {
      final end = input.indexOf(r'$$', i + 2);
      if (end != -1) {
        final content = input.substring(i + 2, end).trim();
        if (content.isNotEmpty) {
          flushText();
          segments.add(MathSegment(MathSegmentKind.displayMath, content));
          i = end + 2;
          continue;
        }
      }
    }

    if (input[i] == r'$') {
      var end = i + 1;
      while (end < input.length) {
        if (input[end] == '\\' && end + 1 < input.length) {
          end += 2;
          continue;
        }
        if (input[end] == r'$') break;
        if (input[end] == '\n' &&
            end + 1 < input.length &&
            input[end + 1] == '\n') {
          end = -1;
          break;
        }
        end++;
      }
      if (end != -1 && end < input.length && input[end] == r'$') {
        final content = input.substring(i + 1, end).trim();
        if (content.isNotEmpty) {
          flushText();
          segments.add(MathSegment(MathSegmentKind.inlineMath, content));
          i = end + 1;
          continue;
        }
      }
    }

    textBuf.write(input[i]);
    i++;
  }

  flushText();
  return segments;
}

const Map<String, String> _latexSymbolReplacements = {
  r'\mathcal{H}': 'ℋ',
  r'\mathcal{M}': 'ℳ',
  r'\mathcal{P}': '𝒫',
  r'\mathcal{L}': 'ℒ',
  r'\mathbb{R}': 'ℝ',
  r'\mathbb{C}': 'ℂ',
  r'\mathbb{Z}': 'ℤ',
  r'\mathbb{N}': 'ℕ',
  r'\mathbb{Q}': 'ℚ',
  r'\mathbb{H}': 'ℍ',
  r'\leftrightarrow': '↔',
  r'\Leftrightarrow': '⇔',
  r'\rightarrow': '→',
  r'\leftarrow': '←',
  r'\Rightarrow': '⇒',
  r'\varepsilon': 'ε',
  r'\subseteq': '⊆',
  r'\supseteq': '⊇',
  r'\emptyset': '∅',
  r'\setminus': '∖',
  r'\partial': '∂',
  r'\implies': '⇒',
  r'\epsilon': 'ε',
  r'\otimes': '⊗',
  r'\oplus': '⊕',
  r'\dagger': '†',
  r'\approx': '≈',
  r'\forall': '∀',
  r'\exists': '∃',
  r'\subset': '⊂',
  r'\supset': '⊃',
  r'\langle': '⟨',
  r'\rangle': '⟩',
  r'\lambda': 'λ',
  r'\Lambda': 'Λ',
  r'\varphi': 'φ',
  r'\propto': '∝',
  r'\mapsto': '↦',
  r'\notin': '∉',
  r'\equiv': '≡',
  r'\times': '×',
  r'\nabla': '∇',
  r'\infty': '∞',
  r'\theta': 'θ',
  r'\Theta': 'Θ',
  r'\alpha': 'α',
  r'\gamma': 'γ',
  r'\Gamma': 'Γ',
  r'\delta': 'δ',
  r'\Delta': 'Δ',
  r'\sigma': 'σ',
  r'\Sigma': 'Σ',
  r'\omega': 'ω',
  r'\Omega': 'Ω',
  r'\lvert': '|',
  r'\rvert': '|',
  r'\qquad': '   ',
  r'\kappa': 'κ',
  r'\beta': 'β',
  r'\zeta': 'ζ',
  r'\hbar': 'ℏ',
  r'\cdot': '·',
  r'\quad': '  ',
  r'\prod': '∏',
  r'\sqrt': '√',
  r'\perp': '⊥',
  r'\dots': '…',
  r'\ldots': '…',
  r'\geq': '≥',
  r'\leq': '≤',
  r'\neq': '≠',
  r'\mid': '|',
  r'\sum': '∑',
  r'\int': '∫',
  r'\cup': '∪',
  r'\cap': '∩',
  r'\phi': 'φ',
  r'\Phi': 'Φ',
  r'\psi': 'ψ',
  r'\Psi': 'Ψ',
  r'\rho': 'ρ',
  r'\tau': 'τ',
  r'\eta': 'η',
  r'\chi': 'χ',
  r'\iff': '⇔',
  r'\exp': 'exp',
  r'\sin': 'sin',
  r'\cos': 'cos',
  r'\tan': 'tan',
  r'\det': 'det',
  r'\log': 'log',
  r'\dim': 'dim',
  r'\ker': 'ker',
  r'\Pr': 'Pr',
  r'\to': '→',
  r'\in': '∈',
  r'\ge': '≥',
  r'\le': '≤',
  r'\pm': '±',
  r'\mp': '∓',
  r'\pi': 'π',
  r'\Pi': 'Π',
  r'\mu': 'μ',
  r'\nu': 'ν',
  r'\xi': 'ξ',
  r'\Xi': 'Ξ',
  r'\{': '{',
  r'\}': '}',
  r'\,': ' ',
  r'\;': ' ',
  r'\!': '',
};

/// Replaces standard LaTeX math commands/symbols with clean Unicode typography.
String formatLatexSymbols(String tex) {
  var s = expandStudyMacros(tex);
  s = s.replaceAll(r'\left', '').replaceAll(r'\right', '');
  for (final wrapper in [
    r'\operatorname',
    r'\mathrm',
    r'\text',
    r'\mathbf',
    r'\boldsymbol',
  ]) {
    s = _unwrapCommand(s, wrapper);
  }
  final keys = _latexSymbolReplacements.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final k in keys) {
    final rep = _latexSymbolReplacements[k]!;
    if (k.startsWith(r'\') && k.length > 2 && RegExp(r'[A-Za-z]$').hasMatch(k)) {
      s = s.replaceAll(RegExp('${RegExp.escape(k)}(?![A-Za-z])'), rep);
    } else {
      s = s.replaceAll(k, rep);
    }
  }
  return s;
}

String _unwrapCommand(String input, String cmd) {
  final buf = StringBuffer();
  var i = 0;
  while (i < input.length) {
    if (input.startsWith(cmd, i) &&
        _isBoundaryAfterMacro(input, i + cmd.length)) {
      final pos = _skipWhitespace(input, i + cmd.length);
      final group = _readBraceGroup(input, pos);
      if (group != null) {
        buf.write(group.content);
        i = group.nextIndex;
        continue;
      }
    }
    buf.write(input[i]);
    i++;
  }
  return buf.toString();
}

/// Utility exposed for MathMarkdownText to parse `\frac{num}{den}` or `^{...}` / `_{...}`.
({String content, int nextIndex})? readLatexBraceGroup(String s, int idx) {
  return _readBraceGroup(s, _skipWhitespace(s, idx));
}
