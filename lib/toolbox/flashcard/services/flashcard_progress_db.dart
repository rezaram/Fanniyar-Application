import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 💾 ذخیره‌ی پیشرفت کاربر
/// 🔑 کلید = "category|cardId" (مثلاً "technical|5")
class FlashcardProgressDb {
  FlashcardProgressDb._();
  static final FlashcardProgressDb instance = FlashcardProgressDb._();
  static Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'flashcards_progress.db');
    return openDatabase(
      path,
      version: 2,   // ← از ۱ به ۲ (schema عوض شد)
      onCreate: (d, _) async {
        await _createTable(d);
      },
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) {
          // ریست کامل — چون ساختار عوض شده
          await d.execute('DROP TABLE IF EXISTS progress');
          await _createTable(d);
        }
      },
    );
  }

  Future<void> _createTable(Database d) async {
    await d.execute('''
      CREATE TABLE progress(
        card_key TEXT PRIMARY KEY,
        category TEXT NOT NULL,
        card_id INTEGER NOT NULL,
        status TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await d.execute('CREATE INDEX idx_status ON progress(status)');
  }

  String _key(String category, int cardId) => '$category|$cardId';

  // ═══════════════════════════════════════════
  //  ✅ کارت‌های mastered
  // ═══════════════════════════════════════════
  Future<Set<String>> getMasteredKeys() async {
    final d = await db;
    final rows = await d.query('progress',
        where: 'status = ?', whereArgs: ['mastered']);
    return rows.map((r) => r['card_key'] as String).toSet();
  }
    /// 🔑 همه‌ی کلیدهای موجود در DB (هر وضعیتی)
  Future<Set<String>> getAllKeys() async {
    final d = await db;
    final rows = await d.query('progress', columns: ['card_key']);
    return rows.map((r) => r['card_key'] as String).toSet();
  }
  // ═══════════════════════════════════════════
  //  ❌ کارت‌های unknown (برای دفترچه غلط‌ها)
  // ═══════════════════════════════════════════
  Future<List<({String category, int cardId})>> getUnknownPairs({
    int limit = 200,
  }) async {
    final d = await db;
    final rows = await d.query(
      'progress',
      where: 'status = ?',
      whereArgs: ['unknown'],
      orderBy: 'updated_at ASC',
      limit: limit,
    );
    return rows
        .map((r) => (
              category: r['category'] as String,
              cardId: r['card_id'] as int,
            ))
        .toList();
  }

  // ═══════════════════════════════════════════
  //  🔁 کارت‌های مرور (unknown + reviewed)
  // ═══════════════════════════════════════════
  Future<List<({String category, int cardId})>> getReviewPairs({
    int limit = 50,
  }) async {
    final d = await db;
    final rows = await d.query(
      'progress',
      where: 'status IN (?, ?)',
      whereArgs: ['unknown', 'reviewed'],
      orderBy: 'updated_at ASC',
      limit: limit,
    );
    return rows
        .map((r) => (
              category: r['category'] as String,
              cardId: r['card_id'] as int,
            ))
        .toList();
  }

  // ═══════════════════════════════════════════
  //  📊 شمارش
  // ═══════════════════════════════════════════
  Future<int> countByStatus(String status) async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COUNT(*) as c FROM progress WHERE status = ?', [status]);
    return (r.first['c'] as int?) ?? 0;
  }

  Future<int> countReview() async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COUNT(*) as c FROM progress WHERE status IN (?, ?)',
        ['unknown', 'reviewed']);
    return (r.first['c'] as int?) ?? 0;
  }

  // ═══════════════════════════════════════════
  //  📝 mark methods
  // ═══════════════════════════════════════════
  Future<void> markMastered(int cardId, String category) async {
    await _mark(cardId, category, 'mastered');
  }

  Future<void> markUnknown(int cardId, String category) async {
    await _mark(cardId, category, 'unknown');
  }

  Future<void> markReviewed(int cardId, String category) async {
    await _mark(cardId, category, 'reviewed');
  }

  Future<void> _mark(int cardId, String category, String status) async {
    final d = await db;
    await d.insert(
      'progress',
      {
        'card_key': _key(category, cardId),
        'category': category,
        'card_id': cardId,
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ═══════════════════════════════════════════
  //  🔄 ریست
  // ═══════════════════════════════════════════
  Future<void> reset() async {
    final d = await db;
    await d.delete('progress');
  }
}