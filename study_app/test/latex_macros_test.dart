import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/core/utils/latex_macros.dart';

void main() {
  group('expandStudyMacros', () {
    test('expands Dirac ket, bra, braket, and ketbra with nested braces', () {
      expect(
        expandStudyMacros(r'\ket{\psi(t)}'),
        r'\lvert \psi(t)\rangle',
      );
      expect(
        expandStudyMacros(r'\bra{\psi_i}'),
        r'\langle \psi_i\rvert',
      );
      expect(
        expandStudyMacros(r'\braket{\psi}{\phi}'),
        r'\langle \psi \mid \phi \rangle',
      );
      expect(
        expandStudyMacros(r'\ketbra{\psi_i}{\psi_i}'),
        r'\lvert \psi_i \rangle\langle \psi_i \rvert',
      );
    });

    test('expands space, Lie group, and differential macros without touching suffixes', () {
      expect(
        expandStudyMacros(r'U \in \U(2), R \in \SO(3), \Hilb, \R^n, \C^2, \extd\omega'),
        r'U \in \mathrm{U}(2), R \in \mathrm{SO}(3), \mathcal{H}, \mathbb{R}^n, \mathbb{C}^2, \mathrm{d}\omega',
      );
    });
  });

  group('splitMathSegments', () {
    test('splits prose, inline math, and display math cleanly', () {
      const sample =
          r'Pure states live in $\Hilb$ and satisfy $$\braket{\psi}{\psi} = 1$$ always.';
      final segs = splitMathSegments(sample);
      expect(segs.length, 5);
      expect(segs[0].kind, MathSegmentKind.text);
      expect(segs[1].kind, MathSegmentKind.inlineMath);
      expect(segs[1].content, r'\Hilb');
      expect(segs[2].kind, MathSegmentKind.text);
      expect(segs[3].kind, MathSegmentKind.displayMath);
      expect(segs[3].content, r'\braket{\psi}{\psi} = 1');
      expect(segs[4].kind, MathSegmentKind.text);
    });

    test('supports \\(...\\), \\[...\\], and single-newline inline math', () {
      const sample =
          'Se cumple \\(\\langle e_i, e_j \\rangle = \\delta_{ij}\\) y\n'
          '\\[\\|M\\vec{v}\\| = \\|\\vec{v}\\|\\] para \$i\n\\neq j\$.';
      final segs = splitMathSegments(sample);
      expect(
        segs.where((s) => s.kind == MathSegmentKind.inlineMath).map((s) => s.content).toList(),
        [r'\langle e_i, e_j \rangle = \delta_{ij}', 'i\n\\neq j'],
      );
      expect(
        segs.where((s) => s.kind == MathSegmentKind.displayMath).map((s) => s.content).toList(),
        [r'\|M\vec{v}\| = \|\vec{v}\|'],
      );
    });
  });
}
