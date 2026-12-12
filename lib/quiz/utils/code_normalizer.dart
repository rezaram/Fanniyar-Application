/// ⚡ CodeNormalizer — پاکسازی کد (C#, SQL, PHP, HTML)
class CodeNormalizer {
  CodeNormalizer._();

  static String normalize(String raw) {
    if (raw.trim().isEmpty) return raw;

    var s = raw;
    s = fixHtmlEntities(s);
    s = fixDigits(s);
    s = cleanupPunctuation(s);
    s = fixOperators(s);
    s = fixIncDec(s);
    s = fixKeywords(s);
    s = fixSqlKeywords(s);   // 🆕
    s = collapseSpaces(s);
    s = smartLineBreaks(s);
    return s.trim();
  }

  // ═══════════════════════════════════════════════════════════
  //  🆕 ۱.5. SQL keywords → UPPERCASE (استاندارد)
  // ═══════════════════════════════════════════════════════════
  static const _sqlKeywords = [
    'SELECT', 'FROM', 'WHERE', 'INSERT', 'UPDATE', 'DELETE',
    'CREATE', 'DROP', 'ALTER', 'COUNT', 'SUM', 'AVG', 'MIN', 'MAX',
    'ORDER BY', 'GROUP BY', 'HAVING', 'JOIN', 'INNER', 'LEFT',
    'RIGHT', 'OUTER', 'ON', 'AND', 'OR', 'NOT', 'IN', 'LIKE',
    'BETWEEN', 'AS', 'DISTINCT', 'LIMIT', 'OFFSET', 'UNION',
    'VALUES', 'INTO', 'SET', 'TABLE', 'DATABASE', 'INDEX',
    'PRIMARY', 'FOREIGN', 'KEY', 'REFERENCES', 'IS', 'NULL',
  ];

  static String fixSqlKeywords(String s) {
    for (final kw in _sqlKeywords) {
      // هر حالت (select, Select, sElEcT) → UPPERCASE
      final re = RegExp('\\b${kw.replaceAll(' ', r'\s+')}\\b',
          caseSensitive: false);
      s = s.replaceAllMapped(re, (_) => kw);
    }
    return s;
  }

  // ═══════════════════════════════════════════════════════════
  //  🆕 ۱.6. پاکسازی ; و , اضافی
  // ═══════════════════════════════════════════════════════════
  static String cleanupPunctuation(String s) {
    // ; , → ;
    s = s.replaceAllMapped(RegExp(r';\s*,'), (m) => ';');
    s = s.replaceAllMapped(RegExp(r',\s*;'), (m) => ';');

    // ; ; → ;
    s = s.replaceAllMapped(RegExp(r';\s*;'), (m) => ';');

    // , , → ,
    s = s.replaceAllMapped(RegExp(r',\s*,'), (m) => ',');

    // ; و , از ابتدای متن
    s = s.replaceFirst(RegExp(r'^[\s;,]+'), '');

    // حرف فارسی + ` ;` + حرف/عدد → فاصله
    s = s.replaceAllMapped(
      RegExp(r'([\u0600-\u06FF])\s*;\s*([a-zA-Z0-9])'),
      (m) => '${m[1]} ${m[2]}',
    );

    // عدد + ` ;` + حرف → فاصله
    s = s.replaceAllMapped(
      RegExp(r'([0-9۰-۹])\s*;\s*([a-zA-Z])'),
      (m) => '${m[1]} ${m[2]}',
    );

    // خطوط فقط-`;`
    s = s.replaceAll(RegExp(r'^[;\s]+$', multiLine: true), '');
    s = s.replaceAll(RegExp(r'^[,\s]+$', multiLine: true), '');

    // خطوط خالی اضافی
    s = s.replaceAll(RegExp(r'\n\s*\n'), '\n');

    return s;
  }

  // ═══════════════════════════════════════════════════════════
  //  HTML entities
  // ═══════════════════════════════════════════════════════════
  static String fixHtmlEntities(String s) {
    return s
        .replaceAll('&larr;', '←')
        .replaceAll('&rarr;', '→')
        .replaceAll('&uarr;', '↑')
        .replaceAll('&darr;', '↓')
        .replaceAll('&harr;', '↔')
        .replaceAll('&laquo;', '«')
        .replaceAll('&raquo;', '»')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&hellip;', '…')
        .replaceAll('&mdash;', '—')
        .replaceAll('&ndash;', '–');
  }

  // ═══════════════════════════════════════════════════════════
  //  ارقام → لاتین
  // ═══════════════════════════════════════════════════════════
  static const _fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  static const _ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  static String fixDigits(String s) {
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final c = s[i];
      final fi = _fa.indexOf(c);
      if (fi >= 0) {
        buf.write(fi);
        continue;
      }
      final ai = _ar.indexOf(c);
      if (ai >= 0) {
        buf.write(ai);
        continue;
      }
      if (c == '\u066B') {
        buf.write('.');
        continue;
      }
      if (c == '\u066C' || c == '\u060C') {
        buf.write(',');
        continue;
      }
      buf.write(c);
    }
    return buf.toString();
  }

  // ═══════════════════════════════════════════════════════════
  //  عملگرهای شکسته
  // ═══════════════════════════════════════════════════════════
  static String fixOperators(String s) {
    const map = {
      r'> =': '>=',
      r'< =': '<=',
      r'= =': '==',
      r'! =': '!=',
      r'- =': '-=',
      r'+ =': '+=',
      r'* =': '*=',
      r'/ =': '/=',
      r'% =': '%=',
      r'& =': '&=',
      r'| =': '|=',
      r'^ =': '^=',
      r'& &': '&&',
      r'| |': '||',
    };
    for (final e in map.entries) {
      s = s.replaceAll(e.key, e.value);
    }
    return s;
  }

  // ═══════════════════════════════════════════════════════════
  //  ++ / --
  // ═══════════════════════════════════════════════════════════
  static String fixIncDec(String s) {
    s = s.replaceAll('+ +', '++');
    s = s.replaceAll('- -', '--');
    return s;
  }

  // ═══════════════════════════════════════════════════════════
  //  کیوردهای C# → lowercase
  // ═══════════════════════════════════════════════════════════
  static const _keywords = [
    'foreach', 'for', 'while', 'if', 'else', 'switch', 'case',
    'return', 'break', 'continue', 'do', 'try', 'catch', 'finally',
    'throw', 'using', 'namespace',
    'int', 'float', 'double', 'string', 'char', 'bool', 'long',
    'short', 'var', 'void', 'class', 'const', 'static', 'public',
    'private', 'new', 'decimal', 'byte', 'echo', 'print', 'array',
    'function', 'strlen', 'count', 'implode', 'explode',
  ];

  static String fixKeywords(String s) {
    for (final k in _keywords) {
      final cap = '${k[0].toUpperCase()}${k.substring(1)}';
      s = s.replaceAll(RegExp('\\b$cap\\b'), k);
      s = s.replaceAll(RegExp('\\b${k.toUpperCase()}\\b'), k);
    }
    return s;
  }

  // ═══════════════════════════════════════════════════════════
  //  فاصله‌ها
  // ═══════════════════════════════════════════════════════════
  static String collapseSpaces(String s) {
    s = s.replaceAll(RegExp(r'[ \t]+'), ' ');
    s = s.replaceAllMapped(RegExp(r'\s+([,;\)\]\}])'), (m) => m[1]!);
    s = s.replaceAllMapped(RegExp(r'([\(\[\{])\s+'), (m) => m[1]!);
    s = s.replaceAllMapped(
      RegExp(r'\s*([<>!]=?)\s*'),
      (m) => ' ${m[1]} ',
    );
    s = s.replaceAll(RegExp(r'\s*,\s*'), ', ');
    s = s.replaceAll(RegExp(r';\s+'), '; ');
    s = s.replaceAll(RegExp(r'  +'), ' ');
    return s;
  }

  // ═══════════════════════════════════════════════════════════
  //  خط‌شکنی
  // ═══════════════════════════════════════════════════════════
  static String smartLineBreaks(String s) {
    if (s.contains('\n')) {
      return s
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .join('\n');
    }

    final buf = StringBuffer();
    int paren = 0, brace = 0, bracket = 0;
    bool inString = false;
    String quote = '';

    for (int i = 0; i < s.length; i++) {
      final c = s[i];

      if (inString) {
        buf.write(c);
        if (c == quote && (i == 0 || s[i - 1] != '\\')) {
          inString = false;
          quote = '';
        }
        continue;
      }
      if (c == '"' || c == "'") {
        inString = true;
        quote = c;
        buf.write(c);
        continue;
      }

      if (c == '(') paren++;
      if (c == ')' && paren > 0) paren--;
      if (c == '[') bracket++;
      if (c == ']' && bracket > 0) bracket--;
      if (c == '{') brace++;
      if (c == '}' && brace > 0) brace--;

      buf.write(c);

      if (c == ';' && paren == 0 && bracket == 0 && brace == 0) {
        int j = i + 1;
        while (j < s.length && s[j] == ' ') j++;
        if (j < s.length && s[j] != '}' && s[j] != '\n') {
          buf.write('\n');
          i = j - 1;
        }
      }
    }
    return buf.toString();
  }
} 