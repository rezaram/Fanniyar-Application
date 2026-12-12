import 'dart:io';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'flashcard_progress_db.dart';

class Flashcard {
  final int id;
  final String category;
  final String lessonTitle;
  final String question;
  final String answer;
  final bool isReview;

  Flashcard({
    required this.id,
    required this.category,
    required this.lessonTitle,
    required this.question,
    required this.answer,
    this.isReview = false,
  });

  String get key => '$category|$id';
}

class FlashcardService {
  static Database? _contentDb;
  static bool _didReset = false;

  static const _tableMap = {
    'technical': 'tests_technical',
    'foundation': 'tests_foundation',
    'general': 'tests_general',
    'non_technical': 'tests_non_technical',
  };

  static bool get didReset => _didReset;
  static void clearResetFlag() => _didReset = false;

  static String categoryLabel(String cat) {
    switch (cat) {
      case 'technical':
        return 'تخصصی';
      case 'foundation':
        return 'پایه';
      case 'general':
        return 'عمومی';
      case 'non_technical':
        return 'غیرفنی';
      default:
        return cat;
    }
  }

  static Future<Database> _content() async {
    if (_contentDb != null) return _contentDb!;
    final dbPath = p.join(await getDatabasesPath(), 'content.db');
    if (!await databaseExists(dbPath)) {
      final bytes = await rootBundle.load('assets/db/content.db');
      final dir = Directory(p.dirname(dbPath));
      if (!await dir.exists()) await dir.create(recursive: true);
      await File(dbPath).writeAsBytes(bytes.buffer.asUint8List());
    }
    _contentDb = await openDatabase(dbPath, readOnly: true);
    return _contentDb!;
  }

  // ═══════════════════════════════════════════
  //  🎴 گرفتن کارت‌ها برای جلسه
  // ═══════════════════════════════════════════
  static Future<List<Flashcard>> fetchSession({
    required List<String> categories,
    int total = 10,
    int reviewLimit = 5,
  }) async {
    if (categories.isEmpty) return [];

    _didReset = false;

    final progress = FlashcardProgressDb.instance;
    final result = <Flashcard>[];
    final pickedKeys = <String>{};

    // ═══ ۱) کارت‌های unknown/reviewed قبلی ═══
    final reviewPairs = await progress.getReviewPairs(limit: 50);
    if (reviewPairs.isNotEmpty) {
      // فیلتر کن فقط کارت‌هایی که توی دسته‌های انتخاب‌شده هستن
      final filtered = reviewPairs
          .where((p) => categories.contains(p.category))
          .toList();
      filtered.shuffle(Random());

      final reviewCards = await _fetchByPairs(filtered.take(reviewLimit).toList());

      for (final c in reviewCards) {
        result.add(Flashcard(
          id: c.id,
          category: c.category,
          lessonTitle: c.lessonTitle,
          question: c.question,
          answer: c.answer,
          isReview: true,
        ));
        pickedKeys.add(c.key);
      }
    }

    // ═══ ۲) کارت‌های جدید ═══
    final remaining = total - result.length;
    if (remaining > 0) {
      // 🆕 همه‌ی کارت‌های موجود توی DB رو exclude کن (نه فقط mastered)
      final allExisting = await progress.getAllKeys();
      var newCards = await _fetchRandom(
        categories: categories,
        excludeKeys: {...allExisting, ...pickedKeys},
        limit: remaining,
      );

      // ═══ ۳) اگه هیچی نبود → ریست ═══
      if (newCards.isEmpty && result.isEmpty) {
        await progress.reset();
        _didReset = true;
        newCards = await _fetchRandom(
          categories: categories,
          excludeKeys: {},
          limit: total,
        );
      }

      result.addAll(newCards);
    }

    result.shuffle(Random());
    return result;
  }

  // ═══════════════════════════════════════════
  //  📥 گرفتن کارت‌های unknown (برای دفترچه غلط‌ها)
  // ═══════════════════════════════════════════
  static Future<List<Flashcard>> fetchUnknownCards({
    int limit = 200,
  }) async {
    final progress = FlashcardProgressDb.instance;
    final pairs = await progress.getUnknownPairs(limit: limit);
    if (pairs.isEmpty) return [];
    return _fetchByPairs(pairs);
  }

  // ═══════════════════════════════════════════
  //  🎯 fetch با استفاده از (category, id)
  // ═══════════════════════════════════════════
  static Future<List<Flashcard>> _fetchByPairs(
      List<({String category, int cardId})> pairs) async {
    if (pairs.isEmpty) return [];
    final db = await _content();
    final all = <Flashcard>[];
    final seen = <String>{};

    // گروه‌بندی بر اساس دسته
    final grouped = <String, List<int>>{};
    for (final p in pairs) {
      grouped.putIfAbsent(p.category, () => []).add(p.cardId);
    }

    for (final entry in grouped.entries) {
      final cat = entry.key;
      final ids = entry.value;
      final table = _tableMap[cat];
      if (table == null) continue;

      // تکه‌تکه (SQLite limit)
      const batchSize = 500;
      for (var i = 0; i < ids.length; i += batchSize) {
        final chunk = ids.sublist(
          i,
          (i + batchSize > ids.length) ? ids.length : i + batchSize,
        );
        final placeholders = List.filled(chunk.length, '?').join(',');

        final rows = await db.rawQuery('''
          SELECT id, lesson_title, question, answer_text,
                 option_1, option_2, option_3, option_4, correct_index
          FROM $table
          WHERE id IN ($placeholders)
        ''', chunk);

        for (final r in rows) {
          final q = (r['question'] as String? ?? '').trim();
          var a = (r['answer_text'] as String? ?? '').trim();
          if (a.isEmpty) {
            final idx = (r['correct_index'] as int?) ?? 0;
            a = (r['option_${idx + 1}'] as String? ?? '').trim();
          }
          if (q.isEmpty || a.isEmpty) continue;

          final id = r['id'] as int;
          final k = '$cat|$id';
          if (seen.contains(k)) continue;
          seen.add(k);

          all.add(Flashcard(
            id: id,
            category: cat,
            lessonTitle: (r['lesson_title'] as String? ?? '').trim(),
            question: q,
            answer: a,
          ));
        }
      }
    }
    return all;
  }

  // ═══════════════════════════════════════════
  //  کوئری فیلتر
  // ═══════════════════════════════════════════
  static const _whereClause = '''
    answer_text IS NOT NULL
    AND TRIM(answer_text) != ''
    AND LENGTH(TRIM(answer_text)) BETWEEN 5 AND 200
    AND LENGTH(TRIM(question)) BETWEEN 15 AND 300
    AND (question_image IS NULL OR TRIM(question_image) = '')
    AND (answer_image IS NULL OR TRIM(answer_image) = '')
    AND question NOT LIKE '%کدام گزینه%'
    AND question NOT LIKE '%کدام یک از موارد زیر%'
    AND question NOT LIKE '%کدام مورد%'
    AND question NOT LIKE '%کدام عبارت%'
    AND question NOT LIKE '%كدام گزينه%'
    AND question NOT LIKE '%صحیح است%'
    AND question NOT LIKE '%نادرست است%'
    AND answer_text NOT LIKE '%دلایل رد گزینه%'
    AND answer_text NOT LIKE '%علت نا درست%'
    AND answer_text NOT LIKE '%علت نادرست%'
    AND answer_text NOT LIKE '%رد گزینه%'
    AND answer_text NOT LIKE '%گزینه%'
    AND answer_text NOT LIKE '%گزینع%'
    AND answer_text NOT LIKE '%صحیح است%'
    AND answer_text NOT LIKE '%در صفحه%'
    AND answer_text NOT LIKE '%صفحۀ%'
    AND answer_text NOT LIKE '%به صفحه%'
    AND answer_text NOT LIKE '%ارائه شده%'
    AND answer_text NOT LIKE '%صفحه %'
    AND answer_text NOT LIKE '%ذکر شده%'
    AND answer_text NOT LIKE '%مراجعه شود%'
    AND answer_text NOT LIKE '%کتاب درسی%'
    AND question NOT LIKE '%\\frac%'
    AND question NOT LIKE '%\\sqrt%'
    AND question NOT LIKE '%×%'
    AND question NOT LIKE '%÷%'
    AND question NOT LIKE '%√%'
    AND question NOT LIKE '%π%'
    AND question NOT LIKE '%محاسبه%'
    AND question NOT LIKE '%حساب کن%'
    AND question NOT LIKE '%بدست آور%'
    AND question NOT LIKE '%مقدار%'
    AND question NOT LIKE '%معادله%'
    AND question NOT LIKE '%الگوریتم زیر%'
    AND question NOT LIKE '%حاصل%'
    AND question NOT LIKE '%مجموع%'
    AND question NOT LIKE '%تفریق%'
    AND question NOT LIKE '%ضرب%'
    AND question NOT LIKE '%شکل%'
    AND question NOT LIKE '%نمودار%'
    AND question NOT LIKE '%جدول زیر%'
    AND question NOT LIKE '%در تصویر%'
    AND question NOT LIKE '%در شکل%'
    AND question NOT LIKE '%تصویر زیر%'
    AND question NOT LIKE '%...%'
  ''';

  static Future<List<Flashcard>> _fetchRandom({
    required List<String> categories,
    required Set<String> excludeKeys,
    required int limit,
  }) async {
    if (categories.isEmpty || limit <= 0) return [];
    final db = await _content();
    final perCategory = (limit / categories.length).ceil();
    final all = <Flashcard>[];

    for (final cat in categories) {
      final table = _tableMap[cat];
      if (table == null) continue;

      // فیلتر exclude برای این دسته
      final excludeIdsForCat = excludeKeys
          .where((k) => k.startsWith('$cat|'))
          .map((k) => int.tryParse(k.split('|').last) ?? -1)
          .where((i) => i > 0)
          .toList();

      String excludeClause = '';
      if (excludeIdsForCat.isNotEmpty) {
        final ids = excludeIdsForCat.take(1000).join(',');
        excludeClause = 'AND id NOT IN ($ids)';
      }

      final specialFilter = cat == 'foundation'
          ? "AND lesson_key != 'math3'"
          : '';

      final rows = await db.rawQuery('''
        SELECT id, lesson_title, question, answer_text,
               option_1, option_2, option_3, option_4, correct_index
        FROM $table
        WHERE $_whereClause
        $specialFilter
        $excludeClause
        ORDER BY RANDOM()
        LIMIT $perCategory
      ''');

      for (final r in rows) {
        final q = (r['question'] as String? ?? '').trim();
        var a = (r['answer_text'] as String? ?? '').trim();
        if (a.isEmpty) {
          final idx = (r['correct_index'] as int?) ?? 0;
          a = (r['option_${idx + 1}'] as String? ?? '').trim();
        }
        if (q.isEmpty || a.isEmpty) continue;
        all.add(Flashcard(
          id: r['id'] as int,
          category: cat,
          lessonTitle: (r['lesson_title'] as String? ?? '').trim(),
          question: q,
          answer: a,
        ));
      }
    }

    all.shuffle(Random());
    return all.take(limit).toList();
  }
}