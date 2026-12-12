import 'package:shared_preferences/shared_preferences.dart';
import 'study_service.dart';   // ← اضافه کن

class DoneBlocksService {
  static const String _key = 'doneBlocks';

  static Future<Set<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list.toSet();
  }

  static Future<void> save(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, ids.toList());
  }

  static Future<void> toggle(String id, bool done) async {
    final ids = await load();
    if (done) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    await save(ids);
  }

  // ⚡ حالا داده‌ی مطالعه‌ی خودکار رو هم پاک می‌کنه
static Future<void> clear() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_key);              // doneBlocks
  await StudyService.clearBlockData();   // blockStudyData
  await prefs.remove('catchupData');
  await prefs.remove('droppedBlocks');
  await prefs.remove('skippedBlocks');   // ⚡ کلید قدیمی (احتیاط)
  await prefs.remove('skippedItems');    // ⚡ کلید جدید (بایگانی فعلی)
}
}

String makeBlockId({
  required DateTime date,
  required String? unitId,
  required String kind,
  int partNumber = 0,
}) {
  final d =
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  return '$d|${unitId ?? "_"}|$kind|$partNumber';
}