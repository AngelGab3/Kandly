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
    segments.add(MathSegment(MathSegmentKind.text, cleaned));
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
