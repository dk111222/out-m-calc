import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/domain/math_latex.dart';

void main() {
  test('math latex becomes a numeric draft', () {
    expect(readMathLatex('15'), '15');
    expect(readMathLatex(r'$15$'), '15');
    expect(readMathLatex('-3'), '-3');
    expect(readMathLatex('3.5'), '3.5');
    expect(readMathLatex('.5'), '0.5');
    expect(readMathLatex(r'3{,}5'), '3.5');
    expect(readMathLatex(r'\frac{3}{10}'), '3/10');
    expect(readMathLatex(r'\frac { 1 } { 2 }'), '1/2');
    expect(readMathLatex(r'\dfrac{1}{2}'), '1/2');
    expect(readMathLatex(r'\tfrac{3}{4}'), '3/4');
    expect(readMathLatex(r'-\frac{3}{10}'), '-3/10');
    expect(readMathLatex(r'\frac{-1}{2}'), '-1/2');
    expect(readMathLatex(r'\frac{1}{-2}'), '-1/2');
    expect(readMathLatex(r'\frac{-2}{-4}'), '2/4');
    expect(readMathLatex(r'\left(-\frac{3}{10}\right)'), '-3/10');
    expect(readMathLatex(r'1\frac{1}{2}'), '3/2');
    expect(readMathLatex(r'8+7=15'), '15');
    expect(readMathLatex(r'\minus 4'), '-4');
  });

  test('a digit stroke can come back as a lookalike letter', () {
    expect(readHandwritingResult('l'), '1');
    expect(readHandwritingResult('o'), '0');
    expect(readHandwritingResult('O'), '0');
    expect(readHandwritingResult('lo'), '10');
    expect(readHandwritingResult('l0'), '10');
    expect(readHandwritingResult(r'\frac{3}{10}'), '3/10');
    expect(readHandwritingResult('hello'), isNull);
  });

  test('math latex rejects anything that is not one number', () {
    expect(readMathLatex(''), isNull);
    expect(readMathLatex(r'8+7'), isNull);
    expect(readMathLatex(r'\frac{1}{0}'), isNull);
    expect(readMathLatex(r'123456789'), isNull);
    expect(readMathLatex(r'\frac{1.5}{2}'), isNull);
    expect(readMathLatex('hello'), isNull);
  });
}
