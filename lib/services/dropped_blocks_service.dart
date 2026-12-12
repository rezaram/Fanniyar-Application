import 'package:shared_preferences/shared_preferences.dart';

class DroppedBlocksService {
  static const String _key = 'droppedBlocks';

  static Future<Set<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list.toSet();
  }

  static Future<void> save(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, ids.toList());
  }

  static Future<void> addAll(List<String> ids) async {
    final existing = await load();
    existing.addAll(ids);
    await save(existing);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}