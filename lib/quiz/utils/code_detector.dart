/// ⚡ CodeDetector — تشخیص کد (نسخه‌ی نهایی با lessonKey)
class CodeDetector {
  CodeDetector._();

  // ═══════════════════════════════════════════════════════════
  //  📚 درس‌هایی که SQL detection توشون فعاله
  // ═══════════════════════════════════════════════════════════
  static const _sqlLessons = {
    'tarahi_web',
    'tose_barnamehsazi',
    'tolid_mohtava',
    'tejarat_electronic',
  };

  // ═══════════════════════════════════════════════════════════
  //  🛡️ محافظت ریاضی
  // ═══════════════════════════════════════════════════════════
  static bool hasLatexMarkers(String raw) {
    if (raw.contains('\\')) return true;
    if (!raw.contains(r'$')) return false;

    if (raw.contains('<?php')) return false;
    if (raw.contains('?>')) return false;
    if (raw.contains(r'$_POST')) return false;
    if (raw.contains(r'$_GET')) return false;
    if (raw.contains(r'$_FILES')) return false;
    if (raw.contains(r'$_SESSION')) return false;
    if (raw.contains(r'$_SERVER')) return false;
    if (raw.contains(r'$_COOKIE')) return false;

    if (RegExp(r'\$\w+\s*\[').hasMatch(raw)) return false;
    if (RegExp(r'\$\w+\s*->').hasMatch(raw)) return false;
    if (RegExp(r'\$\w+\s*=\s*"').hasMatch(raw)) return false;
    if (RegExp(r"\$\w+\s*=\s*'").hasMatch(raw)) return false;
    if (RegExp(
            r'\b(echo|print|array|isset|unset|empty|strlen|count|pathinfo|basename|explode|implode|str_replace|strtolower|strtoupper|include|require|define|constant)\s*\(')
        .hasMatch(raw)) return false;

    if (RegExp(r'\$\$[^$]{1,500}\$\$').hasMatch(raw)) return true;
    if (RegExp(r'\$[^$\n]{1,300}\$').hasMatch(raw)) return true;

    return false;
  }

  // ═══════════════════════════════════════════════════════════
  static bool _hasPersianChar(String s) {
    for (int i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (c >= 0x0600 && c <= 0x06FF &&
          !(c >= 0x0660 && c <= 0x0669) &&
          !(c >= 0x06F0 && c <= 0x06F9)) {
        return true;
      }
      if (c >= 0xFB50 && c <= 0xFDFF) return true;
      if (c >= 0xFE70 && c <= 0xFEFF) return true;
    }
    return false;
  }

  // ═══════════════════════════════════════════════════════════
  //  🎯 هسته‌ی تشخیص (با lessonKey)
  // ═══════════════════════════════════════════════════════════
  static bool _hasActualCode(String t, {String? lessonKey}) {
    if (t.trim().isEmpty) return false;

    // SQL کامل
    if (RegExp(r'\bSELECT\b.*\bFROM\b', caseSensitive: false).hasMatch(t)) return true;
    if (RegExp(r'\bINSERT\s+INTO\b', caseSensitive: false).hasMatch(t)) return true;
    if (RegExp(r'\bUPDATE\s+\w+\s+SET\b', caseSensitive: false).hasMatch(t)) return true;
    if (RegExp(r'\bDELETE\s+FROM\b', caseSensitive: false).hasMatch(t)) return true;
    if (RegExp(r'\bCREATE\s+(TABLE|DATABASE|INDEX)\b', caseSensitive: false).hasMatch(t)) return true;
    if (RegExp(r'\b(ALTER|DROP)\s+TABLE\b', caseSensitive: false).hasMatch(t)) return true;

    // 🎯 SQL snippet — فقط برای درس‌های برنامه‌نویسی
    if (lessonKey != null && _sqlLessons.contains(lessonKey)) {
      if (_looksLikeSqlSnippet(t)) return true;
    }

    // PHP
    if (t.contains('<?php') || t.contains('?>')) return true;
    if (RegExp(r'\$[a-zA-Z_]\w*\s*=').hasMatch(t)) return true;
    if (RegExp(r'\$[a-zA-Z_]\w*\s*\[').hasMatch(t)) return true;
    if (RegExp(r'\$[a-zA-Z_]\w*\s*->').hasMatch(t)) return true;
    if (RegExp(r'\$_[A-Za-z]').hasMatch(t)) return true;
    if (RegExp(r'''\becho\s+["'\$]''').hasMatch(t)) return true;
    if (RegExp(r'\barray\s*\([^)]*\)').hasMatch(t)) return true;
    if (RegExp(r'\b(define|constant)\s*\(').hasMatch(t)) return true;
    if (RegExp(
            r'\b(pathinfo|basename|explode|implode|count|strlen|str_replace|strtolower|strtoupper|filter_var|move_uploaded_file|getimagesize|unlink|file_exists|isset|unset|empty|include|require)\s*\(')
        .hasMatch(t)) return true;

    // C# / Java / JS
    if (RegExp(
            r'\b(const|let|final|var|int|float|double|string|char|bool|long|short|byte|decimal|unsigned|signed)\s+[a-zA-Z_]\w*\s*=')
        .hasMatch(t)) return true;
    if (RegExp(
            r'\b(public|private|protected|static|void|class|function|namespace|using)\s+[a-zA-Z_]')
        .hasMatch(t)) return true;
    if (RegExp(
            r'\b(Console|System|Math|document|window|Array|Object|JSON|console|Date)\.\w+')
        .hasMatch(t)) return true;

    if (_hasCamelCaseFunction(t)) return true;

    if (RegExp(
            r'\b(foreach|for|while|if|switch|do|try|catch|throw|return)\s*[\(\{]')
        .hasMatch(t)) return true;

    if (RegExp(r'[a-zA-Z_]\w*\s*=\s*[^=;]+\s*;').hasMatch(t)) return true;
    if (RegExp(r'''[a-zA-Z_]\w*\s*\(\s*["']''').hasMatch(t)) return true;
    if (RegExp(r'\w\s*(\+\+|--)\s*;').hasMatch(t)) return true;
    if (RegExp(r'\b\w+\s*\([^)]+\)\s*;').hasMatch(t)) return true;

    // CSS
    if (_looksLikeCss(t)) return true;

    return false;
  }

  // ═══════════════════════════════════════════════════════════
  //  🆕 SQL words — فقط کلمات مخصوص SQL (بدون کلمات کوتاه عمومی)
  // ═══════════════════════════════════════════════════════════
  static const _sqlWords = {
    'SELECT', 'FROM', 'WHERE', 'INSERT', 'UPDATE', 'DELETE',
    'CREATE', 'ALTER', 'DROP', 'TRUNCATE',
    'TABLE', 'INDEX', 'DATABASE', 'VIEW', 'COLUMN',
    'PRIMARY', 'FOREIGN', 'REFERENCES',
    'JOIN', 'INNER', 'OUTER',
    'VALUES', 'INTO',
    'CONSTRAINT', 'UNIQUE', 'DEFAULT', 'NULL',
    'GROUP', 'ORDER', 'HAVING', 'ASC', 'DESC',
    'BETWEEN', 'LIKE',
    'ROLLBACK', 'COMMIT', 'TRANSACTION',
    'CASCADE', 'RESTRICT',
    'DISTINCT', 'LIMIT', 'OFFSET', 'UNION',
  };

  static bool _looksLikeSqlSnippet(String t) {
    final trimmed = t.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.length > 200) return false;
    if (_hasPersianChar(trimmed)) return false;

    final words = trimmed.split(RegExp(r'[\s()\[\],;.]+'));
    int count = 0;
    for (final w in words) {
      if (_sqlWords.contains(w.toUpperCase())) count++;
    }
    return count >= 1;
  }

  static bool _looksLikeCss(String t) {
    final trimmed = t.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.length > 300) return false;
    if (_hasPersianChar(trimmed)) return false;
    if (!trimmed.contains('{') || !trimmed.contains('}')) return false;
    if (!trimmed.contains(':') && !trimmed.contains(';')) return false;
    if (!RegExp(r'^[a-zA-Z.#]').hasMatch(trimmed)) return false;
    return true;
  }

  static bool _hasCamelCaseFunction(String t) {
    final re = RegExp(r'\b([a-zA-Z_]\w*)\s*\(');
    for (final m in re.allMatches(t)) {
      final name = m.group(1)!;
      if (name.length < 4) continue;
      if (name.toUpperCase() == name) continue;
      final isCamel = RegExp(r'^[a-z]+[A-Z]').hasMatch(name);
      final isPascal = RegExp(r'^[A-Z][a-z]+[A-Z]').hasMatch(name);
      if (!isCamel && !isPascal) continue;
      return true;
    }
    return false;
  }

  // ═══════════════════════════════════════════════════════════
  //  🎯 API عمومی (با lessonKey)
  // ═══════════════════════════════════════════════════════════
  static bool containsCode(String raw, {String? lessonKey}) {
    final text = raw.trim();
    if (text.isEmpty) return false;
    if (hasLatexMarkers(text)) return false;
    return _hasActualCode(text, lessonKey: lessonKey);
  }

  static bool looksLikeCode(String raw, {String? lessonKey}) {
    final text = raw.trim();
    if (text.isEmpty) return false;
    if (hasLatexMarkers(text)) return false;

    int latin = 0;
    int persian = 0;
    for (int i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      if ((c >= 0x30 && c <= 0x39) ||
          (c >= 0x41 && c <= 0x5A) ||
          (c >= 0x61 && c <= 0x7A)) {
        latin++;
      } else if ((c >= 0x0600 && c <= 0x06FF) &&
          !(c >= 0x0660 && c <= 0x0669) &&
          !(c >= 0x06F0 && c <= 0x06F9)) {
        persian++;
      }
    }
    if (latin == 0) return false;
    if (persian > 0 && (persian / (latin + persian)) > 0.15) return false;

    return _hasActualCode(text, lessonKey: lessonKey);
  }

  static bool looksLikeActualCode(String text, {String? lessonKey}) {
    final t = text.trim();
    if (t.length < 5) return false;
    if (hasLatexMarkers(t)) return false;
    return _hasActualCode(t, lessonKey: lessonKey);
  }
}