// test/db_full_scan_test.dart
//
// اسکن کامل دیتابیس — همه‌ی سوالات
// اجرا: flutter test test/db_full_scan_test.dart

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:study_app/quiz/utils/latex_processor.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('Full DB scan', () async {
    const dbPath = 'assets/db/content.db';

    if (!File(dbPath).existsSync()) {
      fail('DB not found at $dbPath');
    }

    // مسیر absolute — تا sqflite فایل واقعی رو باز کنه
    final absolutePath = File(dbPath).absolute.path;
    final db = await databaseFactory.openDatabase(absolutePath);

    const tables = [
      'tests_technical',
      'tests_foundation',
      'tests_non_technical',
      'tests_general',
    ];

    // ─── آمار کلی ────────────────────────────────
    int totalTexts = 0;
    int healthyCount = 0;
    int simpleCount = 0;
    int katexCount = 0;
    int fallbackCount = 0;
    int formatIssuesCount = 0;

    // ─── نمونه‌های مشکل‌دار (برای گزارش) ────────
    final fallbackSamples = <_Sample>[];
    final formatIssueSamples = <_Sample>[];

    // ─── شمارش مشکلات خاص ───────────────────────
    int issueDollarInMath = 0;      // $ داخل segment ریاضی
    int issueEmptyText = 0;         // \text{} خالی
    int issueUnbalancedEnv = 0;     // \begin/\end نامتوازن
    int issueTripleDollar = 0;      // $$$

    final sw = Stopwatch()..start();

    for (final table in tables) {
      final rows = await db.rawQuery(
        'SELECT id, question, option_1, option_2, option_3, option_4, '
        'answer_text FROM $table',
      );

      for (final row in rows) {
        final id = row['id'] as int? ?? 0;

        // متن‌هایی که باید بررسی بشن
        final texts = <String>[
          (row['question'] as String?) ?? '',
          (row['option_1'] as String?) ?? '',
          (row['option_2'] as String?) ?? '',
          (row['option_3'] as String?) ?? '',
          (row['option_4'] as String?) ?? '',
          (row['answer_text'] as String?) ?? '',
        ].where((t) => t.trim().isNotEmpty).toList();

        for (final text in texts) {
          totalTexts++;

          final processed = LatexProcessor.process(text);

          if (processed.isHealthy) healthyCount++;

          switch (processed.route) {
            case RenderRoute.simple:
              simpleCount++;
              break;
            case RenderRoute.katex:
              katexCount++;
              break;
            case RenderRoute.fallback:
              fallbackCount++;
              if (fallbackSamples.length < 15) {
                fallbackSamples.add(_Sample(id, table, text));
              }
              break;
          }

          // ─── بررسی‌های اضافی (کیفیت واقعی) ───
          final issues = _findFormatIssues(processed);
          if (issues.isNotEmpty) {
            formatIssuesCount++;
            for (final iss in issues) {
              switch (iss) {
                case 'dollar_in_math':
                  issueDollarInMath++;
                  break;
                case 'empty_text':
                  issueEmptyText++;
                  break;
                case 'unbalanced_env':
                  issueUnbalancedEnv++;
                  break;
                case 'triple_dollar':
                  issueTripleDollar++;
                  break;
              }
            }
            if (formatIssueSamples.length < 15) {
              formatIssueSamples.add(_Sample(id, table, text, issues: issues, segments: processed.segments));
            }
          }
        }
      }
    }

    await db.close();
    sw.stop();

    // ─── گزارش ───────────────────────────────────
    print('');
    print('═' * 70);
    print('📊 گزارش کامل اسکن دیتابیس');
    print('═' * 70);
    print('⏱  زمان اسکن: ${sw.elapsed.inSeconds} ثانیه');
    print('');
    print('کل متن‌های پردازش‌شده:  $totalTexts');
    print('─' * 70);
    print('✅ Healthy:              $healthyCount  (${_pct(healthyCount, totalTexts)})');
    print('⚡ Simple (native):      $simpleCount  (${_pct(simpleCount, totalTexts)})');
    print('🌐 KaTeX (WebView):      $katexCount  (${_pct(katexCount, totalTexts)})');
    print('⚠️  Fallback (plain):    $fallbackCount  (${_pct(fallbackCount, totalTexts)})');
    print('─' * 70);
    print('❌ Format Issues:        $formatIssuesCount  (${_pct(formatIssuesCount, totalTexts)})');
    print('   • \$ در math:           $issueDollarInMath');
    print('   • \\text{} خالی:       $issueEmptyText');
    print('   • env نامتوازن:        $issueUnbalancedEnv');
    print('   • \$\$\$ سه‌گانه:        $issueTripleDollar');
    print('═' * 70);
    print('');

    // ─── نمونه‌های Fallback ──────────────────────
    if (fallbackSamples.isNotEmpty) {
      print('━━━ نمونه‌های Fallback (اولین ${fallbackSamples.length}) ━━━');
      for (final s in fallbackSamples) {
        print('  [${s.id} @ ${s.table}]');
        print('    ${_truncate(s.text, 120)}');
      }
      print('');
    }

    // ─── نمونه‌های Format Issue ─────────────────
    if (formatIssueSamples.isNotEmpty) {
      print('━━━ نمونه‌های Format Issue (اولین ${formatIssueSamples.length}) ━━━');
      for (final s in formatIssueSamples) {
        print('  [${s.id} @ ${s.table}]  issues: ${s.issues?.join(", ")}');
        print('    متن اصلی: ${_truncate(s.text, 100)}');
        if (s.segments != null) {
          for (final seg in s.segments!.take(4)) {
            final preview = _truncate(seg.content, 90);
            print('      [${seg.type.name}] "$preview"');
          }
        }
        print('');
      }
    }

    // ─── نتیجه‌ی نهایی ──────────────────────────
    final validCoverage = (simpleCount + katexCount) / totalTexts * 100;
    print('═' * 70);
    if (validCoverage >= 95 && formatIssuesCount < totalTexts * 0.02) {
      print('✅ آماده‌ی اتصال به smart_text');
    } else {
      print('❌ نیاز به بهبود — '
          'پوشش: ${validCoverage.toStringAsFixed(1)}%, '
          'Format Issues: ${_pct(formatIssuesCount, totalTexts)}');
    }
    print('═' * 70);
  }, timeout: const Timeout(Duration(minutes: 10)));
}

// ═══════════════════════════════════════════════════════════
//   Helpers
// ═══════════════════════════════════════════════════════════

String _pct(int part, int total) {
  if (total == 0) return '0.0%';
  return '${(part / total * 100).toStringAsFixed(2)}%';
}

String _truncate(String s, [int n = 100]) {
  final cleaned = s.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ');
  return cleaned.length > n ? '${cleaned.substring(0, n)}...' : cleaned;
}

/// بررسی‌های اضافی که `isHealthy` نمی‌بینه
List<String> _findFormatIssues(ProcessedLatex p) {
  final issues = <String>[];

  for (final seg in p.segments) {
    if (!seg.isMath) continue;

    final c = seg.content;

    // ۱. `$` داخل segment ریاضی — نباید باشه
    if (c.contains(r'$')) {
      if (!issues.contains('dollar_in_math')) {
        issues.add('dollar_in_math');
      }
    }

    // ۲. `$$$` سه‌گانه
    if (c.contains(r'$$$') && !issues.contains('triple_dollar')) {
      issues.add('triple_dollar');
    }

    // ۳. `\text{}` خالی
    if ((c.contains(r'\text{}') || c.contains(r'\text{ }')) &&
        !issues.contains('empty_text')) {
      issues.add('empty_text');
    }

    // ۴. env نامتوازن
    final beginCount = RegExp(r'\\begin\{').allMatches(c).length;
    final endCount = RegExp(r'\\end\{').allMatches(c).length;
    if (beginCount != endCount && !issues.contains('unbalanced_env')) {
      issues.add('unbalanced_env');
    }
  }

  return issues;
}

class _Sample {
  final int id;
  final String table;
  final String text;
  final List<String>? issues;
  final List<Segment>? segments;

  _Sample(this.id, this.table, this.text, {this.issues, this.segments});
}