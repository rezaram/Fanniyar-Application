import 'package:flutter/foundation.dart';

class StudyNotifier {
  /// هر بار که داده‌ی مطالعه تغییر می‌کنه (تیک، دستی، ریست) این عدد زیاد میشه
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static void bump() {
    revision.value++;
  }
}