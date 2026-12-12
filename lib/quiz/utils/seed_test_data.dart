import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/quiz_result.dart';

/// ⚡ برای تست — تزریق سوالات خاص به تاریخچه
class SeedTestData {
  // ==========================================================
  //      تزریق سوالات دلخواه (برای تست)
  // ==========================================================
  static Future<void> injectCustom({
    required List<int> ids,
    required String table,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final results = <QuizResult>[];

    for (int i = 0; i < ids.length; i++) {
      results.add(QuizResult(
        id: 'test_${ids[i]}_$i',
        date: DateTime.now().subtract(Duration(seconds: i)),
        totalQuestions: 1,
        correctCount: 0,
        wrongCount: 1,
        unansweredCount: 0,
        rawScore: -0.33,
        durationSeconds: 30,
        mode: 'topic',
        lessonKey: null,
        topicNumber: null,
        wrongQuestionIds: [ids[i]],
        tableName: table,
        questionIds: [ids[i]],
        userAnswers: const {},
      ));
    }

    await prefs.setString(
      'quiz_history',
      jsonEncode(results.map((e) => e.toJson()).toList()),
    );
  }

  // ==========================================================
  //      ۶۰ آزمون تستی تصادفی (برای تست نمودار)
  // ==========================================================
  static Future<void> inject60() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final results = <QuizResult>[];

    // درصدهای مختلف
    final percentages = [
      35, 42, 38, 55, 48, 62, 70, 58, 75, 82,
      45, 52, 68, 71, 65, 80, 72, 68, 85, 78,
      50, 60, 72, 68, 75, 82, 78, 85, 88, 80,
      55, 65, 70, 75, 80, 85, 82, 88, 90, 85,
      45, 55, 60, 68, 72, 78, 75, 80, 85, 82,
      58, 65, 72, 78, 82, 85, 88, 90, 87, 92,
    ];

    for (int i = 0; i < percentages.length; i++) {
      final pct = percentages[i];
      final total = 10;
      final correct = (total * pct / 100).round();
      final wrong = total - correct;

      final date = now.subtract(Duration(days: (60 - i) * 2));

      results.add(QuizResult(
        id: 'test60_$i',
        date: date,
        totalQuestions: total,
        correctCount: correct,
        wrongCount: wrong,
        unansweredCount: 0,
        rawScore: correct - (wrong / 3.0),
        durationSeconds: 60 + (i * 5),
        mode: 'topic',
        lessonKey: 'math1',
        topicNumber: 1,
        wrongQuestionIds: List.generate(wrong, (j) => 10000 + i * 100 + j),
        tableName: 'tests_foundation',
        questionIds: List.generate(total, (j) => 10000 + i * 100 + j),
        userAnswers: const {},
      ));
    }

    await prefs.setString(
      'quiz_history',
      jsonEncode(results.reversed.map((e) => e.toJson()).toList()),
    );
  }

  // ==========================================================
  //        پاک کردن تاریخچه (بازگشت به حالت عادی)
  // ==========================================================
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('quiz_history');
  }
}