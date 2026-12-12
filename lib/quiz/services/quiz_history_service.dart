import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quiz_result.dart';

/// ⚡ ذخیره و خوندن تاریخچه‌ی آزمون‌ها
class QuizHistoryService {
  static const String _key = 'quiz_history';
  static const int _maxResults = 5000; // ⚡ عملاً بدون محدودیت

  /// ⚡ ذخیره‌ی نتیجه
  static Future<void> save(QuizResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await load();

    // ⚡ جدیدترین اول
    list.insert(0, result);

    // ⚡ فقط ۵۰۰۰ تای آخر (عملاً همه)
    if (list.length > _maxResults) {
      list.removeRange(_maxResults, list.length);
    }

    final jsonList = list.map((e) => e.toJson()).toList();
    await prefs.setString(_key, jsonEncode(jsonList));
  }

  /// ⚡ خوندن همه‌ی نتایج
  static Future<List<QuizResult>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_key) ?? '[]';
    try {
      final list = jsonDecode(str) as List;
      return list
          .map((e) => QuizResult.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('❌ Error loading quiz history: $e');
      return [];
    }
  }

  /// ⚡ پاک کردن همه
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  /// ⚡ جایگزینی کل لیست (برای حذف تکی و بازگردانی)
  static Future<void> replaceAll(List<QuizResult> results) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = results.map((e) => e.toJson()).toList();
    await prefs.setString(_key, jsonEncode(jsonList));
  }

  /// ⚡ آمار کلی
  static Future<Map<String, dynamic>> getStats() async {
    final list = await load();
    if (list.isEmpty) {
      return {
        'totalQuizzes': 0,
        'totalQuestions': 0,
        'totalCorrect': 0,
        'averagePercent': 0.0,
      };
    }

    int totalQuestions = 0;
    int totalCorrect = 0;

    for (final r in list) {
      totalQuestions += r.totalQuestions;
      totalCorrect += r.correctCount;
    }

    final avg = totalQuestions == 0
        ? 0.0
        : (totalCorrect / totalQuestions) * 100;

    return {
      'totalQuizzes': list.length,
      'totalQuestions': totalQuestions,
      'totalCorrect': totalCorrect,
      'averagePercent': avg,
    };
  }
}