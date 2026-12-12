import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/quiz/utils/latex_processor.dart';

void main() {
  // ─── تست ۱: ارقام ─────────────────────────────
  group('L1: Digit Normalization', () {
    test('فارسی در متن', () {
      final r = LatexProcessor.process('در یک کلاس ۳۰ نفره');
      expect(r.segments.first.content, contains('30'));
    });

    test('فارسی در فرمول', () {
      final r = LatexProcessor.process(r'$\frac{۳}{۵}$');
      expect(r.segments.firstWhere((s) => s.isMath).content, contains('3'));
      expect(r.segments.firstWhere((s) => s.isMath).content, contains('5'));
    });

    test('عربی → لاتین', () {
      final r = LatexProcessor.process('عدد ١٢٣');
      expect(r.segments.first.content, contains('123'));
    });
  });

  // ─── تست ۲: Array spec ─────────────────────────
  group('L3: Array Column Specs', () {
    test('*{20}{c} با ۱ ستون', () {
      final r = LatexProcessor.process(
          r'$\begin{array}{*{20}{c}} a \end{array}$');
      final math = r.segments.firstWhere((s) => s.isMath).content;
      expect(math, contains(r'\begin{array}{c}'));
      expect(math, isNot(contains('*{20}')));
    });

    test('*{20}{c} با ۳ ستون واقعی', () {
      final r = LatexProcessor.process(
          r'$\begin{array}{*{20}{c}} a & b & c \end{array}$');
      final math = r.segments.firstWhere((s) => s.isMath).content;
      expect(math, contains(r'\begin{array}{ccc}'));
    });

    test('*{2}{c} با ۲ ستون', () {
      final r = LatexProcessor.process(
          r'$\begin{array}{*{2}{c}} a & b \end{array}$');
      final math = r.segments.firstWhere((s) => s.isMath).content;
      expect(math, contains(r'\begin{array}{cc}'));
    });
  });

  // ─── تست ۳: Environment fixes ──────────────────
  group('L3: Environment Fixes', () {
    test('align → aligned', () {
      final r = LatexProcessor.process(
          r'$\begin{align} x &= 1 \end{align}$');
      final math = r.segments.firstWhere((s) => s.isMath).content;
      expect(math, contains(r'\begin{aligned}'));
      expect(math, contains(r'\end{aligned}'));
      expect(math, isNot(contains(r'\begin{align}')));
    });

    test('gather → aligned', () {
      final r = LatexProcessor.process(
          r'$\begin{gather} x = 1 \end{gather}$');
      final math = r.segments.firstWhere((s) => s.isMath).content;
      expect(math, contains(r'\begin{aligned}'));
    });
  });

  // ─── تست ۴: \text{فارسی} ───────────────────────
  group('L3: Persian in Math', () {
    test('top-level در math می‌مونه (با Vazirmatn رندر می‌شه)', () {
      final r = LatexProcessor.process(r'$\text{پس} x = 2$');
      expect(r.hasPersianInMath, true);
      expect(r.route, RenderRoute.katex);
    }); 

    test('nested (داخل \frac) می‌مونه', () {
      final r = LatexProcessor.process(r'$\frac{3}{\text{تعداد}}$');
      // تو \frac هست، باید بمونه
      expect(r.segments.any((s) => s.isMath && s.content.contains('تعداد')), true);
    });
  });

  // ─── تست ۵: Routing ───────────────────────────
  group('L5: Routing', () {
    test('ساده → simple', () {
      final r = LatexProcessor.process(r'$x^2 + 1$');
      expect(r.route, RenderRoute.simple);
    });

    test('cases → katex', () {
      final r = LatexProcessor.process(
          r'$\begin{cases} 1 \\ 2 \end{cases}$');
      expect(r.route, RenderRoute.katex);
    });

    test('عمق بالا → katex', () {
      final r = LatexProcessor.process(
          r'$\frac{\frac{\frac{\frac{a}{b}}{c}}{d}}{e}$');
      expect(r.route, RenderRoute.katex);
    });
  });

  // ─── تست ۶: Fix های خاص ────────────────────────
  group('L3: Specific Fixes', () {
    test('log notation', () {
      final r = LatexProcessor.process(r'${\log ^2} = a$');
      final math = r.segments.firstWhere((s) => s.isMath).content;
      expect(math, contains(r'\log_2'));
    });

    test('cancel', () {
      final r = LatexProcessor.process(r'$\frac{\cancel{6}}{2}$');
      final math = r.segments.firstWhere((s) => s.isMath).content;
      expect(math, isNot(contains(r'\cancel')));
      expect(math, contains('6'));
    });

    test('boxed', () {
      final r = LatexProcessor.process(r'$\boxed{9}$');
      final math = r.segments.firstWhere((s) => s.isMath).content;
      expect(math, isNot(contains(r'\boxed')));
    });
  });
}