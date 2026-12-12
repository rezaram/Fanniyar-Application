import 'package:flutter/material.dart';
import '../schedule/models/missed_session.dart';
import '../schedule/models/schedule_plan.dart';
import 'done_blocks_service.dart';
import 'catchup_service.dart';

class MissedSessionsService {
  static List<MissedSession> getMissedSessions({
    required SchedulePlan plan,
    required Set<String> doneIds,
    Set<String> caughtUpIds = const {},
    Set<String> skippedIds = const {},
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <MissedSession>[];

    for (final week in plan.weeks) {
      for (final day in week.days) {
        if (day.isRestDay) continue;
        final dayDate =
            DateTime(day.date.year, day.date.month, day.date.day);
        if (!dayDate.isBefore(today)) continue;

for (final block in day.blocks) {
  if (block.isBreak) continue;
  final id = makeBlockId(
    date: day.date,
    unitId: block.unitId,
    kind: block.kind,
    partNumber: block.partNumber,
  );
  if (doneIds.contains(id)) continue;
  if (caughtUpIds.contains(id)) continue;
  if (skippedIds.contains(id)) continue;

  result.add(MissedSession(
    date: day.date,
    dayName: day.dayName,
    block: block,
  ));
}
      }
    }

    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  static int countDays(List<MissedSession> sessions) {
    final set = <String>{};
    for (final s in sessions) {
      set.add('${s.date.year}-${s.date.month}-${s.date.day}');
    }
    return set.length;
  }

  static int severity(int daysBehind) {
    if (daysBehind >= 14) return 4;
    if (daysBehind >= 7) return 3;
    if (daysBehind >= 3) return 2;
    return 1;
  }

  static String emoji(int level) {
    switch (level) {
      case 4: return '🚨';
      case 3: return '⚠️';
      case 2: return '📌';
      default: return '💡';
    }
  }

  static String title(int level) {
    switch (level) {
      case 4: return 'دو هفته‌ست خبری نیست';
      case 3: return 'یه هفته عقبی';
      case 2: return 'چند روزه عقبی';
      default: return 'یه کم عقب افتادی';
    }
  }

  static String subtitle(int level) {
    switch (level) {
      case 4: return 'برنامه رو از نو بسازیم؟';
      case 3: return 'وقتشه جدی بگیری 🔥';
      case 2: return 'بیا خودمون رو برسونیم 💪';
      default: return 'اشکالی نداره، جبران می‌کنیم 😊';
    }
  }

  static Color color(int level, bool isDark) {
    switch (level) {
      case 4:
        return isDark
            ? const Color(0xFFEF4444).withOpacity(0.85)
            : const Color(0xFFDC2626).withOpacity(0.8);
      case 3:
        return isDark
            ? const Color(0xFFF97316).withOpacity(0.85)
            : const Color(0xFFEA580C).withOpacity(0.8);
      case 2:
        return isDark
            ? const Color(0xFFF59E0B).withOpacity(0.9)
            : const Color(0xFFD97706).withOpacity(0.85);
      default:
        return isDark
            ? const Color(0xFF3B82F6).withOpacity(0.85)
            : const Color(0xFF2563EB).withOpacity(0.8);
    }
  }

  static Future<Set<String>> getCaughtUpIds() async {
    final catchups = await CatchupService.load();
    final result = <String>{};
    for (final list in catchups.values) {
      for (final c in list) {
        result.add(c.originalBlockId);
      }
    }
    return result;
  }
}