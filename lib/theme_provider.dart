import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider {
  /// حالت شب/روز
  static final ValueNotifier<bool> isDarkMode = ValueNotifier<bool>(false);

  /// شناسه‌ی تم انتخاب شده
  /// مقادیر: 'blue', 'purple', 'green', 'orange', 'pink'
  static final ValueNotifier<String> themeId = ValueNotifier<String>('blue');

  /// خوندن تنظیمات از SharedPreferences
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    isDarkMode.value = prefs.getBool('darkMode') ?? false;
    themeId.value = prefs.getString('themeId') ?? 'blue';
  }

  /// تغییر حالت شب/روز
  static Future<void> setDarkMode(bool value) async {
    isDarkMode.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', value);
  }

  /// تغییر تم
  static Future<void> setTheme(String id) async {
    themeId.value = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('themeId', id);
  }
}