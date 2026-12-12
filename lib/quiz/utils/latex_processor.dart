// lib/quiz/utils/latex_processor.dart
//
// ⚡ LatexProcessor — معماری ۶ لایه
//
// L0: Unicode Normalize
// L1: Digit Normalize (همه‌جا لاتین)
// L2: Segment (text ⟷ math)
// L3: Math Processor (tokenize + context + fix)
// L4: Reassemble
// L5: Route + Cache
//
// ورودی: raw string از DB
// خروجی: ProcessedLatex { segments, route, isHealthy, ... }

// ═══════════════════════════════════════════════════════════
//   Data Models
// ═══════════════════════════════════════════════════════════

enum SegmentType { text, math }

enum RenderRoute {
  /// ساده — flutter_math_fork کافیه
  simple,

  /// پیچیده — KaTeX لازمه (WebView)
  katex,

  /// خراب — plain text fallback
  fallback,
}

class Segment {
  final SegmentType type;
  final String content;
  final String original;

  const Segment({
    required this.type,
    required this.content,
    required this.original,
  });

  bool get isMath => type == SegmentType.math;
  bool get isText => type == SegmentType.text;

  @override
  String toString() => '$type: "$content"';
}

class ProcessedLatex {
  final List<Segment> segments;
  final bool hasPersianInMath;
  final bool hasNestedEnv;
  final int maxDepth;
  final bool isHealthy;
  final RenderRoute route;

  const ProcessedLatex({
    required this.segments,
    required this.hasPersianInMath,
    required this.hasNestedEnv,
    required this.maxDepth,
    required this.isHealthy,
    required this.route,
  });

  /// متن نهایی برای نمایش به عنوان plain fallback
  String get plainText => segments
      .map((s) => s.content)
      .join(' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  @override
  String toString() =>
      'ProcessedLatex(route: $route, healthy: $isHealthy, '
      'depth: $maxDepth, persian: $hasPersianInMath, '
      'segments: ${segments.length})';
}

// ═══════════════════════════════════════════════════════════
//   LatexProcessor
// ═══════════════════════════════════════════════════════════

class LatexProcessor {
  LatexProcessor._();

  // ── Cache ─────────────────────────────────────────────
  static const int _CACHE_MAX = 2000;
  static final Map<String, ProcessedLatex> _cache = {};

  static void clearCache() => _cache.clear();
  static int get cacheSize => _cache.length;

  // ── Entry Point ───────────────────────────────────────
  static ProcessedLatex process(String raw) {
    if (raw.isEmpty) return _empty();

    final cached = _cache[raw];
    if (cached != null) return cached;

    // L0: Unicode normalize
    final normalized = _normalizeUnicode(raw);

    // L1: Digit normalize (همه‌جا لاتین)
    final withLatinDigits = _normalizeDigits(normalized);

    // L1.5: حذف $ داخل \text{} (قبل از segmentation)
    final stripped = _stripDollarsInsideText(withLatinDigits);

    // L2: Segment (text ⟷ math)
    final segments = _segment(stripped);

    // L3: Process each math segment
    final processedSegments = <Segment>[];
    for (final seg in segments) {
      if (seg.isMath) {
        final processed = _processMath(seg.content);
        processedSegments.add(Segment(
          type: SegmentType.math,
          content: processed,
          original: seg.original,
        ));
      } else {
        processedSegments.add(seg);
      }
    }

    // L4+L5: Analyze + Route
    final analysis = _analyze(processedSegments);
    final result = ProcessedLatex(
      segments: processedSegments,
      hasPersianInMath: analysis.hasPersianInMath,
      hasNestedEnv: analysis.hasNestedEnv,
      maxDepth: analysis.maxDepth,
      isHealthy: analysis.isHealthy,
      route: _decideRoute(
        hasPersianInMath: analysis.hasPersianInMath,
        hasNestedEnv: analysis.hasNestedEnv,
        maxDepth: analysis.maxDepth,
        isHealthy: analysis.isHealthy,
        segments: processedSegments,
      ),
    );

    // Cache
    if (_cache.length >= _CACHE_MAX) _cache.clear();
    _cache[raw] = result;
    return result;
  }

  static ProcessedLatex _empty() => const ProcessedLatex(
        segments: [],
        hasPersianInMath: false,
        hasNestedEnv: false,
        maxDepth: 0,
        isHealthy: true,
        route: RenderRoute.simple,
      );

  // ═══════════════════════════════════════════════════════════
  //  L0: Unicode Normalize
  // ═══════════════════════════════════════════════════════════

  static String _normalizeUnicode(String s) {
    return s
        // ی عربی → ی فارسی
        .replaceAll('\u064A', '\u06CC')
        // ک عربی → ک فارسی
        .replaceAll('\u0643', '\u06A9')
        // هی عربی → ه فارسی
        .replaceAll('\u0629', '\u0647')
        // ZWJ (U+200D) → حذف
        .replaceAll('\u200D', '')
        // RLM/LRM حذف
        .replaceAll('\u200E', '')
        .replaceAll('\u200F', '')
        // tab → space
        .replaceAll('\t', ' ')
        // چند فاصله → یکی
        .replaceAll(RegExp(r'  +'), ' ');
  }

  // ═══════════════════════════════════════════════════════════
  //  L1: Digit Normalize (همه‌جا لاتین)
  // ═══════════════════════════════════════════════════════════

  static const _persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  static const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  /// تبدیل همه‌ی ارقام (فارسی، عربی، و ارقام ریاضی) به لاتین
  static String _normalizeDigits(String s) {
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final c = s[i];
      // ارقام فارسی
      final pIdx = _persianDigits.indexOf(c);
      if (pIdx >= 0) {
        buf.write(pIdx);
        continue;
      }
      // ارقام عربی
      final aIdx = _arabicDigits.indexOf(c);
      if (aIdx >= 0) {
        buf.write(aIdx);
        continue;
      }
      // جداکننده‌ی هزارگان فارسی
      if (c == '\u066C' || c == '\u060C') {
        buf.write(',');
        continue;
      }
      // ممیز فارسی
      if (c == '\u066B') {
        buf.write('.');
        continue;
      }
      buf.write(c);
    }
    return buf.toString();
  }
  // ═══════════════════════════════════════════════════════════
  //  L1.5: Strip $ inside \text{} (قبل از segmentation)
  // ═══════════════════════════════════════════════════════════
  //
  //  مشکل: $ f(x) = \begin{cases}... & \text{$x\leq ۱$} ... \end{cases} $
  //  الگوی "text{$...$}" باعث می‌شه segmenter $ داخل \text{} رو به عنوان مرز فرمول ببینه.
  //
  //  راه‌حل: $ های داخل \text{} رو حذف کن (چون همه‌چیز داخل \text{} متن است).
  static String _stripDollarsInsideText(String s) {
    final buf = StringBuffer();
    int i = 0;
    int safety = 0;

    while (i < s.length && safety < 200000) {
      safety++;

      // آیا \text{ اینجا شروع می‌شه؟
      if (s.startsWith(r'\text{', i)) {
        buf.write(r'\text{');
        i += 6;

        // پیدا کردن } متناظر با nesting
        int depth = 1;
        while (i < s.length && depth > 0) {
          final c = s[i];
          if (c == r'\' && i + 1 < s.length) {
            // \} → کاراکتر escape شده
            if (s[i + 1] == '}') {
              if (depth > 1) buf.write('\\}');
              i += 2;
              continue;
            }
            buf.write(c);
            buf.write(s[i + 1]);
            i += 2;
            continue;
          }
          if (c == '{') {
            depth++;
            buf.write(c);
            i++;
            continue;
          }
          if (c == '}') {
            depth--;
            if (depth == 0) {
              buf.write('}');
              i++;
              break;
            }
            buf.write(c);
            i++;
            continue;
          }
          // ⚡ $ رو داخل \text{} حذف کن
          if (c == r'$') {
            i++;
            continue;
          }
          buf.write(c);
          i++;
        }
        continue;
      }

      buf.write(s[i]);
      i++;
    }
    return buf.toString();
  }
  // ═══════════════════════════════════════════════════════════
  //  L2: Segment (text ⟷ math)
  // ═══════════════════════════════════════════════════════════

  /// تقسیم متن به segment های text و math
  /// Math = داخل $...$ یا $$...$$
  /// Text = بیرون از $...$
  static List<Segment> _segment(String source) {
    final ranges = <_Range>[];

    // پیدا کردن $...$ و $$...$$
    final dollarRe = RegExp(r'\$\$(.+?)\$\$|\$(.+?)\$', dotAll: true);
    for (final m in dollarRe.allMatches(source)) {
      ranges.add(_Range(m.start, m.end));
    }
    
    
    // Merge overlapping
    ranges.sort((a, b) => a.start.compareTo(b.start));
    final merged = <_Range>[];
    for (final r in ranges) {
      if (merged.isEmpty) {
        merged.add(r);
      } else {
        final last = merged.last;

        // ⚡ اگه دو رنج چسبیدن و کاراکتر جدایی $ هست، merge نکن
        // این برای $A$$B$ یا $$A$$$$B$$ لازمه
        final touching = r.start == last.end;
        final dollarBoundary = touching &&
            last.end > 0 &&
            last.end < source.length &&
            source[last.end - 1] == r'$' &&
            source[last.end] == r'$';

        if (dollarBoundary) {
          merged.add(r);
        } else if (r.start <= last.end) {
          merged[merged.length - 1] = _Range(
            last.start,
            r.end > last.end ? r.end : last.end,
          );
        } else {
          merged.add(r);
        }
      }
    }

    // ساخت segments
    final result = <Segment>[];
    int pos = 0;
    for (final r in merged) {
      if (r.start > pos) {
        result.add(Segment(
          type: SegmentType.text,
          content: source.substring(pos, r.start),
          original: source.substring(pos, r.start),
        ));
      }

      final raw = source.substring(r.start, r.end);
      String content;
      if (raw.startsWith(r'$$') && raw.endsWith(r'$$') && raw.length >= 4) {
        content = raw.substring(2, raw.length - 2);
      } else if (raw.startsWith(r'$') && raw.endsWith(r'$') && raw.length >= 2) {
        content = raw.substring(1, raw.length - 1);
      } else {
        content = raw;
      }

      if (content.trim().isNotEmpty) {
        result.add(Segment(
          type: SegmentType.math,
          content: content,
          original: raw,
        ));
      }
      pos = r.end;
    }

    if (pos < source.length) {
      result.add(Segment(
        type: SegmentType.text,
        content: source.substring(pos),
        original: source.substring(pos),
      ));
    }

    if (result.isEmpty) {
      result.add(Segment(
        type: SegmentType.text,
        content: source,
        original: source,
      ));
    }

    return result;
  }

  // ═══════════════════════════════════════════════════════════
  //  L3: Math Processor
  // ═══════════════════════════════════════════════════════════

  static String _processMath(String math) {
    var s = math.trim();

    // 3.1 — Fix محیط‌ها (align → aligned و ...)
    s = _fixEnvironments(s);

    // 3.1b — Fix \end{array \rightX} → \end{array} \rightX
    // ⚡ باید قبل از _fixArrayColumnSpecs باشه
    s = _fixBrokenEndEnv(s);

    // 3.1c — Fix \eqalign و \text{} خالی
    s = _fixEqalign(s);
    s = _fixEmptyText(s);

    // 3.2 — Fix array column specs (*{N}{c} → {ccc})
    s = _fixArrayColumnSpecs(s);

    // 3.3 — Fix \mathop{\lim}\limits → \lim
    s = _fixLimits(s);

    // 3.4 — Fix \cancel, \bcancel, \xcancel
    s = _fixCancel(s);

    // 3.5 — Fix \boxed{X} → X
    s = _fixBoxed(s);

    // 3.6 — Fix \overset{X}{Y} و \underset{X}{Y} → Y
    s = _fixOverset(s);

    // 3.7 — Fix \xrightarrow{} → \to
    s = _fixXrightarrow(s);

    // 3.8 — Fix {\log ^ X} → \log_X (اگر context پایه بود)
    s = _fixLogNotation(s);

    // 3.9 — حذف دستورات فاصله و style
    s = _removeSpaceCommands(s);

    // 3.10 — \gt, \lt, \Right: → >, <, \Rightarrow
    s = _fixLegacyCommands(s);

    // 3.11 — Collapse {{X}} → {X}
    s = _collapseDoubleBraces(s);

    // 3.12 — Balance braces
    s = _balanceBraces(s);

    // 3.13 — Balance \left / \right
    s = _balanceLeftRight(s);

    // 3.14 — حذف فاصله‌های اضافی
    s = s.replaceAll(RegExp(r'  +'), ' ').trim();

    return s;
  }

  // ─── 3.1: Environment fixes ───────────────────────────
  static String _fixEnvironments(String s) {
    s = s.replaceAll(r'\begin{align*}', r'\begin{aligned}');
    s = s.replaceAll(r'\end{align*}', r'\end{aligned}');
    s = s.replaceAll(r'\begin{align}', r'\begin{aligned}');
    s = s.replaceAll(r'\end{align}', r'\end{aligned}');
    s = s.replaceAll(r'\begin{gather*}', r'\begin{aligned}');
    s = s.replaceAll(r'\end{gather*}', r'\end{aligned}');
    s = s.replaceAll(r'\begin{gather}', r'\begin{aligned}');
    s = s.replaceAll(r'\end{gather}', r'\end{aligned}');
    s = s.replaceAll(r'\begin{eqnarray*}', r'\begin{aligned}');
    s = s.replaceAll(r'\end{eqnarray*}', r'\end{aligned}');
    s = s.replaceAll(r'\begin{eqnarray}', r'\begin{aligned}');
    s = s.replaceAll(r'\end{eqnarray}', r'\end{aligned}');
    return s;
  }

    // ─── 3.1b: \end{array \rightX} → \end{array} \rightX ──
  // ⚡ باگ دیتابیس: } اشتباه بعد از \right اومده
    // ─── 3.1b: \end{array \rightX → \end{array} \rightX ──
  // ⚡ باگ دیتابیس: } جا افتاده بعد از array
  static String _fixBrokenEndEnv(String s) {
    // الگو: \end{array \rightX  →  \end{array} \rightX
    // الگو: \end{array \rightX} →  \end{array} \rightX}
    s = s.replaceAllMapped(
      RegExp(
          r'\\end\{(array|matrix|cases|aligned|pmatrix|bmatrix|vmatrix)\s+(\\right)'),
      (m) => '\\end{${m[1]}} ${m[2]}',
    );
    return s;
  }

  // ─── 3.2: Array column spec (*{N}{c} → {ccc}) ────────
  static String _fixArrayColumnSpecs(String s) {
    final buf = StringBuffer();
    int i = 0;
    int safety = 0;

    while (i < s.length && safety < 50000) {
      safety++;

      if (s.startsWith(r'\begin{array}', i)) {
        final afterBegin = i + r'\begin{array}'.length;
        int k = afterBegin;
        while (k < s.length && s[k] == ' ') {
          k++;
        }

        if (k < s.length && s[k] == '{') {
          final colSpecEnd = _findMatchingBrace(s, k);
          if (colSpecEnd != null) {
            final envEnd = _findEndEnv(s, i);
            if (envEnd != null) {
              final colSpec = s.substring(k + 1, colSpecEnd);
              final bodyStart = colSpecEnd + 1;
              final bodyEnd = envEnd - r'\end{array}'.length;

              if (bodyEnd >= bodyStart) {
                final body = s.substring(bodyStart, bodyEnd);
                final actualCols = _countColumns(body);
                final newColSpec = _expandColSpec(colSpec, actualCols);

                buf.write(r'\begin{array}');
                buf.write('{');
                buf.write(newColSpec);
                buf.write('}');
                i = bodyStart;
                continue;
              }
            }
          }
        }
      }

      buf.write(s[i]);
      i++;
    }

    return buf.toString();
  }

  /// شمارش ستون‌های واقعی در body یک array
  static int _countColumns(String body) {
    int depth = 0;
    int maxCols = 1;
    int currentRowCols = 1;
    int i = 0;

    while (i < body.length) {
      final c = body[i];

      // escape
      if (c == '\\' && i + 1 < body.length) {
        // row separator `\\`
        if (body[i + 1] == '\\') {
          if (currentRowCols > maxCols) maxCols = currentRowCols;
          currentRowCols = 1;
          i += 2;
          continue;
        }
        // دستور escape شده
        i += 2;
        continue;
      }

      if (c == '{') {
        depth++;
        i++;
        continue;
      }
      if (c == '}') {
        if (depth > 0) depth--;
        i++;
        continue;
      }
      if (depth != 0) {
        i++;
        continue;
      }

      if (c == '&') currentRowCols++;
      i++;
    }

    if (currentRowCols > maxCols) maxCols = currentRowCols;
    return maxCols;
  }

  /// گسترش colSpec: *{N}{c} → ccc...، {c} → ccc...
  static String _expandColSpec(String colSpec, int actualCols) {
    final cols = actualCols < 1 ? 1 : actualCols;

    // حالت *{N}{X}
    final starMatch =
        RegExp(r'^\s*\*\{(\d+)\}\{([clr|]+)\}\s*$').firstMatch(colSpec);
    if (starMatch != null) {
      final x = starMatch.group(2)!;
      return List.filled(cols, x).join();
    }

    // حالت {ccc} یا {c} یا خالی
    final trimmed = colSpec.trim();
    if (trimmed.isEmpty) {
      return List.filled(cols, 'c').join();
    }
    if (RegExp(r'^[clr|]+$').hasMatch(trimmed)) {
      if (trimmed.length < cols) {
        return trimmed + List.filled(cols - trimmed.length, 'c').join();
      }
      return trimmed;
    }

    // الگوهای پیچیده (مثل p{2cm}) — دست نزن
    return colSpec;
  }

  // ─── 3.3: \mathop{\lim}\limits → \lim ────────────────
  static String _fixLimits(String s) {
    s = s.replaceAllMapped(
      RegExp(r'\\mathop\s*\{\s*\\lim\s*\}\s*\\limits?'),
      (m) => r'\lim',
    );
    s = s.replaceAllMapped(
      RegExp(r'\\mathop\s*\{\s*\\lim\s*\}'),
      (m) => r'\lim',
    );
    return s;
  }

  static String _fixCancel(String s) {
    final buf = StringBuffer();
    int i = 0;
    while (i < s.length) {
      String? cmd;
      if (s.startsWith(r'\cancel', i)) {
        cmd = r'\cancel';
      } else if (s.startsWith(r'\bcancel', i)) {
        cmd = r'\bcancel';
      } else if (s.startsWith(r'\xcancel', i)) {
        cmd = r'\xcancel';
      } else if (s.startsWith(r'\sout', i)) {
        cmd = r'\sout';
      }

      if (cmd != null) {
        int j = i + cmd.length;
        while (j < s.length && s[j] == ' ') {
          j++;
        }
        if (j < s.length && s[j] == '{') {
          int depth = 1;
          int k = j + 1;
          while (k < s.length && depth > 0) {
            if (s[k] == '\\' && k + 1 < s.length) {
              k += 2;
              continue;
            }
            if (s[k] == '{') depth++;
            if (s[k] == '}') depth--;
            k++;
          }
          if (depth == 0) {
            final inner = s.substring(j + 1, k - 1);
            buf.write(_fixCancel(inner));
            i = k;
            continue;
          }
        }
      }
      buf.write(s[i]);
      i++;
    }
    return buf.toString();
  }

  // ─── 3.5: \boxed{X} → X ───────────────────────────────
  static String _fixBoxed(String s) {
    for (int pass = 0; pass < 3; pass++) {
      final before = s;
      s = s.replaceAllMapped(
        RegExp(r'\\boxed\s*\{([^{}]*)\}'),
        (m) => m[1]!,
      );
      if (s == before) break;
    }
    return s;
  }

  // ─── 3.6: \overset{X}{Y} → Y ──────────────────────────
  static String _fixOverset(String s) {
    for (int pass = 0; pass < 3; pass++) {
      final before = s;
      s = s.replaceAllMapped(
        RegExp(
            r'\\(?:overset|underset|stackrel)\s*\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\}\s*\{([^{}]*(?:\{[^{}]*\}[^{}]*)*)\}'),
        (m) => m[1]!,
      );
      if (s == before) break;
    }
    return s;
  }

  // ─── 3.7: \xrightarrow{} → \to ────────────────────────
  static String _fixXrightarrow(String s) {
    s = s.replaceAllMapped(
      RegExp(r'\\xrightarrow\s*\{\s*\}'),
      (m) => r'\to',
    );
    s = s.replaceAllMapped(
      RegExp(r'\\xleftarrow\s*\{\s*\}'),
      (m) => r'\leftarrow',
    );
    return s;
  }

    // ─── 3.8: {\log ^X} → \log_X ─────────────────────────
  static String _fixLogNotation(String s) {
    // الگوی اول: {\log ^{\left( X \right)}} → \log_{X}
    s = s.replaceAllMapped(
      RegExp(
          r'\{\s*\\(log|ln|lg)\s*\^\s*\{?\s*\\left\(\s*(.+?)\s*\\right\)\s*\}?\s*\}'),
      (m) => '\\${m[1]}_{${m[2]}}',
    );

    // الگوی دوم: {\log ^N} یا {\log ^{N}} یا {{{\log }^N}} → \log_N
    s = s.replaceAllMapped(
      RegExp(
          r'\{\s*\{?\s*\\(log|ln|lg)\s*\}?\s*\^\s*\{?\s*(.+?)\s*\}\s*\}?'),
      (m) {
        final arg = m[2]!.trim();
        final n = int.tryParse(arg);

        // اگه عدد بزرگ‌تر از 99 بود → log طبیعی (نه پایه)
        if (n != null && n > 99) {
          return '\\${m[1]} $arg';
        }

        // اگه عدد ساده بود → بدون braces (\log_2)
        if (n != null) {
          return '\\${m[1]}_$arg';
        }

        // محتوای پیچیده → با braces
        return '\\${m[1]}_{$arg}';
      },
    );

    return s;
  }

  // ─── 3.9: حذف \quad, \qquad, \hfill, \,, \;, \!, \: ─
  static String _removeSpaceCommands(String s) {
     s = s.replaceAll(r'\mathop', '');     
    s = s.replaceAll(r'\,', ' ');
    s = s.replaceAll(r'\;', ' ');
    s = s.replaceAll(r'\:', ' ');
    s = s.replaceAll(r'\!', '');
    s = s.replaceAll(r'\hfill', ' ');
    s = s.replaceAll(r'\quad', ' ');
    s = s.replaceAll(r'\qquad', ' ');
    s = s.replaceAll(r'\limits', '');
    s = s.replaceAll(r'\nolimits', '');
    s = s.replaceAll(r'\displaystyle', '');
    s = s.replaceAll(r'\textstyle', '');
    s = s.replaceAll(r'\scriptstyle', '');
    s = s.replaceAll(r'\nearrow', '');
    s = s.replaceAll(r'\searrow', '');
    return s;
  }

  // ─── 3.10: \gt, \lt, \Right: ─────────────────────────
  static String _fixLegacyCommands(String s) {
    s = s.replaceAll(r'\Right:', r'\Rightarrow');
    s = s.replaceAll(r'\Right;', r'\Rightarrow');
    s = s.replaceAll(r'\gt', '>');
    s = s.replaceAll(r'\lt', '<');
    s = s.replaceAll(r'\amp', '&');
    return s;
  }

  // ─── 3.11: {{X}} → {X} ───────────────────────────────
  static String _collapseDoubleBraces(String s) {
    for (int i = 0; i < 5; i++) {
      final before = s;
      s = s.replaceAllMapped(
        RegExp(r'\{\{([^{}]*)\}\}'),
        (m) => '{${m[1]}}',
      );
      if (s == before) break;
    }
    return s;
  }

  // ─── 3.12: Balance braces ────────────────────────────
  static String _balanceBraces(String s) {
    final buf = StringBuffer();
    int opens = 0;
    int i = 0;

    while (i < s.length) {
      final c = s[i];

      // escape شده
      if (c == '\\' && i + 1 < s.length) {
        buf.write(c);
        buf.write(s[i + 1]);
        i += 2;
        continue;
      }

      if (c == '{') {
        opens++;
        buf.write(c);
      } else if (c == '}') {
        if (opens > 0) {
          opens--;
          buf.write(c);
        }
        // } اضافی → حذف
      } else {
        buf.write(c);
      }
      i++;
    }

    // بستن آکولادهای باز
    while (opens-- > 0) {
      buf.write('}');
    }

    return buf.toString();
  }

  // ─── 3.13: Balance \left / \right ────────────────────
  static String _balanceLeftRight(String s) {
    final lefts = <int>[];
    final rights = <int>[];

    int i = 0;
    while (i < s.length) {
      if (s[i] == '\\' && i + 1 < s.length) {
        if (s.startsWith(r'\left', i) && _isDelimiterAt(s, i + 5)) {
          lefts.add(i);
          i += 5;
          continue;
        }
        if (s.startsWith(r'\right', i) && _isDelimiterAt(s, i + 6)) {
          rights.add(i);
          i += 6;
          continue;
        }
        i += 2;
        continue;
      }
      i++;
    }

    if (lefts.length == rights.length) return s;

    if (lefts.length > rights.length) {
      final missing = lefts.length - rights.length;
      final additions = List.filled(missing, r' \right.').join();
      return '$s$additions';
    } else {
      int extra = rights.length - lefts.length;
      final toRemove = rights.sublist(rights.length - extra);
      final buf = StringBuffer();
      i = 0;
      int removeIdx = 0;
      while (i < s.length) {
        if (removeIdx < toRemove.length && i == toRemove[removeIdx]) {
          i += 6;
          while (i < s.length && s[i] == ' ') {
            i++;
          }
          if (i < s.length) {
            if (s[i] == '\\' &&
                i + 1 < s.length &&
                (s[i + 1] == '{' || s[i + 1] == '}')) {
              i += 2;
            } else {
              i += 1;
            }
          }
          removeIdx++;
          continue;
        }
        buf.write(s[i]);
        i++;
      }
      return buf.toString();
    }
  }

  static bool _isDelimiterAt(String s, int pos) {
    while (pos < s.length && s[pos] == ' ') {
      pos++;
    }
    if (pos >= s.length) return false;
    final c = s[pos];
    if ('()[]|.'.contains(c)) return true;
    if (c == '\\' && pos + 1 < s.length) {
      return s[pos + 1] == '{' || s[pos + 1] == '}';
    }
    return false;
  }

  // ═══════════════════════════════════════════════════════════
  //  L4: Analyze
  // ═══════════════════════════════════════════════════════════

  static _Analysis _analyze(List<Segment> segments) {
    bool hasPersianInMath = false;
    bool hasNestedEnv = false;
    int maxDepth = 0;
    bool isHealthy = true;

    for (final seg in segments) {
      if (!seg.isMath) continue;

      // Persian داخل \text{}
      if (RegExp(
              r'\\text\s*\{[^}]*[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF][^}]*\}')
          .hasMatch(seg.content)) {
        hasPersianInMath = true;
      }

      // محیط تودرتو
      final envCount = RegExp(r'\\begin\{').allMatches(seg.content).length;
      if (envCount > 1) hasNestedEnv = true;

      // عمق
      final depth = _calcDepth(seg.content);
      if (depth > maxDepth) maxDepth = depth;

      // Health
      if (!_isHealthy(seg.content)) isHealthy = false;
    }

    return _Analysis(
      hasPersianInMath: hasPersianInMath,
      hasNestedEnv: hasNestedEnv,
      maxDepth: maxDepth,
      isHealthy: isHealthy,
    );
  }

  /// حداکثر عمق nesting آکولادها
  static int _calcDepth(String s) {
    int depth = 0;
    int maxDepth = 0;
    int i = 0;
    while (i < s.length) {
      if (s[i] == '\\' && i + 1 < s.length) {
        i += 2;
        continue;
      }
      if (s[i] == '{') {
        depth++;
        if (depth > maxDepth) maxDepth = depth;
      }
      if (s[i] == '}') {
        if (depth > 0) depth--;
      }
      i++;
    }
    return maxDepth;
  }

  /// بررسی سلامت segment ریاضی
  static bool _isHealthy(String math) {
    // ۱. آکولاد نامتوازن
    int opens = 0;
    int i = 0;
    while (i < math.length) {
      if (math[i] == '\\' && i + 1 < math.length) {
        i += 2;
        continue;
      }
      if (math[i] == '{') opens++;
      else if (math[i] == '}') opens--;
      if (opens < 0) return false;
      i++;
    }
    if (opens != 0) return false;

    // ۲. \left / \right نامتوازن
    int lc = 0, rc = 0;
    i = 0;
    while (i < math.length) {
      if (math[i] == '\\' && i + 1 < math.length) {
        if (math.startsWith(r'\left', i) && _isDelimiterAt(math, i + 5)) {
          lc++;
          i += 5;
          continue;
        }
        if (math.startsWith(r'\right', i) && _isDelimiterAt(math, i + 6)) {
          rc++;
          i += 6;
          continue;
        }
        i += 2;
        continue;
      }
      i++;
    }
    if (lc != rc) return false;

    // ۳. الگوهای هنوز مشکل‌دار
    const problematic = [
      r'\log ^',
      r'\log^',
      r'\overset',
      r'\underset',
      r'\cancel',
      r'\bcancel',
      r'\xcancel',

      r'\begin{align}',
      r'\end{align}',
      r'\begin{gather}',
      r'\end{gather}',
      r'\begin{eqnarray}',
      r'\end{eqnarray}',
      r'*{',
      r'\mathop',
    ];
    for (final p in problematic) {
      if (math.contains(p)) return false;
    }

    return true;
  }

  // ═══════════════════════════════════════════════════════════
  //  L5: Route
  // ═══════════════════════════════════════════════════════════

  static RenderRoute _decideRoute({
    required bool hasPersianInMath,
    required bool hasNestedEnv,
    required int maxDepth,
    required bool isHealthy,
    required List<Segment> segments,
  }) {
    if (!isHealthy) return RenderRoute.fallback;

    if (hasPersianInMath) return RenderRoute.katex;

    if (hasNestedEnv) return RenderRoute.katex;

    if (maxDepth >= 4) return RenderRoute.katex;

    for (final seg in segments) {
      if (!seg.isMath) continue;
      if (_needsKatex(seg.content)) return RenderRoute.katex;
    }

    return RenderRoute.simple;
  }

  static bool _needsKatex(String math) {
    // خط جدید
    if (math.contains(r'\\')) return true;

    const hardCases = [
      r'\begin{cases}',
      r'\begin{aligned}',
      r'\begin{matrix}',
      r'\begin{pmatrix}',
      r'\begin{bmatrix}',
      r'\begin{vmatrix}',
      r'\substack',
      r'\subarray',
      r'\overbrace',
      r'\underbrace',
      r'\xrightarrow',
      r'\xleftarrow',
      r'\binom',
      r'\choose',
      r'\atop',
      r'\genfrac',
    ];
    for (final h in hardCases) {
      if (math.contains(h)) return true;
    }

    return false;
  }

  // ═══════════════════════════════════════════════════════════
  //  Helpers
  // ═══════════════════════════════════════════════════════════
    // ─── 3.15: \eqalign{...} → \begin{aligned}...\end{aligned} ─
  static String _fixEqalign(String s) {
    s = s.replaceAllMapped(
      RegExp(r'\\eqalign\s*\{([^{}]*(?:\{[^{}]*\}[^{}]*)*)\}'),
      (m) => '\\begin{aligned}${m[1]}\\end{aligned}',
    );
    s = s.replaceAll(r'\cr', r'\\');
    return s;
  }

  // ─── 3.16: \text{} خالی و {\text{ }} ─────────────────────
  static String _fixEmptyText(String s) {
    s = s.replaceAll(r'\text{}', '');
    s = s.replaceAllMapped(
      RegExp(r'\{\s*\\text\{\s*\}\s*\}'),
      (m) => ' ',
    );
    return s;
  }
  /// پیدا کردن `}` متناظر با `{` در startPos
  static int? _findMatchingBrace(String s, int startPos) {
    if (startPos >= s.length || s[startPos] != '{') return null;
    int depth = 1;
    int i = startPos + 1;
    while (i < s.length) {
      if (s[i] == '\\' && i + 1 < s.length) {
        i += 2;
        continue;
      }
      if (s[i] == '{') depth++;
      if (s[i] == '}') {
        depth--;
        if (depth == 0) return i;
      }
      i++;
    }
    return null;
  }

  /// پیدا کردن `\end{envName}` متناظر با `\begin{envName}` در startPos
  static int? _findEndEnv(String s, int startPos) {
    final bStart = s.indexOf('{', startPos);
    if (bStart == -1) return null;
    final bEnd = s.indexOf('}', bStart);
    if (bEnd == -1) return null;
    final envName = s.substring(bStart + 1, bEnd);

    // ⚠️ نکته: از string معمولی استفاده می‌کنیم نه raw
    // چون می‌خوایم $envName interpolate بشه
    final beginTag = '\\begin{$envName}';
    final endTag = '\\end{$envName}';
    final beginLen = beginTag.length;
    final endLen = endTag.length;

    int depth = 1;
    int i = bEnd + 1;
    while (i < s.length) {
      if (s[i] == '\\' && i + 1 < s.length) {
        if (s.startsWith(beginTag, i)) {
          depth++;
          i += beginLen;
          continue;
        }
        if (s.startsWith(endTag, i)) {
          depth--;
          if (depth == 0) return i + endLen;
          i += endLen;
          continue;
        }
        i += 2;
        continue;
      }
      i++;
    }
    return null;
  }
}

// ═══════════════════════════════════════════════════════════
//   Internal Models
// ═══════════════════════════════════════════════════════════

class _Range {
  final int start, end;
  const _Range(this.start, this.end);
}

class _Analysis {
  final bool hasPersianInMath;
  final bool hasNestedEnv;
  final int maxDepth;
  final bool isHealthy;

  const _Analysis({
    required this.hasPersianInMath,
    required this.hasNestedEnv,
    required this.maxDepth,
    required this.isHealthy,
  });
}