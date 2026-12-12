import 'dart:convert';
import 'package:crypto/crypto.dart';

class PasswordService {
  /// 🆕 هش کردن رمز
  static String hash(String password) {
    const salt = 'fanni_yar_2025_salt_v1';
    final bytes = utf8.encode(salt + password);
    return sha256.convert(bytes).toString();
  }

  /// ⚡ چک کردن رمز با مهاجرت خودکار
  static Future<bool> verify({
    required String inputPassword,
    required String storedValue,
    required Future<void> Function(String hashed) onMigrate,
  }) async {
    // اگه storedValue یه hash 64 کاراکتری hex باشه → hash شده
    if (storedValue.length == 64 && _isHex(storedValue)) {
      return hash(inputPassword) == storedValue;
    }

    // وگرنه → plain text (نسخه‌ی قدیمی)
    if (inputPassword == storedValue) {
      await onMigrate(hash(inputPassword));
      return true;
    }

    return false;
  }

  static bool _isHex(String s) {
    return RegExp(r'^[0-9a-f]+$').hasMatch(s);
  }
}