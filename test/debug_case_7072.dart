// test/debug_case_7072.dart
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:study_app/quiz/utils/latex_processor.dart';

// ⚡ تابع کمکی — بیرون از main
void _printDebug(int id, String table, ProcessedLatex r) {
  print('');
  print('═══════════════════════════════════════════════════════');
  print('ID: $id @ $table  |  Route: ${r.route.name}  |  Healthy: ${r.isHealthy}');
  print('═══════════════════════════════════════════════════════');
  for (var i = 0; i < r.segments.length; i++) {
    final seg = r.segments[i];
    final c = seg.content.length > 180
        ? '${seg.content.substring(0, 180)}...'
        : seg.content;
    print('  [$i] ${seg.type.name}: "$c"');
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('Debug ALL fallback cases from DB', () async {
    final absPath = File('assets/db/content.db').absolute.path;
    final db = await databaseFactory.openDatabase(absPath);

    final ids = [512, 5982, 6040, 6162, 6249, 6695, 7022, 7237,
                 7970, 8017, 8245, 8922, 9112, 9468, 9549,
                 5022, 7553, 7838, 9212, 10062, 11290];

    const table = 'tests_foundation';

    for (final id in ids) {
      final rows = await db.query(
        table,
        where: 'id = ?',
        whereArgs: [id],
      );

      if (rows.isEmpty) {
        // شاید توی technical باشه
        final rowsT = await db.query('tests_technical',
            where: 'id = ?', whereArgs: [id]);
        if (rowsT.isEmpty) continue;

        for (final row in rowsT) {
          final text = (row['question'] as String?) ?? '';
          if (text.trim().isEmpty) continue;
          final r = LatexProcessor.process(text);
          _printDebug(id, 'tests_technical', r);
        }
        continue;
      }

      final row = rows.first;
      final text = (row['question'] as String?) ?? '';
      if (text.trim().isEmpty) continue;

      final r = LatexProcessor.process(text);
      _printDebug(id, table, r);
    }

    await db.close();
  });
}