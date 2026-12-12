import 'database_helper.dart';
import '../models/quiz_question_lite.dart';
import '../utils/code_detector.dart';
/// ⚡ مدل سبک کتاب
class QuizLesson {
  final String lessonKey;
  final String titleFa;
  final String categoryKey;
  final String topicType;
  final int totalTopics;
  final int sortOrder;

  const QuizLesson({
    required this.lessonKey,
    required this.titleFa,
    required this.categoryKey,
    required this.topicType,
    required this.totalTopics,
    required this.sortOrder,
  });

  /// 🆕 برای دروس عمومی → «درس»، بقیه → «پودمان»
  String get topicLabel => categoryKey == 'general' ? 'درس' : 'پودمان';

  factory QuizLesson.fromMap(Map<String, dynamic> map) {
    return QuizLesson(
      lessonKey: map['lesson_key'] as String,
      titleFa: map['title_fa'] as String,
      categoryKey: map['category_key'] as String,
      topicType: map['topic_type'] as String,
      totalTopics: map['total_topics'] as int,
      sortOrder: map['sort_order'] as int,
    );
  }
}

/// ⚡ مدل سبک پودمان
class QuizTopic {
  final String lessonKey;
  final int topicNumber;
  final String topicTitle;
  final int totalTests;

  const QuizTopic({
    required this.lessonKey,
    required this.topicNumber,
    required this.topicTitle,
    required this.totalTests,
  });

  factory QuizTopic.fromMap(Map<String, dynamic> map) {
    return QuizTopic(
      lessonKey: map['lesson_key'] as String,
      topicNumber: map['topic_number'] as int,
      topicTitle: map['topic_title'] as String,
      totalTests: (map['total_tests'] as int?) ?? 0,
    );
  }
}
/// ⚡ مدل کوچیک برای متادیتای درس
class LessonMetaLite {
  final String title;
  final String topicType;
  const LessonMetaLite({required this.title, required this.topicType});
}
/// ⚡ سرویس کوئری‌های دیتابیس سوالات
class QuizDbService {
  static final QuizDbService instance = QuizDbService._();
  QuizDbService._();

  // ⚡ اسم جدول‌ها
  static const String tableTechnical = 'tests_technical';
  static const String tableFoundation = 'tests_foundation';
  static const String tableNonTechnical = 'tests_non_technical';
  static const String tableGeneral = 'tests_general';

  static const String tableLessons = 'lessons_meta';
  static const String tableTopics = 'topics_meta';

  // ==========================================================
  //              سوالات
  // ==========================================================

  Future<List<QuizQuestionLite>> getRandomFromCategory(
    String table, {
    int count = 10,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery(
      'SELECT * FROM $table ORDER BY RANDOM() LIMIT ?',
      [count],
    );
    return rows.map((e) => QuizQuestionLite.fromMap(e)).toList();
  }

  Future<List<QuizQuestionLite>> getRandomFromAll({
    int count = 10,
  }) async {
    final perTable = (count / 4).ceil();
    final all = <QuizQuestionLite>[];

    for (final table in [
      tableTechnical,
      tableFoundation,
      tableNonTechnical,
      tableGeneral,
    ]) {
      final q = await getRandomFromCategory(table, count: perTable);
      all.addAll(q);
    }

    all.shuffle();
    return all.take(count).toList();
  }
  /// 🎯 پیدا کردن سوالات کد از هر ۴ جدول
  /// با pre-filter SQL + تشخیص نهایی با CodeDetector
  Future<List<QuizQuestionLite>> findCodeQuestions({int count = 20}) async {
    final all = <QuizQuestionLite>[];
    final db = await DatabaseHelper.instance.database;

    for (final table in [
      tableTechnical,
      tableFoundation,
      tableGeneral,
      tableNonTechnical,
    ]) {
      // Pre-filter در SQL — سریع‌تر از اسکن همه
      final rows = await db.rawQuery('''
        SELECT * FROM $table
        WHERE 
          question LIKE '%int %'
          OR question LIKE '%Console%'
          OR question LIKE '%printf%'
          OR question LIKE '%for(%'
          OR question LIKE '%while(%'
          OR question LIKE '%++;%'
          OR question LIKE '%WriteLine%'
        ORDER BY RANDOM()
        LIMIT 150
      ''');

      for (final r in rows) {
        try {
          final q = QuizQuestionLite.fromMap(r);
          // 🎯 فیلتر نهایی با CodeDetector
          final hasCode = CodeDetector.looksLikeCode(q.question) ||
              q.options.any((o) => CodeDetector.looksLikeCode(o));
          if (hasCode) all.add(q);
        } catch (_) {}
      }

      if (all.length >= count * 2) break;
    }

    all.shuffle();
    return all.take(count).toList();
  }
  Future<List<QuizQuestionLite>> getByLesson(
    String table,
    String lessonKey, {
    int count = 10,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery(
      'SELECT * FROM $table WHERE lesson_key = ? '
      'ORDER BY RANDOM() LIMIT ?',
      [lessonKey, count],
    );
    return rows.map((e) => QuizQuestionLite.fromMap(e)).toList();
  }

  Future<List<QuizQuestionLite>> getByTopic(
    String table,
    String lessonKey,
    int topicNumber, {
    int count = 20,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery(
      'SELECT * FROM $table WHERE lesson_key = ? AND topic_number = ? '
      'ORDER BY RANDOM() LIMIT ?',
      [lessonKey, topicNumber, count],
    );
    return rows.map((e) => QuizQuestionLite.fromMap(e)).toList();
  }

  Future<int> countByCategory(String table) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as c FROM $table');
    return (result.first['c'] as int?) ?? 0;
  }

  Future<int> countByLesson(String table, String lessonKey) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as c FROM $table WHERE lesson_key = ?',
      [lessonKey],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  // ==========================================================
  //              کتاب‌ها
  // ==========================================================

  Future<List<QuizLesson>> getLessonsByCategory(String categoryKey) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      tableLessons,
      where: 'category_key = ?',
      whereArgs: [categoryKey],
      orderBy: 'sort_order ASC',
    );
    return rows.map((e) => QuizLesson.fromMap(e)).toList();
  }

  Future<List<QuizLesson>> getAllLessons() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      tableLessons,
      orderBy: 'category_key ASC, sort_order ASC',
    );
    return rows.map((e) => QuizLesson.fromMap(e)).toList();
  }

  // ==========================================================
  //              پودمان‌ها
  // ==========================================================

  Future<List<QuizTopic>> getTopicsByLesson(String lessonKey) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      tableTopics,
      where: 'lesson_key = ?',
      whereArgs: [lessonKey],
      orderBy: 'topic_number ASC',
    );
    return rows.map((e) => QuizTopic.fromMap(e)).toList();
  }

    // ==========================================================
  //              متدهای کارنامه از تاریخچه
  // ==========================================================

  /// ⚡ نقشه‌ی lessonKey → title_fa
  /// ⚡ نقشه‌ی lessonKey → (عنوان، نوع)
  Future<Map<String, LessonMetaLite>> getAllLessonMeta() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(tableLessons);
    final map = <String, LessonMetaLite>{};
    for (final r in rows) {
      map[r['lesson_key'] as String] = LessonMetaLite(
        title: r['title_fa'] as String,
        topicType: r['topic_type'] as String? ?? 'پودمان',
      );
    }
    return map;
  }



  /// ⚡ نقشه‌ی "lessonKey|topicNumber" → topic_title
  Future<Map<String, String>> getAllTopicTitles() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(tableTopics);
    final map = <String, String>{};
    for (final r in rows) {
      final key = '${r['lesson_key']}|${r['topic_number']}';
      map[key] = r['topic_title'] as String;
    }
    return map;
  }

  /// ⚡ پیدا کردن اسم جدول از lessonKey
  Future<String> getTableForLesson(String lessonKey) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      tableLessons,
      where: 'lesson_key = ?',
      whereArgs: [lessonKey],
      limit: 1,
    );
    if (rows.isEmpty) return '';
    final cat = rows.first['category_key'] as String;
    switch (cat) {
      case 'technical':
        return tableTechnical;
      case 'foundation':
        return tableFoundation;
      case 'non_technical':
        return tableNonTechnical;
      case 'general':
        return tableGeneral;
      default:
        return '';
    }
  }

  /// ⚡ خوندن سوالات با یه لیست از ID
  /// ⚡ خوندن سوالات با یه لیست از ID — ترتیب حفظ می‌شه
  Future<List<QuizQuestionLite>> getQuestionsByIds(
    String table,
    List<int> ids,
  ) async {
    if (ids.isEmpty || table.isEmpty) return [];
    final db = await DatabaseHelper.instance.database;
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = await db.rawQuery(
      'SELECT * FROM $table WHERE id IN ($placeholders)',
      ids,
    );
    final map = <int, QuizQuestionLite>{};
    for (final r in rows) {
      final q = QuizQuestionLite.fromMap(r);
      map[q.id] = q;
    }
    final ordered = <QuizQuestionLite>[];
    for (final id in ids) {
      if (map.containsKey(id)) ordered.add(map[id]!);
    }
    return ordered;
  }
    /// ⚡ نقشه‌ی lessonKey → categoryKey
  Future<Map<String, String>> getLessonCategories() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(tableLessons);
    final map = <String, String>{};
    for (final r in rows) {
      map[r['lesson_key'] as String] = r['category_key'] as String;
    }
    return map;
  }
    /// 🎯 همه‌ی سوالات یه پودمان (بدون limit)
  Future<List<QuizQuestionLite>> getTopicQuestions({
    required String table,
    required String lessonKey,
    required int topicNumber,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery(
      'SELECT * FROM $table WHERE lesson_key = ? AND topic_number = ?',
      [lessonKey, topicNumber],
    );
    return rows.map((e) => QuizQuestionLite.fromMap(e)).toList();
  }
}