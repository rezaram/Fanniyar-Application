import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../schedule/models/catchup_block.dart';
import '../schedule/models/day_schedule.dart';
import '../schedule/models/missed_session.dart';
import '../schedule/models/schedule_plan.dart';
import '../utils/persian_date.dart';
import '../schedule/models/study_block.dart';
import 'done_blocks_service.dart';
import 'dropped_blocks_service.dart';

class AssignedSlot {
  final DateTime date;
  final int startMin;
  final int endMin;

  const AssignedSlot({
    required this.date,
    required this.startMin,
    required this.endMin,
  });

  int get durationMin => endMin - startMin;
}

class CatchupService {
  static const String _key = 'catchupData';

  // ==========================================================
  //              ذخیره‌سازی
  // ==========================================================

  static Future<Map<String, List<CatchupBlock>>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_key) ?? '{}';
    try {
      final Map<String, dynamic> raw = jsonDecode(str);
      final result = <String, List<CatchupBlock>>{};
      for (final entry in raw.entries) {
        final list = (entry.value as List)
            .map((e) => CatchupBlock.fromJson(e as Map<String, dynamic>))
            .toList();
        result[entry.key] = list;
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  static Future<void> save(Map<String, List<CatchupBlock>> data) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = <String, dynamic>{};
    for (final entry in data.entries) {
      raw[entry.key] = entry.value.map((b) => b.toJson()).toList();
    }
    await prefs.setString(_key, jsonEncode(raw));
  }

  static Future<List<CatchupBlock>> getForDate(DateTime date) async {
    final data = await load();
    return data[_dateKey(date)] ?? [];
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  // ==========================================================
  //              پیدا کردن بازه‌ی خالی
  // ==========================================================

  static AssignedSlot? findSlotForDay({
    required DaySchedule day,
    required int durationMin,
    List<StudyBlock> extraBlocks = const [],
    int? maxEndMin,
    int? minStartMin,
    int? maxDayMinutes,
    int minDuration = 30,
  }) {
    final allBlocks = <StudyBlock>[...day.blocks, ...extraBlocks];

    int currentLoad = 0;
    for (final b in allBlocks) {
      if (b.isBreak) continue;
      currentLoad += b.durationMinutes;
    }

    if (maxDayMinutes != null && currentLoad + durationMin > maxDayMinutes) {
      return null;
    }

    int dayStart = 24 * 60;
    int dayEnd = 0;

    for (final b in day.blocks) {
      int s = _tToM(b.timeStart);
      int e = _tToM(b.timeEnd);
      if (e < s) e += 24 * 60;
      if (e <= s) continue;
      if (s < dayStart) dayStart = s;
      if (e > dayEnd) dayEnd = e;
    }

    if (dayStart == 24 * 60) {
      dayStart = minStartMin ?? (16 * 60);
      dayEnd = maxEndMin ?? (23 * 60);
    }

    // 🆕 FIX: بازه‌ی جستجو باید همیشه [minStartMin, maxEndMin] باشه
    // نه [اولین بلوک، آخرین بلوک] — چون قبل/بعد بلوک‌ها هم می‌تونن خالی باشن
    if (minStartMin != null) {
      dayStart = minStartMin;
    }
    if (maxEndMin != null) {
      dayEnd = maxEndMin;
    }
    // 🆕 END FIX

    if (dayEnd > 25 * 60) dayEnd = 25 * 60;
    if (dayStart < 0) dayStart = 0;

    if (dayEnd <= dayStart) return null;

    final spans = <_Span>[];
    for (final b in allBlocks) {
      int s = _tToM(b.timeStart);
      int e = _tToM(b.timeEnd);
      if (e < s) e += 24 * 60;
      if (e <= s) continue;
      spans.add(_Span(s, e));
    }

    spans.sort((a, b) => a.start.compareTo(b.start));

    final merged = <_Span>[];
    for (final sp in spans) {
      if (merged.isEmpty) {
        merged.add(sp);
      } else {
        final last = merged.last;
        if (sp.start <= last.end) {
          merged[merged.length - 1] = _Span(
            last.start,
            sp.end > last.end ? sp.end : last.end,
          );
        } else {
          merged.add(sp);
        }
      }
    }

    final free = <_Span>[];
    int cursor = dayStart;
    for (final m in merged) {
      if (m.end <= dayStart) continue;
      if (m.start >= dayEnd) break;

      final mStart = m.start < dayStart ? dayStart : m.start;
      if (mStart > cursor) free.add(_Span(cursor, mStart));
      if (m.end > cursor) cursor = m.end > dayEnd ? dayEnd : m.end;
    }
    if (cursor < dayEnd) free.add(_Span(cursor, dayEnd));

    for (final w in free) {
      if (w.duration >= durationMin) {
        return AssignedSlot(
          date: day.date,
          startMin: w.start,
          endMin: w.start + durationMin,
        );
      }
    }

    _Span? biggest;
    for (final w in free) {
      if (w.duration < minDuration) continue;
      if (biggest == null || w.duration > biggest.duration) {
        biggest = w;
      }
    }
    if (biggest != null) {
      return AssignedSlot(
        date: day.date,
        startMin: biggest.start,
        endMin: biggest.end,
      );
    }

    // ⚡ ۷. استراحت‌های طولانی (با چک تداخل)
    for (final b in allBlocks) {
      if (!b.isBreak) continue;
      int s = _tToM(b.timeStart);
      int e = _tToM(b.timeEnd);
      if (e < s) e += 24 * 60;
      if (e <= s) continue;
      if (s < dayStart) s = dayStart;
      if (e > dayEnd) e = dayEnd;
      if (e <= s) continue;

      final breakDur = e - s;
      if (breakDur < 45) continue;

      // ⚡ پیدا کردن زیرپنجره‌های اشغال‌شده توسط جبرانی‌های قبلی
      final occupied = <_Span>[];
      for (final ex in extraBlocks) {
        final exS = _tToM(ex.timeStart);
        final exE = _tToM(ex.timeEnd);
        if (exE <= s || exS >= e) continue;
        occupied.add(_Span(
          exS < s ? s : exS,
          exE > e ? e : exE,
        ));
      }
      occupied.sort((a, b) => a.start.compareTo(b.start));

      // ⚡ ساخت لیست زیرپنجره‌های خالی داخل این استراحت
      final freeSubWindows = <_Span>[];
      int cursor2 = s;
      for (final occ in occupied) {
        if (occ.start > cursor2) {
          freeSubWindows.add(_Span(cursor2, occ.start));
        }
        cursor2 = occ.end > cursor2 ? occ.end : cursor2;
      }
      if (cursor2 < e) freeSubWindows.add(_Span(cursor2, e));

      // ⚡ جستجو در زیرپنجره‌های خالی
      for (final fw in freeSubWindows) {
        if (fw.duration < minDuration + 15) continue;

        final newStart = fw.start + 15;
        final usable = fw.end - newStart;
        if (usable < minDuration) continue;

        final useDur = usable >= durationMin ? durationMin : usable;
        return AssignedSlot(
          date: day.date,
          startMin: newStart,
          endMin: newStart + useDur,
        );
      }
    }

    return null;
  }

  // ==========================================================
  //              تخصیص خودکار
  // ==========================================================

  static Future<Map<String, AssignedSlot>> autoAssign({
    required List<MissedSession> sessions,
    required SchedulePlan plan,
    required double hoursPerDay,
    required int maxEndMin,
    int? minStartMin,
    int? maxDayMinutes,
    Map<String, AssignedSlot> existingSlots = const {},
    bool hasSchool = false,
    int schoolEndMin = 16 * 60,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final schoolDays = <DateTime, DaySchedule>{};
    final freeDays = <DateTime, DaySchedule>{};

    for (final week in plan.weeks) {
      for (final day in week.days) {
        final dateOnly =
            DateTime(day.date.year, day.date.month, day.date.day);
        if (!dateOnly.isAfter(today)) continue;

        final daysToExam = plan.examDate.difference(dateOnly).inDays;
        if (daysToExam >= 0 && daysToExam <= 3) continue;

        if (day.isRestDay) continue;

        final weekday = PersianDate.getWeekDayName(dateOnly);
        final isSchoolDay = hasSchool &&
            (weekday == 'شنبه' ||
                weekday == 'یکشنبه' ||
                weekday == 'دوشنبه' ||
                weekday == 'سه‌شنبه' ||
                weekday == 'چهارشنبه');

        if (isSchoolDay) {
          schoolDays[dateOnly] = day;
        } else {
          freeDays[dateOnly] = day;
        }
      }
    }

    final sortedSchoolDates = schoolDays.keys.toList()..sort();
    final sortedFreeDates = freeDays.keys.toList()..sort();

    final addedByDate = <String, List<StudyBlock>>{};
    final catchupCountByDate = <String, int>{};

    final savedCatchups = await load();
    for (final entry in savedCatchups.entries) {
      final key = entry.key;
      for (final c in entry.value) {
        addedByDate.putIfAbsent(key, () => []).add(StudyBlock(
              timeStart: c.timeStart,
              timeEnd: c.timeEnd,
              lessonId: '_catchup',
              lessonName: 'جبرانی',
              durationMinutes: c.durationMinutes,
              color: const Color(0xFF10B981),
              priority: BlockPriority.medium,
            ));
        catchupCountByDate[key] = (catchupCountByDate[key] ?? 0) + 1;
      }
    }

    for (final entry in existingSlots.entries) {
      final slot = entry.value;
      final key = _dateKey(slot.date);
      addedByDate.putIfAbsent(key, () => []).add(StudyBlock(
            timeStart: _mToT(slot.startMin),
            timeEnd: _mToT(slot.endMin),
            lessonId: '_catchup',
            lessonName: 'جبرانی',
            durationMinutes: slot.endMin - slot.startMin,
            color: const Color(0xFF10B981),
            priority: BlockPriority.medium,
          ));
      catchupCountByDate[key] = (catchupCountByDate[key] ?? 0) + 1;
    }

    final sorted = List<MissedSession>.from(sessions)
      ..sort((a, b) => _kindPriority(a.block.kind)
          .compareTo(_kindPriority(b.block.kind)));

    final result = <String, AssignedSlot>{};

    for (final s in sorted) {
      final id = _blockIdOf(s);
      final originalDate =
          DateTime(s.date.year, s.date.month, s.date.day);

      DateTime? bestDate;
      AssignedSlot? bestSlot;

      final allFutureDates = <DateTime>{
        ...schoolDays.keys,
        ...freeDays.keys,
      }.toList()
        ..sort();

      for (final date in allFutureDates) {
        if (!date.isAfter(originalDate)) continue;

        final key = _dateKey(date);
        final isSchoolDay = schoolDays.containsKey(date);
        final day = isSchoolDay ? schoolDays[date]! : freeDays[date]!;
        final extras = addedByDate[key] ?? [];

        final slot = findSlotForDay(
          day: day,
          durationMin: s.block.durationMinutes,
          extraBlocks: extras,
          maxEndMin: maxEndMin,
          minStartMin: isSchoolDay ? schoolEndMin : minStartMin,
          maxDayMinutes: maxDayMinutes,
        );

        if (slot != null) {
          bestDate = date;
          bestSlot = slot;
          break;
        }
      }

      if (bestSlot != null && bestDate != null) {
        result[id] = bestSlot;
        final key = _dateKey(bestDate);
        addedByDate.putIfAbsent(key, () => []).add(StudyBlock(
              timeStart: _mToT(bestSlot.startMin),
              timeEnd: _mToT(bestSlot.endMin),
              lessonId: '_catchup',
              lessonName: 'جبرانی',
              durationMinutes: bestSlot.endMin - bestSlot.startMin,
              color: const Color(0xFF10B981),
              priority: BlockPriority.medium,
            ));
        catchupCountByDate[key] = (catchupCountByDate[key] ?? 0) + 1;
      }
    }

    return result;
  }

  // ==========================================================
  //              اعمال
  // ==========================================================

  static Future<void> applyCatchups({
    required List<MissedSession> sessions,
    required Map<String, AssignedSlot> assignments,
  }) async {
    final existing = await load();

    for (final s in sessions) {
      final id = _blockIdOf(s);
      final slot = assignments[id];
      if (slot == null) continue;

      final key = _dateKey(slot.date);
      existing.putIfAbsent(key, () => []).add(CatchupBlock(
            originalBlockId: id,
            lessonId: s.block.lessonId,
            lessonName: s.block.lessonName,
            unitId: s.block.unitId,
            unitName: s.block.unitName,
            originalKind: s.block.kind,
            partNumber: s.block.partNumber,
            totalParts: s.block.totalParts,
            durationMinutes: slot.endMin - slot.startMin,
            colorValue: s.block.color.value,
            timeStart: _mToT(slot.startMin),
            timeEnd: _mToT(slot.endMin),
          ));
    }

    await save(existing);
  }

  static Future<void> applySkips(List<String> blockIds) async {
    final ids = await DoneBlocksService.load();
    ids.addAll(blockIds);
    await DoneBlocksService.save(ids);
  }

  // ==========================================================
  //              merge
  // ==========================================================

  static Future<DaySchedule> mergeDayWithCatchups(DaySchedule day) async {
    final droppedIds = await DroppedBlocksService.load();
    final kept = <StudyBlock>[];
    for (final b in day.blocks) {
      if (!b.isBreak) {
        final id = makeBlockId(
          date: day.date,
          unitId: b.unitId,
          kind: b.kind,
          partNumber: b.partNumber,
        );
        if (droppedIds.contains(id)) continue;
      }
      kept.add(b);
    }

    final catchups = await getForDate(day.date);
    final rawCatchupBlocks = catchups.map((c) => c.toStudyBlock()).toList();

    // ⚡ فیلتر تداخل با احتساب عبور از نیمه‌شب
    final catchupBlocks = <StudyBlock>[];
    for (final c in rawCatchupBlocks) {
      int cStart = _sortKeyForCatchup(c.timeStart);
      int cEnd = _sortKeyForCatchup(c.timeEnd);

      // ⚡ اگه پایان قبل از شروع بود، از نیمه‌شب رد شده
      if (cEnd <= cStart) {
        cEnd += 24 * 60;
      }
      if (cEnd <= cStart) continue;

      bool overlaps = false;
      for (final existing in catchupBlocks) {
        int eStart = _sortKeyForCatchup(existing.timeStart);
        int eEnd = _sortKeyForCatchup(existing.timeEnd);
        if (eEnd <= eStart) {
          eEnd += 24 * 60;
        }

        if (cStart < eEnd && cEnd > eStart) {
          overlaps = true;
          break;
        }
      }
      if (!overlaps) {
        catchupBlocks.add(c);
      }
    }

    final finalBlocks = <StudyBlock>[];
    for (final b in kept) {
      if (!b.isBreak) {
        finalBlocks.add(b);
        continue;
      }
      final bStart = _tToM(b.timeStart);
      final bEnd = _tToM(b.timeEnd);
      int newStart = bStart;
      int newEnd = bEnd;

      for (final c in catchupBlocks) {
        final cStart = _tToM(c.timeStart);
        final cEnd = _tToM(c.timeEnd);
        if (cEnd <= bStart || cStart >= bEnd) continue;

        if (cStart <= bStart && cEnd >= bEnd) {
          newStart = 0;
          newEnd = 0;
          break;
        } else if (cStart <= bStart) {
          newStart = cEnd;
        } else if (cEnd >= bEnd) {
          newEnd = cStart;
        } else {
          newEnd = cStart;
        }
      }

      if (newEnd - newStart >= 15) {
        finalBlocks.add(b.copyWith(
          timeStart: _mToT(newStart),
          timeEnd: _mToT(newEnd),
          durationMinutes: newEnd - newStart,
        ));
      }
    }

    final merged = <StudyBlock>[...finalBlocks, ...catchupBlocks];

    merged.sort((a, b) => _sortKeyForCatchup(a.timeStart)
        .compareTo(_sortKeyForCatchup(b.timeStart)));

    final adjusted = <StudyBlock>[];
    for (int i = 0; i < merged.length; i++) {
      final b = merged[i];
      if (i == 0 || !b.kind.startsWith('catchup_')) {
        adjusted.add(b);
        continue;
      }

      final prev = adjusted.last;
      if (prev.isBreak) {
        final prevStart = _sortKeyForCatchup(prev.timeStart);
        final prevEnd = _sortKeyForCatchup(prev.timeEnd);
        final curStart = _sortKeyForCatchup(b.timeStart);

        if (prevEnd >= curStart) {
          final newStart = prevStart;
          final newEnd = curStart;
          if (newEnd - newStart >= 15) {
            adjusted[adjusted.length - 1] = prev.copyWith(
              timeEnd: _mToT(newEnd % (24 * 60)),
              durationMinutes: newEnd - newStart,
            );
            adjusted.add(b);
          } else {
            adjusted.removeLast();
            final newStart2 = prevEnd + 15;
            adjusted.add(b.copyWith(
              timeStart: _mToT(newStart2 % (24 * 60)),
              timeEnd: _mToT((newStart2 + b.durationMinutes) % (24 * 60)),
            ));
          }
        } else if (curStart - prevEnd < 15) {
          final newEnd = curStart;
          if (newEnd - prevStart >= 15) {
            adjusted[adjusted.length - 1] = prev.copyWith(
              timeEnd: _mToT(newEnd % (24 * 60)),
              durationMinutes: newEnd - prevStart,
            );
            adjusted.add(b);
          } else {
            adjusted.add(b);
          }
        } else {
          adjusted.add(b);
        }
      } else {
        final prevEnd = _sortKeyForCatchup(prev.timeEnd);
        final curStart = _sortKeyForCatchup(b.timeStart);

        if (curStart - prevEnd < 15) {
          final newStart = prevEnd + 15;
          final newEnd = newStart + b.durationMinutes;

          adjusted.add(StudyBlock(
            timeStart: _mToT(prevEnd % (24 * 60)),
            timeEnd: _mToT(newStart % (24 * 60)),
            lessonId: '_break',
            lessonName: 'استراحت',
            durationMinutes: 15,
            color: Colors.transparent,
            priority: BlockPriority.low,
            isBreak: true,
            kind: 'break',
          ));

          adjusted.add(b.copyWith(
            timeStart: _mToT(newStart % (24 * 60)),
            timeEnd: _mToT(newEnd % (24 * 60)),
          ));
        } else {
          adjusted.add(b);
        }
      }
    }

    final finalAdjusted = <StudyBlock>[];
    for (final b in adjusted) {
      if (finalAdjusted.isEmpty) {
        finalAdjusted.add(b);
        continue;
      }
      final prev = finalAdjusted.last;
      if (prev.isBreak && b.isBreak) {
        final newStart = _sortKeyForCatchup(prev.timeStart);
        int newEnd = _sortKeyForCatchup(b.timeEnd);
        if (newEnd > newStart) {
          finalAdjusted[finalAdjusted.length - 1] = StudyBlock(
            timeStart: prev.timeStart,
            timeEnd: b.timeEnd,
            lessonId: '_break',
            lessonName: 'استراحت',
            durationMinutes: newEnd - newStart,
            color: Colors.transparent,
            priority: BlockPriority.low,
            isBreak: true,
            kind: 'break',
          );
        }
      } else {
        finalAdjusted.add(b);
      }
    }

    final withBreaks = <StudyBlock>[];
    for (int i = 0; i < finalAdjusted.length; i++) {
      final b = finalAdjusted[i];
      withBreaks.add(b);

      if (i >= finalAdjusted.length - 1) continue;
      final next = finalAdjusted[i + 1];

      int curEnd = _sortKeyForCatchup(b.timeEnd);
      int nextStart = _sortKeyForCatchup(next.timeStart);
      final gap = nextStart - curEnd;

      final isCatchupInvolved =
          b.kind.startsWith('catchup_') || next.kind.startsWith('catchup_');
      final maxGap = isCatchupInvolved ? 24 * 60 : 120;

      if (gap >= 15 && gap <= maxGap) {
        withBreaks.add(StudyBlock(
          timeStart: b.timeEnd,
          timeEnd: next.timeStart,
          lessonId: '_break',
          lessonName: 'استراحت',
          durationMinutes: gap,
          color: Colors.transparent,
          priority: BlockPriority.low,
          isBreak: true,
          kind: 'break',
        ));
      }
    }

    return DaySchedule(
      dayName: day.dayName,
      dayIndex: day.dayIndex,
      date: day.date,
      blocks: withBreaks,
    );
  }

  // ==========================================================
  //              Helpers
  // ==========================================================

  static String _blockIdOf(MissedSession s) => makeBlockId(
        date: s.date,
        unitId: s.block.unitId,
        kind: s.originalKind,
        partNumber: s.block.partNumber,
      );

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static int _kindPriority(String kind) {
    switch (kind) {
      case 'learning':
        return 0;
      case 'practice':
        return 1;
      case 'review':
        return 2;
      default:
        return 3;
    }
  }

  static int _tToM(String t) {
    if (t.isEmpty) return 0;
    final p = t.split(':');
    if (p.length < 2) return 0;
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  static String _mToT(int m) {
    final h = (m ~/ 60) % 24;
    final mm = m % 60;
    return '${h.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}';
  }

  /// ⚡ تبدیل زمان به دقیقه با احتساب عبور از نیمه‌شب
  /// ساعت‌های 00:00 تا 04:59 رو بعد از نیمه‌شب حساب می‌کنه
  static int _sortKeyForCatchup(String t) {
    if (t.isEmpty) return 0;
    final p = t.split(':');
    if (p.length < 2) return 0;
    int h = int.parse(p[0]);
    if (h < 5) h += 24;
    return h * 60 + int.parse(p[1]);
  }
}

class _Span {
  final int start;
  final int end;
  _Span(this.start, this.end);
  int get duration => end - start;
}