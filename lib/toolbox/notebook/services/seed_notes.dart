import 'package:shared_preferences/shared_preferences.dart';

/// 📝 seed غیرفعال شد — کاربر خودش یادداشت می‌سازه
class SeedNotes {
  SeedNotes._();

  static Future<void> injectOnce() async {
    // 🚫 هیچ seed ای اضافه نمی‌شه
    return;
  }
}