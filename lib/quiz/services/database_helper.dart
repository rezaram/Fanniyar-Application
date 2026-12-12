import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// ⚡ مدیریت دیتابیس سوالات
/// فایل از assets کپی می‌شه و توی حافظه‌ی گوشی ذخیره می‌شه
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  static Database? _database;
  static const String _dbName = 'content.db';

  /// ⚡ گرفتن دیتابیس (lazy loading)
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// ⚡ مقداردهی اولیه
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    // ⚡ اگه قبلاً کپی نشده، کپی کن
    if (!await _exists(path)) {
      await _copyFromAssets(path);
    }

    return await openDatabase(
      path,
      readOnly: true, // ⚡ فقط خواندنی — سوالات دست نمی‌خورن
    );
  }

  /// ⚡ چک کن فایل وجود داره
  Future<bool> _exists(String path) async {
    return await File(path).exists();
  }

  /// ⚡ کپی از assets به حافظه‌ی گوشی
  Future<void> _copyFromAssets(String targetPath) async {
    try {
      // ⚡ پوشه‌ی مقصد رو بساز
      await Directory(dirname(targetPath)).create(recursive: true);

      // ⚡ بارگذاری از assets
      final data = await rootBundle.load('assets/db/$_dbName');
      final bytes = data.buffer.asUint8List();

      // ⚡ نوشتن توی فایل
      await File(targetPath).writeAsBytes(bytes, flush: true);

      print('✅ Database copied: ${bytes.length} bytes');
    } catch (e) {
      print('❌ Error copying database: $e');
      rethrow;
    }
  }

  /// ⚡ بستن دیتابیس (برای debug)
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}