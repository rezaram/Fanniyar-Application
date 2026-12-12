import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'math_renderer.dart';
import 'latex_processor.dart';

/// ⚡ SmartText — نسخه‌ی جدید با LatexProcessor
///
/// - پردازش کامل با LatexProcessor (segment + fix + digit + route)
/// - Rendering بر اساس route (simple / katex / fallback)
/// - بدون fix های قدیمی (همه منتقل شدن به latex_processor.dart)
class SmartText extends StatelessWidget {
  final String text;
  final TextStyle? baseStyle;
  final Color codeBg;
  final Color codeBorder;
  final Color codeText;
  final double mathFontSize;
  final bool scrollable;
  final TextDirection textDirection;   // 🆕

  const SmartText({
    super.key,
    required this.text,
    this.baseStyle,
    this.codeBg = const Color(0xFF0F172A),
    this.codeBorder = const Color(0xFF334155),
    this.codeText = const Color(0xFFE5E7EB),
    this.mathFontSize = 15,
    this.scrollable = true,
    this.textDirection = TextDirection.rtl,   // 🆕 پیش‌فرض RTL
  }); 

  @override
  Widget build(BuildContext context) {
    // اگه کد داره و LaTeX نداره → مسیر مخصوص کد
    if (_containsCode(text) && !_containsLatex(text)) {
      final segs = _splitCodeAndText(text);
      if (segs.length > 1 || (segs.isNotEmpty && segs.first.isCode)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: segs.map((s) {
            return s.isCode
                ? _buildCodeBlock(s.text)
                : _buildMathMixed(context, s.text);
          }).toList(),
        );
      }
    }
    return _buildMathMixed(context, text);
  }

  bool _containsLatex(String s) =>
      RegExp(r'\\[a-zA-Z]+').hasMatch(s) || s.contains(r'$');

  // ═══════════════════════════════════════════════════════════
  //   Layer 5: Render (Mixed Text + Math)
  // ═══════════════════════════════════════════════════════════
  Widget _buildMathMixed(BuildContext context, String source) {
    if (source.trim().isEmpty) return const SizedBox.shrink();

    // ⚡ پردازش کامل با LatexProcessor
    final processed = LatexProcessor.process(source);

    // اگه همه‌چیز متن ساده بود
    if (processed.segments.length == 1 && processed.segments.first.isText) {
      return Directionality(
        textDirection: textDirection,   // 🆕
        child: Text(
          processed.segments.first.content,
          style: baseStyle,
          textAlign: textDirection == TextDirection.ltr
              ? TextAlign.left
              : TextAlign.right,
        ),
      );
    }

    final spans = <InlineSpan>[];
    for (final seg in processed.segments) {
      if (seg.isText) {
        if (seg.content.isNotEmpty) {
          spans.add(TextSpan(text: seg.content, style: baseStyle));
        }
      } else {
        // segment ریاضی
        // اگه خیلی کوتاه و ساده بود → متن معمولی
        if (seg.content.trim().length < 2 &&
            !RegExp(r'\\').hasMatch(seg.content)) {
          spans.add(TextSpan(text: seg.content, style: baseStyle));
        } else {
          spans.add(WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: scrollable
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: _renderMathSeg(seg, processed),
                      )
                    : _renderMathSeg(seg, processed),
              ),
            ),
          ));
        }
      }
    }

    return Directionality(
      textDirection: textDirection,   // 🆕
      child: RichText(
        text: TextSpan(children: spans),
        textDirection: textDirection,   // 🆕
        textAlign: textDirection == TextDirection.ltr
            ? TextAlign.left
            : TextAlign.right,
        softWrap: true,
      ),
    );
  }

  /// ⚡ رندر بر اساس route تصمیم‌گیری می‌کنه
  Widget _renderMathSeg(Segment seg, ProcessedLatex processed) {
    switch (processed.route) {
      case RenderRoute.fallback:
        // fallback → متن ساده با فونت italic و رنگ خاکستری
        return Text(
          seg.content,
          style: (baseStyle ?? const TextStyle()).copyWith(
            fontStyle: FontStyle.italic,
            color: Colors.grey,
          ),
        );

      case RenderRoute.katex:
        // KaTeX (WebView)
        return MathRenderer(
          latex: seg.content,
          fontSize: mathFontSize,
          textColor: baseStyle?.color,
        );

      case RenderRoute.simple:
        // flutter_math_fork (سریع)
        try {
          return Math.tex(
            seg.content,
            textStyle: TextStyle(
              fontSize: mathFontSize,
              color: baseStyle?.color,
            ),
            onErrorFallback: (error) => MathRenderer(
              latex: seg.content,
              fontSize: mathFontSize,
              textColor: baseStyle?.color,
            ),
          );
        } catch (e) {
          // اگه flutter_math_fork کرش کرد → KaTeX
          return MathRenderer(
            latex: seg.content,
            fontSize: mathFontSize,
            textColor: baseStyle?.color,
          );
        }
    }
  }

  // ═══════════════════════════════════════════════════════════
  //   Code Detection & Rendering
  // ═══════════════════════════════════════════════════════════

  bool _containsCode(String text) {
    int score = 0;
    if (RegExp(r'\b(for|while|if|else|switch|case|return)\s*\(')
        .hasMatch(text)) {
      score += 2;
    }
    if (RegExp(
            r'\b(Console|System|printf|cout|print|echo|alert|writeln)\s*[.(]')
        .hasMatch(text)) {
      score += 2;
    }
    if (RegExp(
            r'\b(int|var|string|float|double|bool|char|long|short|void|function|def|class|const)\s+\w')
        .hasMatch(text)) {
      score += 2;
    }
    if (text.trimRight().endsWith(';')) score += 1;
    if (text.contains('{') && text.contains('}')) score += 2;
    if (RegExp(r'[<>!=]=|[&|]{2}').hasMatch(text)) score += 1;
    if (RegExp(r'\w(\+\+|--|\+=|-=|\*=|/=)').hasMatch(text)) score += 1;
    return score >= 3;
  }

  List<_CodeSegment> _splitCodeAndText(String source) {
    if (!_containsCode(source)) return [_CodeSegment(source, false)];
    final codeStart = _findCodeStart(source);
    if (codeStart == -1) return [_CodeSegment(source, false)];
    final before = source.substring(0, codeStart).trim();
    final code = source.substring(codeStart).trim();
    if (code.length < 8) return [_CodeSegment(source, false)];
    final result = <_CodeSegment>[];
    if (before.isNotEmpty) result.add(_CodeSegment(before, false));
    if (code.isNotEmpty) result.add(_CodeSegment(code, true));
    return result;
  }

  int _findCodeStart(String text) {
    final patterns = [
      RegExp(
          r'\b(for|while|if|switch|return|void|int|var|string|float|double|bool|function|def|class|const)\s*[\(\{a-zA-Z]'),
      RegExp(r'\b(Console|System|printf|cout|echo|print|writeln)\s*[.(]'),
      RegExp(r'\b[a-zA-Z_][a-zA-Z0-9_]*\s*\([^)]*\)\s*[\{;]'),
    ];
    int earliest = -1;
    for (final p in patterns) {
      final m = p.firstMatch(text);
      if (m != null && (earliest == -1 || m.start < earliest)) {
        earliest = m.start;
      }
    }
    return earliest;
  }

  Widget _buildCodeBlock(String code) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: codeBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: codeBorder, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 3, color: const Color(0xFF3B82F6)),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Text(
                      code.trim(),
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontFamilyFallback: const ['Courier New', 'Consolas'],
                        fontSize: 13,
                        height: 1.6,
                        color: codeText,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ⚡ segment داخلی برای جدا کردن کد از متن
/// (اسمش _CodeSegment شد تا با Segment عمومی latex_processor تداخل نداشته باشه)
class _CodeSegment {
  final String text;
  final bool isCode;
  _CodeSegment(this.text, this.isCode);
}