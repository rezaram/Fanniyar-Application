import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../study_notifier.dart';   // ← اضافه کن

class StudyService {
  static const String _blockKey = 'blockStudyData';

  static Future<void> logFromBlock({
    required String blockId,
    required int minutes,
  }) async {
    if (minutes <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_blockKey) ?? '{}';
    final Map<String, dynamic> data = jsonDecode(str);
    data[blockId] = minutes;
    await prefs.setString(_blockKey, jsonEncode(data));
    StudyNotifier.bump();   // ← اضافه کن
  }

  static Future<void> removeFromBlock(String blockId) async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_blockKey) ?? '{}';
    final Map<String, dynamic> data = jsonDecode(str);
    if (data.remove(blockId) == null) return;
    await prefs.setString(_blockKey, jsonEncode(data));
    StudyNotifier.bump();   // ← اضافه کن
  }

  static Future<Map<String, int>> loadBlockData() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_blockKey) ?? '{}';
    final Map<String, dynamic> data = jsonDecode(str);
    return data.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  static Future<void> clearBlockData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_blockKey);
    StudyNotifier.bump();   // ← اضافه کن
  }
}