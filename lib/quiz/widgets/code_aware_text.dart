import 'package:flutter/material.dart';
import '../utils/code_detector.dart';
import '../utils/code_normalizer.dart';
import '../utils/smart_text.dart';
import '../utils/text_cleaner.dart';
import 'code_block.dart';

class CodeAwareText extends StatelessWidget {
  final String raw;
  final TextStyle? baseStyle;
  final double mathFontSize;
  final bool scrollable;
  
  // 🆕 lessonKey برای SQL detection محدود
  final String? lessonKey;

  const CodeAwareText({
    super.key,
    required this.raw,
    this.baseStyle,
    this.mathFontSize = 15,
    this.scrollable = true,
    this.lessonKey,
  });

  @override
  Widget build(BuildContext context) {
    // 🛡️ LaTeX → SmartText
    if (CodeDetector.hasLatexMarkers(raw)) {
      return _smart(raw);
    }

    // کد نداره → SmartText
    if (!CodeDetector.containsCode(raw, lessonKey: lessonKey)) {
      return _smart(raw);
    }

    // کد خالص (بدون فارسی) → CodeBlock
    if (!_hasPersianLetters(raw)) {
      return CodeBlock(code: CodeNormalizer.normalize(raw));
    }

    // Split
    final segments = _splitMixed(raw);
    if (segments.length <= 1) {
      return _smart(raw);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: segments.map((s) {
        if (s.isCode) {
          return CodeBlock(code: CodeNormalizer.normalize(s.text));
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: _smart(s.text),
        );
      }).toList(),
    );
  }

  Widget _smart(String text) {
    // 🆕 فقط سوالات زبان انگلیسی → LTR
    final isEnglish = lessonKey == 'english1' || lessonKey == 'english2';
    return SmartText(
      text: TextCleaner.clean(text),
      baseStyle: baseStyle,
      mathFontSize: mathFontSize,
      scrollable: scrollable,
      textDirection: isEnglish
          ? TextDirection.ltr
          : TextDirection.rtl,
    );
  }

  static bool _isPersianLetter(String ch) {
    if (ch.isEmpty) return false;
    final c = ch.codeUnitAt(0);
    if (c >= 0x0660 && c <= 0x0669) return false;
    if (c >= 0x06F0 && c <= 0x06F9) return false;
    return (c >= 0x0600 && c <= 0x06FF) ||
        (c >= 0xFB50 && c <= 0xFDFF) ||
        (c >= 0xFE70 && c <= 0xFEFF);
  }

  static bool _hasPersianLetters(String s) {
    for (int i = 0; i < s.length; i++) {
      if (_isPersianLetter(s[i])) return true;
    }
    return false;
  }

  // Split با string awareness
  static List<_Seg> _splitMixed(String raw) {
    final rawSegments = <_Seg>[];
    final buf = StringBuffer();
    bool? inCode;
    bool inString = false;
    String quote = '';

    for (int i = 0; i < raw.length; i++) {
      final c = raw[i];
      final isP = _isPersianLetter(c);

      if (inString) {
        buf.write(c);
        if (c == quote && (i == 0 || raw[i - 1] != '\\')) {
          inString = false;
          quote = '';
        }
        continue;
      }

      if (c == '"' || c == "'" || c == '`') {
        inString = true;
        quote = c;
        buf.write(c);
        continue;
      }

      if (inCode == null) {
        inCode = !isP;
      } else if (isP == inCode) {
        final text = buf.toString();
        if (text.trim().isNotEmpty) {
          rawSegments.add(_Seg(text: text, isCode: inCode));
        }
        buf.clear();
        inCode = !isP;
      }
      buf.write(c);
    }
    if (buf.isNotEmpty) {
      rawSegments.add(_Seg(text: buf.toString(), isCode: inCode!));
    }

    // فیلتر کدهای ناقص
    final processed = rawSegments.map((s) {
      if (s.isCode && !CodeDetector.looksLikeActualCode(s.text)) {
        return _Seg(text: s.text, isCode: false);
      }
      return s;
    }).toList();

    // Merge
    final merged = <_Seg>[];
    for (final s in processed) {
      final t = s.text.trim();
      if (t.isEmpty) continue;
      if (merged.isNotEmpty && merged.last.isCode == s.isCode) {
        merged[merged.length - 1] = _Seg(
          text: merged.last.isCode
              ? '${merged.last.text}\n${s.text}'
              : '${merged.last.text} ${s.text}',
          isCode: s.isCode,
        );
      } else {
        merged.add(_Seg(text: t, isCode: s.isCode));
      }
    }

    return merged.isEmpty ? [_Seg(text: raw, isCode: false)] : merged;
  }
}

class _Seg {
  final String text;
  final bool isCode;
  const _Seg({required this.text, required this.isCode});
}