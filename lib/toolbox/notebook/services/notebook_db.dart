import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/notebook.dart';
import '../models/note.dart';

class NotebookDb {
  NotebookDb._();
  static final NotebookDb instance = NotebookDb._();
  static Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'notebook.db');
    return openDatabase(
      path,
      version: 2,   // 🆕 از ۱ به ۲ — پاک کردن یادداشت‌ها
      onCreate: (d, _) async {
        await d.execute('''
          CREATE TABLE notebooks(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            emoji TEXT NOT NULL,
            colorValue INTEGER NOT NULL,
            isDefault INTEGER DEFAULT 0,
            sortOrder INTEGER DEFAULT 0,
            createdAt TEXT NOT NULL
          )
        ''');
        await d.execute('''
          CREATE TABLE notes(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            notebookId INTEGER NOT NULL,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            isPinned INTEGER DEFAULT 0,
            createdAt TEXT NOT NULL,
            updatedAt TEXT NOT NULL
          )
        ''');
        // ✅ دفترچه‌های پیش‌فرض ساخته می‌شن (بدون یادداشت)
        await _seedDefaults(d);
      },
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) {
          // 🗑️ فقط یادداشت‌ها پاک می‌شن — دفترچه‌ها می‌مونن
          await d.delete('notes');

          // اطمینان از وجود دفترچه‌های پیش‌فرض
          final existing = await d.query('notebooks');
          if (existing.isEmpty) {
            await _seedDefaults(d);
          }
        }
      },
    );
  }

  Future<void> _seedDefaults(Database d) async {
    final defaults = [
      Notebook(
        name: 'درس‌ها',
        emoji: '📚',
        colorValue: 0xFF3B82F6,
        isDefault: true,
        sortOrder: 0,
      ),
      Notebook(
        name: 'خلاصه‌ها',
        emoji: '📝',
        colorValue: 0xFF10B981,
        isDefault: true,
        sortOrder: 1,
      ),
      Notebook(
        name: 'غلط‌ها',
        emoji: '❌',
        colorValue: 0xFFEF4444,
        isDefault: true,
        sortOrder: 2,
      ),
    ];
    for (final n in defaults) {
      await d.insert('notebooks', n.toMap());
    }
  }

  // ═══ دفترچه‌ها ═══
  Future<List<Notebook>> getNotebooks() async {
    final d = await db;
    final rows = await d.query('notebooks', orderBy: 'sortOrder ASC, id ASC');
    return rows.map(Notebook.fromMap).toList();
  }

  Future<int> addNotebook(Notebook n) async {
    final d = await db;
    return d.insert('notebooks', n.toMap());
  }

  Future<void> updateNotebookOrder(List<int> ids) async {
    final d = await db;
    final batch = d.batch();
    for (var i = 0; i < ids.length; i++) {
      batch.update('notebooks', {'sortOrder': i},
          where: 'id = ?', whereArgs: [ids[i]]);
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateNotebook(Notebook n) async {
    final d = await db;
    await d.update('notebooks', n.toMap(),
        where: 'id = ?', whereArgs: [n.id]);
  }

  Future<void> deleteNotebook(int id) async {
    final d = await db;
    await d.delete('notes', where: 'notebookId = ?', whereArgs: [id]);
    await d.delete('notebooks', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countNotes(int notebookId) async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COUNT(*) as c FROM notes WHERE notebookId = ?',
        [notebookId]);
    return (r.first['c'] as int?) ?? 0;
  }

  // ═══ یادداشت‌ها ═══
  Future<List<Note>> getNotes(int notebookId, {String? query}) async {
    final d = await db;
    final where = StringBuffer('notebookId = ?');
    final args = <dynamic>[notebookId];
    if (query != null && query.trim().isNotEmpty) {
      where.write(' AND (title LIKE ? OR content LIKE ?)');
      args.add('%$query%');
      args.add('%$query%');
    }
    final rows = await d.query(
      'notes',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'isPinned DESC, updatedAt DESC',
    );
    return rows.map(Note.fromMap).toList();
  }

  Future<int> addNote(Note n) async {
    final d = await db;
    return d.insert('notes', n.toMap());
  }

  Future<void> updateNote(Note n) async {
    final d = await db;
    await d.update('notes', n.copyWith(updatedAt: DateTime.now()).toMap(),
        where: 'id = ?', whereArgs: [n.id]);
  }

  Future<void> deleteNote(int id) async {
    final d = await db;
    await d.delete('notes', where: 'id = ?', whereArgs: [id]);
  }
}