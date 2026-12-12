/// ⚡ پاک‌کننده‌ی متن
class TextCleaner {
    // ⚡ فقط خطوط کاملاً LaTeX (صفر فارسی) رو wrap می‌کنه
  static String _wrapPureLatexLines(String text) {
    final lines = text.split('\n');
    final result = <String>[];
    for (final line in lines) {
      final trimmed = line.trim();
      // Skip empty
      if (trimmed.isEmpty) { result.add(line); continue; }
      // Skip if has $
      if (trimmed.contains(r'$')) { result.add(line); continue; }
      // Skip if no LaTeX
      if (!RegExp(r'\\[a-zA-Z]+').hasMatch(trimmed)) {
        result.add(line); continue;
      }
      // Count Persian
      int persian = 0;
      for (int i = 0; i < trimmed.length; i++) {
        final c = trimmed.codeUnitAt(i);
        if ((c >= 0x0600 && c <= 0x06FF) ||
            (c >= 0xFB50 && c <= 0xFDFF) ||
            (c >= 0xFE70 && c <= 0xFEFF)) {
          persian++;
        }
      }
      // ⚡ فقط اگه صفر فارسی باشه → wrap
      if (persian == 0) {
        result.add('\$$trimmed\$');
      } else {
        result.add(line);
      }
    }
    return result.join('\n');
  }
    static String clean(String input) {
    if (input.isEmpty) return input;
    String text = input;

    // ۱. دیکد HTML
    text = _decodeHtmlEntities(text);



    // ۳. ⚡ wrap خطوط LaTeX خام (بدون $)
    text = _autoWrapLatexLines(text);
    // ⚡ wrap خطوط LaTeX خالص (بدون فارسی، بدون $)
    text = _wrapPureLatexLines(text);
    // ۴. فاصله‌های اضافی
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    return text.trim();
  }

  // ⚡ wrap خطوط LaTeX خام
  static String _autoWrapLatexLines(String text) {
    final lines = text.split('\n');
    final result = <String>[];

    for (final line in lines) {
      if (line.trim().isEmpty) {
        result.add(line);
        continue;
      }

      // اگه $ داره → دست نزن
      if (line.contains(r'$')) {
        result.add(line);
        continue;
      }

      // اگه LaTeX نداره → دست نزن
      if (!RegExp(r'\\[a-zA-Z]+').hasMatch(line)) {
        result.add(line);
        continue;
      }

      // شمارش کاراکترهای فارسی و غیرفارسی
      int persian = 0;
      int other = 0;
      for (int i = 0; i < line.length; i++) {
        if (RegExp(r'\s').hasMatch(line[i])) continue;
        if (_isPersianChar(line[i])) {
          persian++;
        } else {
          other++;
        }
      }

      // اگه اکثراً LaTeX بود → wrap
      if (other > 0 && (persian == 0 || persian * 3 < other)) {
        result.add('\$${line.trim()}\$');
      } else {
        result.add(line);
      }
    }

    return result.join('\n');
  }

  static bool _isPersianChar(String ch) {
    if (ch.isEmpty) return false;
    final c = ch.codeUnitAt(0);
    return (c >= 0x0600 && c <= 0x06FF) ||
        (c >= 0x0750 && c <= 0x077F) ||
        (c >= 0xFB50 && c <= 0xFDFF) ||
        (c >= 0xFE70 && c <= 0xFEFF);
  }
  static String _decodeHtmlEntities(String text) {
    text = text.replaceAll('&quot;', '"');
    text = text.replaceAll('&#39;', "'");
    text = text.replaceAll('&apos;', "'");
    text = text.replaceAll('&lt;', '<');
    text = text.replaceAll('&gt;', '>');
    text = text.replaceAll('&nbsp;', ' ');
    text = text.replaceAll('&amp;', '&');
    text = text.replaceAll('&larr;', '←');
    text = text.replaceAll('&rarr;', '→');
    text = text.replaceAll('&uarr;', '↑');
    text = text.replaceAll('&darr;', '↓');
    text = text.replaceAll('&harr;', '↔');
    text = text.replaceAll('&#x27;', "'");
    text = text.replaceAll('&#x2F;', '/');
    text = text.replaceAll('&hellip;', '…');
    text = text.replaceAll('&mdash;', '—');
    text = text.replaceAll('&ndash;', '–');
    text = text.replaceAll('&laquo;', '«');
    text = text.replaceAll('&raquo;', '»');
    return text;
  }


}