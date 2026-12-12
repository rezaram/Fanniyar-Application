import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/quiz_exam.dart';
import '../models/quiz_question_lite.dart';
import '../models/exam_attempt.dart';
import '../models/exam_progress.dart';
import '../utils/exam_planner.dart';

class QuizExamDb {
  QuizExamDb._();
  static final QuizExamDb instance = QuizExamDb._();
  static Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'quiz_exam.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (d, _) async {
        await d.execute('''
          CREATE TABLE exams(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            lesson_key TEXT NOT NULL,
            topic_number INTEGER NOT NULL,
            exam_number INTEGER NOT NULL,
            is_review INTEGER DEFAULT 0,
            total_questions INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            UNIQUE(lesson_key, topic_number, exam_number, is_review)
          )
        ''');
        await d.execute('''
          CREATE TABLE exam_questions(
            exam_id INTEGER NOT NULL,
            question_id INTEGER NOT NULL,
            table_name TEXT NOT NULL,
            position INTEGER NOT NULL,
            PRIMARY KEY(exam_id, question_id)
          )
        ''');
        await d.execute('''
          CREATE TABLE question_status(
            lesson_key TEXT NOT NULL,
            topic_number INTEGER NOT NULL,
            question_id INTEGER NOT NULL,
            table_name TEXT NOT NULL,
            status TEXT NOT NULL,
            last_attempt_at TEXT,
            PRIMARY KEY(lesson_key, topic_number, question_id, table_name)
          )
        ''');
        await d.execute('''
          CREATE TABLE exam_in_progress(
            exam_id INTEGER PRIMARY KEY,
            current_index INTEGER NOT NULL,
            user_answers TEXT NOT NULL,
            elapsed_seconds INTEGER DEFAULT 0,
            started_at TEXT NOT NULL
          )
        ''');
        await d.execute('''
          CREATE TABLE exam_attempts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            exam_id INTEGER NOT NULL,
            correct_count INTEGER NOT NULL,
            wrong_count INTEGER NOT NULL,
            unanswered_count INTEGER NOT NULL,
            duration_seconds INTEGER NOT NULL,
            completed_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  ساخت آزمون‌های عادی
  // ═══════════════════════════════════════════════════════════
  Future<void> ensureExamsCreated({
    required String lessonKey,
    required int topicNumber,
    required String tableName,
    required List<QuizQuestionLite> allQuestions,
  }) async {
    final d = await db;
    final existing = await d.query(
      'exams',
      where: 'lesson_key = ? AND topic_number = ? AND is_review = 0',
      whereArgs: [lessonKey, topicNumber],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    final shuffled = List<QuizQuestionLite>.from(allQuestions)..shuffle();
    final chunks = ExamPlanner.splitIntoExams(shuffled.length);

    int position = 0;
    for (int i = 0; i < chunks.length; i++) {
      final size = chunks[i];
      final start = position;
      final end = position + size;
      position = end;

      final examId = await d.insert('exams', {
        'lesson_key': lessonKey,
        'topic_number': topicNumber,
        'exam_number': i + 1,
        'is_review': 0,
        'total_questions': size,
        'created_at': DateTime.now().toIso8601String(),
      });

      final batch = d.batch();
      for (int j = start; j < end; j++) {
        batch.insert('exam_questions', {
          'exam_id': examId,
          'question_id': shuffled[j].id,
          'table_name': tableName,
          'position': j - start,
        });
      }
      await batch.commit(noResult: true);
    }
  }

  // ═══════════════════════════════════════════════════════════
  //  ساخت/بروزرسانی آزمون مرور
  // ═══════════════════════════════════════════════════════════
  Future<void> rebuildReviewExamIfNeeded({
    required String lessonKey,
    required int topicNumber,
    required String tableName,
  }) async {
    final d = await db;

    final reviewExams = await d.query(
      'exams',
      columns: ['id'],
      where: 'lesson_key = ? AND topic_number = ? AND is_review = 1',
      whereArgs: [lessonKey, topicNumber],
    );

    if (reviewExams.isNotEmpty) {
      final reviewIds = reviewExams.map((r) => r['id'] as int).toList();
      final inProgress = await d.query(
        'exam_in_progress',
        where:
            'exam_id IN (${reviewIds.map((_) => "?").join(",")})',
        whereArgs: reviewIds,
      );
      if (inProgress.isNotEmpty) return;
    }

    final wrongs = await getWrongAndUnanswered(
      lessonKey: lessonKey,
      topicNumber: topicNumber,
    );

    // پاک کردن آزمون مرور قبلی
    for (final r in reviewExams) {
      final id = r['id'] as int;
      await d.delete('exam_questions', where: 'exam_id = ?', whereArgs: [id]);
      await d.delete('exam_attempts', where: 'exam_id = ?', whereArgs: [id]);
      await d.delete('exam_in_progress', where: 'exam_id = ?', whereArgs: [id]);
      await d.delete('exams', where: 'id = ?', whereArgs: [id]);
    }

    if (wrongs.isEmpty) return;

    final ids = wrongs.map((r) => r['question_id'] as int).toList()..shuffle();
    final chunks = ExamPlanner.splitIntoExams(ids.length);

    int position = 0;
    for (int i = 0; i < chunks.length; i++) {
      final size = chunks[i];
      final start = position;
      final end = position + size;
      position = end;

      final examId = await d.insert('exams', {
        'lesson_key': lessonKey,
        'topic_number': topicNumber,
        'exam_number': i + 1,
        'is_review': 1,
        'total_questions': size,
        'created_at': DateTime.now().toIso8601String(),
      });

      final batch = d.batch();
      for (int j = start; j < end; j++) {
        batch.insert('exam_questions', {
          'exam_id': examId,
          'question_id': ids[j],
          'table_name': tableName,
          'position': j - start,
        });
      }
      await batch.commit(noResult: true);
    }
  }

  // ═══════════════════════════════════════════════════════════
  //  لود آزمون‌ها
  // ═══════════════════════════════════════════════════════════
  Future<List<QuizExam>> getExams({
    required String lessonKey,
    required int topicNumber,
  }) async {
    final d = await db;
    final rows = await d.query(
      'exams',
      where: 'lesson_key = ? AND topic_number = ?',
      whereArgs: [lessonKey, topicNumber],
      orderBy: 'is_review ASC, exam_number ASC',
    );
    return rows.map(QuizExam.fromMap).toList();
  }

  Future<List<int>> getExamQuestionIds(int examId) async {
    final d = await db;
    final rows = await d.query(
      'exam_questions',
      where: 'exam_id = ?',
      whereArgs: [examId],
      orderBy: 'position ASC',
    );
    return rows.map((r) => r['question_id'] as int).toList();
  }

  Future<String> getExamTableName(int examId) async {
    final d = await db;
    final rows = await d.query(
      'exam_questions',
      columns: ['table_name'],
      where: 'exam_id = ?',
      whereArgs: [examId],
      limit: 1,
    );
    if (rows.isEmpty) return '';
    return rows.first['table_name'] as String;
  }

  // ═══════════════════════════════════════════════════════════
  //  ذخیره‌ی وسط آزمون
  // ═══════════════════════════════════════════════════════════
  Future<void> saveProgress({
    required int examId,
    required int currentIndex,
    required Map<int, int> userAnswers,
    required int elapsedSeconds,
  }) async {
    final d = await db;
    final answersJson = jsonEncode(
      userAnswers.map((k, v) => MapEntry(k.toString(), v)),
    );
    await d.insert(
      'exam_in_progress',
      {
        'exam_id': examId,
        'current_index': currentIndex,
        'user_answers': answersJson,
        'elapsed_seconds': elapsedSeconds,
        'started_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<ExamProgress?> getProgress(int examId) async {
    final d = await db;
    final rows = await d.query(
      'exam_in_progress',
      where: 'exam_id = ?',
      whereArgs: [examId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ExamProgress.fromMap(rows.first);
  }

  Future<void> clearProgress(int examId) async {
    final d = await db;
    await d.delete(
      'exam_in_progress',
      where: 'exam_id = ?',
      whereArgs: [examId],
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  اتمام آزمون
  // ═══════════════════════════════════════════════════════════
  Future<void> completeExam({
    required int examId,
    required String lessonKey,
    required int topicNumber,
    required String tableName,
    required List<QuizQuestionLite> questions,
    required Map<int, int> userAnswers,
    required int durationSeconds,
  }) async {
    final d = await db;
    int correct = 0;
    int wrong = 0;
    int unanswered = 0;

    final batch = d.batch();

    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      final ans = userAnswers[i];

      String status;
      if (ans == null) {
        status = 'unanswered';
        unanswered++;
      } else if (q.isCorrect(ans)) {
        status = 'correct';
        correct++;
      } else {
        status = 'wrong';
        wrong++;
      }

      batch.insert(
        'question_status',
        {
          'lesson_key': lessonKey,
          'topic_number': topicNumber,
          'question_id': q.id,
          'table_name': tableName,
          'status': status,
          'last_attempt_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    batch.insert('exam_attempts', {
      'exam_id': examId,
      'correct_count': correct,
      'wrong_count': wrong,
      'unanswered_count': unanswered,
      'duration_seconds': durationSeconds,
      'completed_at': DateTime.now().toIso8601String(),
    });

    batch.delete('exam_in_progress', where: 'exam_id = ?', whereArgs: [examId]);

    await batch.commit(noResult: true);
  }

  // ═══════════════════════════════════════════════════════════
  //  سوالات غلط و نزده
  // ═══════════════════════════════════════════════════════════
  Future<List<Map<String, dynamic>>> getWrongAndUnanswered({
    required String lessonKey,
    required int topicNumber,
  }) async {
    final d = await db;
    return d.query(
      'question_status',
      where: 'lesson_key = ? AND topic_number = ? AND status IN (?, ?)',
      whereArgs: [lessonKey, topicNumber, 'wrong', 'unanswered'],
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  آمار
  // ═══════════════════════════════════════════════════════════
  Future<Map<String, int>> getStats({
    required String lessonKey,
    required int topicNumber,
    required int totalQuestions,
  }) async {
    final d = await db;

    Future<int> count(String status) async {
      final r = await d.rawQuery(
        'SELECT COUNT(*) as c FROM question_status WHERE lesson_key = ? AND topic_number = ? AND status = ?',
        [lessonKey, topicNumber, status],
      );
      return (r.first['c'] as int?) ?? 0;
    }

    final correct = await count('correct');
    final wrong = await count('wrong');
    final unanswered = await count('unanswered');
    final seen = correct + wrong + unanswered;

    return {
      'total': totalQuestions,
      'seen': seen,
      'correct': correct,
      'wrong': wrong,
      'unanswered': unanswered,
      'review': wrong + unanswered,
      'unseen': totalQuestions - seen,
    };
  }

  Future<ExamAttempt?> getLastAttempt(int examId) async {
    final d = await db;
    final rows = await d.query(
      'exam_attempts',
      where: 'exam_id = ?',
      whereArgs: [examId],
      orderBy: 'completed_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ExamAttempt.fromMap(rows.first);
  }

  // ═══════════════════════════════════════════════════════════
  //  ریست
  // ═══════════════════════════════════════════════════════════
  Future<void> resetTopic({
    required String lessonKey,
    required int topicNumber,
  }) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.delete(
        'question_status',
        where: 'lesson_key = ? AND topic_number = ?',
        whereArgs: [lessonKey, topicNumber],
      );

      final exams = await txn.query(
        'exams',
        columns: ['id'],
        where: 'lesson_key = ? AND topic_number = ?',
        whereArgs: [lessonKey, topicNumber],
      );
      for (final e in exams) {
        final id = e['id'] as int;
        await txn
            .delete('exam_questions', where: 'exam_id = ?', whereArgs: [id]);
        await txn
            .delete('exam_attempts', where: 'exam_id = ?', whereArgs: [id]);
        await txn
            .delete('exam_in_progress', where: 'exam_id = ?', whereArgs: [id]);
      }
      await txn.delete(
        'exams',
        where: 'lesson_key = ? AND topic_number = ?',
        whereArgs: [lessonKey, topicNumber],
      );
    });
  }
}