import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../schedule/models/skipped_item.dart';

class SkippedBlocksService {
  static const String _key = 'skippedItems';

  static Future<List<SkippedItem>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_key) ?? '[]';
    try {
      final list = jsonDecode(str) as List;
      return list
          .map((e) => SkippedItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<Set<String>> loadIds() async {
    final items = await loadAll();
    return items.map((e) => e.blockId).toSet();
  }

  static Future<void> saveAll(List<SkippedItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = items.map((e) => e.toJson()).toList();
    await prefs.setString(_key, jsonEncode(raw));
  }

  static Future<void> add(SkippedItem item) async {
    final existing = await loadAll();
    existing.add(item);
    await saveAll(existing);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}