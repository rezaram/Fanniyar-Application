import 'package:flutter/foundation.dart';

/// نوتیفایر برای اطلاعات کاربر
/// وقتی AccountScreen اطلاعات رو آپدیت می‌کنه،
/// HomeScreen خودکار مطلع میشه
class UserDataNotifier {
  static final ValueNotifier<String> name = ValueNotifier<String>('');
  static final ValueNotifier<String> field = ValueNotifier<String>('');
  static final ValueNotifier<String> grade = ValueNotifier<String>('');
}