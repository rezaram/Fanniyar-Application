import 'package:flutter/material.dart';
import '../models/user_answers.dart';
import '../models/study_block.dart';
import '../models/day_schedule.dart';
import '../models/week_schedule.dart';
import '../models/schedule_plan.dart';
import 'time_distributor.dart';
import '../../utils/persian_date.dart';
import '../../curriculum.dart';

class ScheduleGenerator {
  final UserAnswers answers;
  static final DateTime defaultExamDate = DateTime(2027, 8, 11);
  
  /// ⚡ آیا وقت کمه؟ (اگه true باشه، یادگیری تخصصی می‌شه 4)
  bool _isTimeShort = false;

  ScheduleGenerator(this.answers);

  // ==========================================================
  //              Entry
  // ==========================================================
  SchedulePlan generatePlan() {
    final startDate = _getStartDate();
    final examDate = defaultExamDate;
    final totalMonths = monthsBetween(startDate, examDate);

    final totalDays = examDate.difference(startDate).inDays + 1;
    final totalWeeks = (totalDays / 7).ceil();
    final reviewWeeks = _calculateReviewWeeks(totalMonths);
    final learningWeeks = totalWeeks - reviewWeeks;

    final hoursPerWeek = answers.hoursPerDay * answers.daysPerWeek;
    final budgetMin = (hoursPerWeek * learningWeeks * 60).round();

    print('🔍 Learning weeks: $learningWeeks, budget: ${budgetMin ~/ 60}h');

    final units = _buildUnits();

    final naturalTotal = units.fold<int>(0, (s, u) => s + u.naturalMin);
    final scale = naturalTotal > 0 ? budgetMin / naturalTotal : 1.0;

    print('🔍 Units: ${units.length}, natural: ${naturalTotal ~/ 60}h, scale: ${scale.toStringAsFixed(2)}');

    // ⚡ چک کن وقت کمه یا نه — قبل از ساخت slots
    _isTimeShort = _checkTimeShort(units, learningWeeks, budgetMin);
    print('🔍 isTimeShort: $_isTimeShort');

    _assignStartWeeks(units, learningWeeks);

    final slotsByWeek = _buildSlotsByWeek(units, scale, learningWeeks);
    final warning = _calculateTimeWarning(units, learningWeeks, budgetMin);
    _assignPartNumbers(slotsByWeek);

    print('🔍 Total slots: ${slotsByWeek.values.fold<int>(0, (s, l) => s + l.length)}');

    final weeks = <WeekSchedule>[];
    for (int w = 0; w < totalWeeks; w++) {
      final isReview = w >= learningWeeks;
      final weekStart = startDate.add(Duration(days: w * 7));
      final weekEnd = weekStart.add(Duration(days: 6));

      final weekSlots = isReview
          ? _buildReviewWeekSlots(units, w - learningWeeks, reviewWeeks)
          : (slotsByWeek[w] ?? []);

      final days = _buildDays(weekSlots, weekStart);

      weeks.add(WeekSchedule(
        weekNumber: w + 1,
        totalWeeks: totalWeeks,
        startDate: weekStart,
        endDate: weekEnd,
        isReview: isReview,
        days: days,
        createdAt: DateTime.now(),
      ));
    }

    _assignPartNumbersToWeeks(weeks);

    return SchedulePlan(
      examDate: examDate,
      startDate: startDate,
      totalWeeks: totalWeeks,
      learningWeeks: learningWeeks,
      reviewWeeks: reviewWeeks,
      weeks: weeks,
      createdAt: DateTime.now(),
      warning: warning,
    );
  }

  // ==========================================================
  //              محاسبه‌ی هشدار کمبود زمان
  // ==========================================================
  String? _calculateTimeWarning(
    List<_Unit> units,
    int learningWeeks,
    int budgetMin,
  ) {
    int neededMin = 0;
    for (final u in units) {
      final counts = _cycleCounts(u.group, learningWeeks);
      neededMin += _minDurationFor(u.group) * counts[0];
    }

    int fullNeededMin = 0;
    for (final u in units) {
      final counts = _cycleCounts(u.group, learningWeeks);
      final l = _minDurationFor(u.group) * counts[0];
      final p = _minDurationFor(u.group) * counts[1];
      final r = _minDurationFor(u.group) * counts[2];
      fullNeededMin += l + p + r;
    }

    if (fullNeededMin <= budgetMin) return null;

    final availableHours = (budgetMin / 60).round();

    if (neededMin > budgetMin) {
      final deficitHours = ((neededMin - budgetMin) / 60).round();
      return 'با ساعت مطالعه‌ی فعلی (${_toPersianNum(availableHours)} ساعت)، '
          'حتی برای یادگیری همه‌ی مطالب هم ${_toPersianNum(deficitHours)} ساعت کم داری. '
          'پیشنهاد می‌کنیم ساعت مطالعه‌ت رو بیشتر کنی.';
    }

    final missingHours = ((fullNeededMin - budgetMin) / 60).round();
    return 'با ساعت مطالعه‌ی فعلی (${_toPersianNum(availableHours)} ساعت)، '
        'همه‌ی یادگیری‌ها توی برنامه هستن، '
        'ولی حدود ${_toPersianNum(missingHours)} ساعت برای تمرین‌ها و مرورها کم داری. '
        'اولویت با یادگیری‌هاست.';
  }

  // ==========================================================
  //              ۱. ساخت واحدها
  // ==========================================================
  List<_Unit> _buildUnits() {
    final all = getLessonsForField(answers.field);
    final raw = <_Unit>[];

for (final lesson in all) {
  if (!answers.selectedLessons.contains(lesson.id)) continue; // 🆕

      for (int i = 0; i < lesson.units.length; i++) {
        final unit = lesson.units[i];
        final natural = _naturalMinutes(lesson, unit);
        final color = _color(lesson.group);
        raw.add(_Unit(
          lessonId: lesson.id,
          lessonName: lesson.bookName,
          unitId: unit.id,
          unitName: _makeDisplayName(lesson, unit, i),
          group: lesson.group.name,
          priority: _priority(lesson.group),
          unitPriority: unit.priority,
          color: color,
          naturalMin: natural,
        ));
      }
    }

    final byGroup = <String, List<_Unit>>{};
    for (final u in raw) {
      byGroup.putIfAbsent(u.group, () => []).add(u);
    }

    for (final entry in byGroup.entries) {
      final list = entry.value;
      final byLesson = <String, List<_Unit>>{};
      for (final u in list) {
        byLesson.putIfAbsent(u.lessonId, () => []).add(u);
      }

      for (final l in byLesson.values) {
        l.sort((a, b) {
          final c = _unitPriorityValue(a.unitPriority)
              .compareTo(_unitPriorityValue(b.unitPriority));
          if (c != 0) return c;
          return _compareUnitIds(a.unitId, b.unitId);
        });
      }

      final interleaved = <_Unit>[];
      final maxLen = byLesson.values
          .map((l) => l.length)
          .fold(0, (a, b) => a > b ? a : b);

      for (int i = 0; i < maxLen; i++) {
        for (final l in byLesson.values) {
          if (i < l.length) interleaved.add(l[i]);
        }
      }

      byGroup[entry.key] = interleaved;
    }

    const order = ['technical', 'basic', 'general', 'nonTechnical'];
    final result = <_Unit>[];
    final maxLen = byGroup.values
        .map((l) => l.length)
        .fold(0, (a, b) => a > b ? a : b);

    for (int i = 0; i < maxLen; i++) {
      for (final g in order) {
        final list = byGroup[g];
        if (list == null) continue;
        if (i < list.length) result.add(list[i]);
      }
    }

    return result;
  }

  String _makeDisplayName(Lesson lesson, Unit unit, int index) {
    if (unit.name.startsWith('پودمان ')) return unit.name;
    if (unit.name.startsWith('درس ')) return unit.name;

    switch (lesson.group) {
      case LessonGroup.technical:
      case LessonGroup.basic:
      case LessonGroup.nonTechnical:
        return 'پودمان ${index + 1}: ${unit.name}';

      case LessonGroup.general:
        if (lesson.id == 'religion_12') {
          return 'درس ${index + 1}: ${unit.name}';
        }
        return unit.name;
    }
  }

  int _naturalMinutes(Lesson lesson, Unit unit) {
    int base;
    switch (lesson.group) {
      case LessonGroup.technical:
        base = 120;
        break;
      case LessonGroup.basic:
        base = 90;
        break;
      case LessonGroup.general:
        base = lesson.id.contains('arabic') ? 60 : 90;
        break;
      case LessonGroup.nonTechnical:
        base = 60;
        break;
    }

    final strength = answers.groupStrengths[lesson.group];
    double weaknessFactor = 1.2;
    if (strength == UnitPriority.last) weaknessFactor = 1.5;
    if (strength == UnitPriority.first) weaknessFactor = 1.0;

    double priorityFactor = 1.0;
    if (unit.priority == UnitPriority.first) priorityFactor = 1.2;
    if (unit.priority == UnitPriority.last) priorityFactor = 0.8;

    return (base * weaknessFactor * priorityFactor).round();
  }

  int _unitPriorityValue(UnitPriority p) {
    switch (p) {
      case UnitPriority.first:
        return 0;
      case UnitPriority.normal:
        return 1;
      case UnitPriority.last:
        return 2;
    }
  }

  int _compareUnitIds(String a, String b) {
    final aParts = a.split('_');
    final bParts = b.split('_');

    final aPrefix = aParts.sublist(0, aParts.length - 1).join('_');
    final bPrefix = bParts.sublist(0, bParts.length - 1).join('_');

    if (aPrefix != bPrefix) {
      return aPrefix.compareTo(bPrefix);
    }

    final aNum = int.tryParse(aParts.last) ?? 0;
    final bNum = int.tryParse(bParts.last) ?? 0;
    return aNum.compareTo(bNum);
  }

  // ==========================================================
  //              ۲. تخصیص هفته‌ی شروع
  // ==========================================================
  void _assignStartWeeks(List<_Unit> units, int learningWeeks) {
    if (units.isEmpty) return;

    final n = units.length;

    double r;
    if (learningWeeks > 24) {
      r = 0.90;
    } else if (learningWeeks > 12) {
      r = 0.75;
    } else if (learningWeeks > 4) {
      r = 0.50;
    } else {
      r = 0.20;
    }

    final weights = <double>[];
    for (int w = 0; w < learningWeeks; w++) {
      double v = 1.0;
      for (int i = 0; i < w; i++) v *= r;
      weights.add(v);
    }
    final totalW = weights.reduce((a, b) => a + b);

    int assigned = 0;
    for (int w = 0; w < learningWeeks; w++) {
      final cnt = (n * weights[w] / totalW).round();
      for (int i = 0; i < cnt && assigned < n; i++) {
        units[assigned].startWeek = w;
        assigned++;
      }
    }
    while (assigned < n) {
      units[assigned].startWeek = learningWeeks - 1;
      assigned++;
    }
  }

  // ==========================================================
  //              ۳. ساخت سشن‌ها
  // ==========================================================
  Map<int, List<_Slot>> _buildSlotsByWeek(
    List<_Unit> units,
    double scale,
    int learningWeeks,
  ) {
    final map = <int, List<_Slot>>{};
    final weekBudget =
        (answers.hoursPerDay * answers.daysPerWeek * 60).round();
    final weekLoad = <int, int>{};

    final budgetMin = weekBudget * learningWeeks;
    final learningScale = _calculateLearningScale(
      units,
      learningWeeks,
      budgetMin,
    );

    for (final u in units) {
      _addSlotsForKind(
        u,
        scale,
        learningWeeks,
        _Kind.learning,
        map,
        weekLoad,
        weekBudget,
        learningScale,
      );
    }

    for (final u in units) {
      _addSlotsForKind(
        u,
        scale,
        learningWeeks,
        _Kind.practice,
        map,
        weekLoad,
        weekBudget,
        1.0,
      );
    }

    for (final u in units) {
      _addSlotsForKind(
        u,
        scale,
        learningWeeks,
        _Kind.review,
        map,
        weekLoad,
        weekBudget,
        1.0,
      );
    }

    return map;
  }

  void _addSlotsForKind(
    _Unit u,
    double scale,
    int learningWeeks,
    _Kind kind,
    Map<int, List<_Slot>> map,
    Map<int, int> weekLoad,
    int weekBudget,
    double learningScale,
  ) {
    final totalMin = (u.naturalMin * scale).round();
    final specs = _cycleSpecs(learningWeeks, u.group);

    final kindSpecs = specs.where((s) => s.kind == kind).toList();

    for (final spec in kindSpecs) {
      int targetDur = (totalMin * spec.weight).round();
      targetDur = _roundTo15(targetDur);

      int minDur;
      if (kind == _Kind.learning) {
        final baseMin = _minDurationFor(u.group);
        final scaled = (baseMin * learningScale).round();
        minDur = ((scaled / 15).round() * 15).clamp(30, baseMin);
      } else {
        minDur = _minDurationFor(u.group);
      }

      if (targetDur < minDur) targetDur = minDur;

      final pieces = <int>[];
      if (kind == _Kind.learning) {
        int d = targetDur;
        if (d > _maxLearningMinutes) d = _maxLearningMinutes;
        pieces.add(d);
      } else {
        int remaining = targetDur;
        while (remaining > 0) {
          if (remaining <= _maxSessionMinutes) {
            pieces.add(remaining < minDur ? minDur : remaining);
            break;
          }
          pieces.add(_maxSessionMinutes);
          remaining -= _maxSessionMinutes;
        }
      }

      int specTotal = 0;
      for (final d in pieces) specTotal += d;

      int absoluteWeek = u.startWeek + spec.offsetWeeks;
      if (absoluteWeek >= learningWeeks) {
        absoluteWeek = learningWeeks - 1;
      }

      if (kind == _Kind.learning) {
        int tryWeek = absoluteWeek;
        int attempts = 0;
        bool fitted = false;

        while (tryWeek < learningWeeks && attempts < 20) {
          if ((weekLoad[tryWeek] ?? 0) + specTotal <= weekBudget) {
            fitted = true;
            absoluteWeek = tryWeek;
            break;
          }
          tryWeek++;
          attempts++;
        }

        for (final d in pieces) {
          map.putIfAbsent(absoluteWeek, () => []).add(_Slot(
                unit: u,
                durationMin: d,
                kind: spec.kind,
                partNumber: 0,
              ));
          weekLoad[absoluteWeek] = (weekLoad[absoluteWeek] ?? 0) + d;
        }
      } else {
        int tryWeek = absoluteWeek;
        int attempts = 0;

        while (tryWeek < learningWeeks &&
            (weekLoad[tryWeek] ?? 0) + specTotal > weekBudget &&
            attempts < 20) {
          tryWeek++;
          attempts++;
        }

        if (tryWeek >= learningWeeks) continue;
        if ((weekLoad[tryWeek] ?? 0) + specTotal > weekBudget) continue;

        for (final d in pieces) {
          map.putIfAbsent(tryWeek, () => []).add(_Slot(
                unit: u,
                durationMin: d,
                kind: spec.kind,
                partNumber: 0,
              ));
          weekLoad[tryWeek] = (weekLoad[tryWeek] ?? 0) + d;
        }
      }
    }
  }

  double _calculateLearningScale(
    List<_Unit> units,
    int learningWeeks,
    int budgetMin,
  ) {
    int neededMin = 0;
    for (final u in units) {
      final counts = _cycleCounts(u.group, learningWeeks);
      neededMin += _minDurationFor(u.group) * counts[0];
    }
    if (neededMin <= budgetMin) return 1.0;
    return budgetMin / neededMin;
  }

  void _assignPartNumbers(Map<int, List<_Slot>> slotsByWeek) {
    final byUnit = <String, List<MapEntry<int, _Slot>>>{};

    for (final entry in slotsByWeek.entries) {
      for (final slot in entry.value) {
        if (slot.kind == _Kind.learning) {
          byUnit
              .putIfAbsent(slot.unit.unitId, () => [])
              .add(MapEntry(entry.key, slot));
        }
      }
    }

    for (final list in byUnit.values) {
      list.sort((a, b) => a.key.compareTo(b.key));
      for (int i = 0; i < list.length; i++) {
        list[i].value.partNumber = i + 1;
      }
    }
  }

  List<_CycleSpec> _cycleSpecs(int learningWeeks, String group) {
    final counts = _cycleCounts(group, learningWeeks);
    final learningCount = counts[0];
    final practiceCount = counts[1];
    final reviewCount = counts[2];

    final lw = 0.48 / learningCount;
    final pw = 0.30 / practiceCount;
    final rw = 0.22 / reviewCount;

    final specs = <_CycleSpec>[];

    for (int i = 0; i < learningCount; i++) {
      final weekOffset = i ~/ 3;
      specs.add(_CycleSpec(weekOffset, lw, _Kind.learning));
    }

    final practiceStart = (learningCount / 3).ceil();
    for (int i = 0; i < practiceCount; i++) {
      final weekOffset = practiceStart + (i ~/ 3);
      specs.add(_CycleSpec(weekOffset, pw, _Kind.practice));
    }

    final reviewStart = practiceStart + (practiceCount / 3).ceil() + 1;
    for (int i = 0; i < reviewCount; i++) {
      final weekOffset = reviewStart + i * 2;
      specs.add(_CycleSpec(weekOffset, rw, _Kind.review));
    }

    return specs;
  }
    /// ⚡ چک می‌کنه وقت کمه یا نه (با مقادیر عادی)
  bool _checkTimeShort(
    List<_Unit> units,
    int learningWeeks,
    int budgetMin,
  ) {
    int fullNeeded = 0;
    for (final u in units) {
      final counts = _cycleCountsNormal(u.group, learningWeeks);
      fullNeeded += _minDurationFor(u.group) *
          (counts[0] + counts[1] + counts[2]);
    }
    return fullNeeded > budgetMin;
  }

  /// ⚡ نسخه‌ی چک (همیشه l=6 برای تخصصی)
  List<int> _cycleCountsNormal(String group, int weeks) {
    int l, p, r;

    switch (group) {
case 'technical':
  l = 3;   // 🆕 قبلاً: 6
  p = 5;   // 🆕 قبلاً: 3
  r = 10;  // 🆕 قبلاً: 9
  break;
      case 'basic':
        l = 5;
        p = 5;
        r = 5;
        break;
      case 'general':
        l = 4;
        p = 4;
        r = 4;
        break;
      case 'nonTechnical':
        l = 3;
        p = 3;
        r = 3;
        break;
      default:
        l = 4;
        p = 4;
        r = 4;
    }

    if (weeks <= 6) {
      l = (l * 0.5).ceil();
      p = (p * 0.5).ceil();
      r = (r * 0.5).ceil();
    } else if (weeks <= 12) {
      l = (l * 0.7).ceil();
      p = (p * 0.7).ceil();
      r = (r * 0.7).ceil();
    }

    return [l, p, r];
  }
  List<int> _cycleCounts(String group, int weeks) {
    int l, p, r;

    switch (group) {
case 'technical':
  l = _isTimeShort ? 2 : 3;  // 🆕 قبلاً: 4 : 6
  p = 5;                     // 🆕 قبلاً: 3
  r = 10;                    // 🆕 قبلاً: 9
  break;
      case 'basic':
        l = 5;
        p = 5;
        r = 5;
        break;
      case 'general':
        l = 4;
        p = 4;
        r = 4;
        break;
      case 'nonTechnical':
        l = 3;
        p = 3;
        r = 3;
        break;
      default:
        l = 4;
        p = 4;
        r = 4;
    }

    if (weeks <= 6) {
      l = (l * 0.5).ceil();
      p = (p * 0.5).ceil();
      r = (r * 0.5).ceil();
    } else if (weeks <= 12) {
      l = (l * 0.7).ceil();
      p = (p * 0.7).ceil();
      r = (r * 0.7).ceil();
    }

    return [l, p, r];
  }

  // ==========================================================
  //              هفته‌ی مرور نهایی
  // ==========================================================
  List<_Slot> _buildReviewWeekSlots(
    List<_Unit> units,
    int reviewIdx,
    int totalReview,
  ) {
    if (totalReview == 0 || units.isEmpty) return [];
    final perWeek = (units.length / totalReview).ceil();
    final start = reviewIdx * perWeek;
    final end = (start + perWeek).clamp(0, units.length);
    if (start >= units.length) return [];

    final slots = <_Slot>[];
    for (int i = start; i < end; i++) {
      slots.add(_Slot(
        unit: units[i],
        durationMin: 60,
        kind: _Kind.review,
      ));
    }
    return slots;
  }

  // ==========================================================
  //              شماره‌گذاری نهایی
  // ==========================================================
  void _assignPartNumbersToWeeks(List<WeekSchedule> weeks) {
    final totals = <String, int>{};
    for (final week in weeks) {
      for (final day in week.days) {
        for (final b in day.blocks) {
          if (b.isBreak) continue;
          if (b.kind != 'learning') continue;
          final key = b.unitId ?? '';
          totals[key] = (totals[key] ?? 0) + 1;
        }
      }
    }

    final counter = <String, int>{};
    for (final week in weeks) {
      for (final day in week.days) {
        for (int i = 0; i < day.blocks.length; i++) {
          final b = day.blocks[i];
          if (b.isBreak) continue;
          if (b.kind != 'learning') continue;

          final key = b.unitId ?? '';
          counter[key] = (counter[key] ?? 0) + 1;
          day.blocks[i] = b.copyWith(
            partNumber: counter[key],
            totalParts: totals[key] ?? 0,
          );
        }
      }
    }
  }

  // ==========================================================
  //              ۴. ساخت روزها
  // ==========================================================
  List<DaySchedule> _buildDays(List<_Slot> slots, DateTime weekStart) {
    final activeNames = _getWeekDays(weekStart);
    final activeIdx = <int>[];

    final examDay = DateTime(
      defaultExamDate.year,
      defaultExamDate.month,
      defaultExamDate.day,
    );

    for (int i = 0; i < 7; i++) {
      final date = weekStart.add(Duration(days: i));
      final n = PersianDate.getWeekDayName(date);

      final daysToExam = examDay.difference(date).inDays;
      if (daysToExam >= 0 && daysToExam <= 3) continue;

      if (activeNames.contains(n)) activeIdx.add(i);
    }

    if (activeIdx.isEmpty) {
      return List.generate(7, (i) {
        final date = weekStart.add(Duration(days: i));
        final n = PersianDate.getWeekDayName(date);
        return DaySchedule(dayName: n, dayIndex: i, date: date, blocks: []);
      });
    }

    final target = (answers.hoursPerDay * 60).round();

    final daySlots = <int, List<_Slot>>{};
    final dayLoad = <int, int>{};
    final dayUnits = <int, Set<String>>{};
    final dayGroups = <int, Map<String, int>>{};
    for (final i in activeIdx) {
      daySlots[i] = [];
      dayLoad[i] = 0;
      dayUnits[i] = {};
      dayGroups[i] = {};
    }

    final sorted = List<_Slot>.from(slots)
      ..sort((a, b) {
        final p = _pOrder(a.unit.priority).compareTo(_pOrder(b.unit.priority));
        if (p != 0) return p;

        final l = a.unit.lessonId.compareTo(b.unit.lessonId);
        if (l != 0) return l;

        final u = _compareUnitIds(a.unit.unitId, b.unit.unitId);
        if (u != 0) return u;

        final k = _kOrder(a.kind).compareTo(_kOrder(b.kind));
        if (k != 0) return k;

        return a.partNumber.compareTo(b.partNumber);
      });

    for (final s in sorted) {
      int? best;
      int bestScore = 1 << 30;

      for (final i in activeIdx) {
        if (dayUnits[i]!.contains(s.unit.unitId)) continue;
        if (dayLoad[i]! + s.durationMin > target) continue;

        final groupUsed = dayGroups[i]![s.unit.group] ?? 0;
        if (groupUsed + s.durationMin > target * 0.6) continue;

        final lastGroup =
            daySlots[i]!.isEmpty ? null : daySlots[i]!.last.unit.group;
        if (lastGroup == s.unit.group) continue;

        if (dayLoad[i]! < bestScore) {
          bestScore = dayLoad[i]!;
          best = i;
        }
      }

      if (best == null) {
        for (final i in activeIdx) {
          if (dayLoad[i]! < bestScore) {
            bestScore = dayLoad[i]!;
            best = i;
          }
        }
      }

      if (best != null) {
        daySlots[best]!.add(s);
        dayLoad[best] = dayLoad[best]! + s.durationMin;
        dayUnits[best]!.add(s.unit.unitId);
        dayGroups[best]![s.unit.group] =
            (dayGroups[best]![s.unit.group] ?? 0) + s.durationMin;
      }
    }

    for (final i in activeIdx) {
      _adjustDayToTarget(daySlots[i]!, target, slots);
    }

    final days = <DaySchedule>[];
    for (int i = 0; i < 7; i++) {
      final date = weekStart.add(Duration(days: i));
      final n = PersianDate.getWeekDayName(date);

      if (!activeIdx.contains(i)) {
        days.add(DaySchedule(
            dayName: n, dayIndex: i, date: date, blocks: []));
        continue;
      }

      final daySlotsList = daySlots[i] ?? [];
      final isSchoolDay = answers.hasSchool &&
          !_isInHoliday(date) &&
          (n == 'شنبه' ||
              n == 'یکشنبه' ||
              n == 'دوشنبه' ||
              n == 'سه‌شنبه' ||
              n == 'چهارشنبه');

      _sortSlots(daySlotsList, isSchoolDay: isSchoolDay);
      _preventConsecutiveSameLesson(daySlotsList);

      final learningSlots = <_Slot>[];
      final practiceSlots = <_Slot>[];
      final reviewSlots = <_Slot>[];
      for (final s in daySlotsList) {
        switch (s.kind) {
          case _Kind.learning:
            learningSlots.add(s);
            break;
          case _Kind.practice:
            practiceSlots.add(s);
            break;
          case _Kind.review:
            reviewSlots.add(s);
            break;
        }
      }
      daySlotsList
        ..clear()
        ..addAll(learningSlots)
        ..addAll(practiceSlots)
        ..addAll(reviewSlots);

      final blocks = _assignTimes(
        daySlotsList,
        isSchoolDay: isSchoolDay,
      );

      final thisDay = DateTime(date.year, date.month, date.day);
      final daysToExam = examDay.difference(thisDay).inDays;

      if (daysToExam >= 0 && daysToExam <= 3) {
        days.add(DaySchedule(
          dayName: n,
          dayIndex: i,
          date: date,
          blocks: [],
        ));
        continue;
      }

      days.add(DaySchedule(
        dayName: n,
        dayIndex: i,
        date: date,
        blocks: blocks,
      ));
    }
    return days;
  }

  // ==========================================================
  //              تنظیم روز برای رسیدن به هدف
  // ==========================================================
  void _adjustDayToTarget(
    List<_Slot> slots,
    int target,
    List<_Slot> pool,
  ) {
    if (slots.isEmpty) return;

    final minSessions = _minSessionsForDay;

    // ⚡ مرحله ۰: اطمینان از تعداد کافی جلسه
    int loops0 = 0;
    while (slots.length < minSessions && loops0 < 10) {
      loops0++;
      int idx = -1;
      int maxDur = 0;
      for (int i = 0; i < slots.length; i++) {
        if (slots[i].durationMin > maxDur) {
          maxDur = slots[i].durationMin;
          idx = i;
        }
      }
      if (idx < 0) break;
      final s = slots[idx];
      final minD = _minDurationForKind(s.unit.group, s.kind);
      final half1 = _roundTo15(s.durationMin / 2);
      final half2 = s.durationMin - half1;
      if (half1 >= minD && half2 >= minD) {
        slots[idx] = s.copyWith(durationMin: half1);
        slots.insert(
          idx + 1,
          _Slot(
            unit: s.unit,
            durationMin: half2,
            kind: s.kind,
            partNumber: s.partNumber,
          ),
        );
      } else {
        slots.insert(
          idx + 1,
          _Slot(
            unit: s.unit,
            durationMin: minD,
            kind: s.kind,
            partNumber: s.partNumber,
          ),
        );
      }
    }

    // ⚡ حالا adjust به هدف
    int total = slots.fold<int>(0, (s, sl) => s + sl.durationMin);
    int diff = target - total;
    if (diff == 0) return;

    // ============ اضافه کردن ============
    if (diff > 0) {
      int safety = 0;
      while (diff >= 15 && safety < 100) {
        safety++;
        bool any = false;
        for (int i = 0; i < slots.length && diff >= 15; i++) {
          final cur = slots[i].durationMin;
          final cap = slots[i].kind == _Kind.learning
              ? _maxLearningMinutes
              : _maxSessionMinutes;
          if (cur >= cap) continue;
          final space = cap - cur;
          final add = space < diff ? space : diff;
          final add15 = (add ~/ 15) * 15;
          if (add15 <= 0) continue;
          slots[i] = slots[i].copyWith(durationMin: cur + add15);
          diff -= add15;
          any = true;
        }
        if (!any) break;
      }
    }
    // ============ کم کردن ============
    else {
      int toRemove = -diff;
      int safety = 0;
      while (toRemove >= 15 && safety < 100) {
        safety++;
        bool any = false;
        for (int i = slots.length - 1; i >= 0 && toRemove >= 15; i--) {
          final cur = slots[i].durationMin;
          final minD = _minDurationForKind(slots[i].unit.group, slots[i].kind);
          if (cur <= minD) continue;
          final maxRem = cur - minD;
          final rem = maxRem < toRemove ? maxRem : toRemove;
          final rem15 = (rem ~/ 15) * 15;
          if (rem15 <= 0) continue;
          slots[i] = slots[i].copyWith(durationMin: cur - rem15);
          toRemove -= rem15;
          any = true;
        }
        if (!any) break;
      }
    }
  }

  void _sortSlots(List<_Slot> slots, {bool isSchoolDay = false}) {
    final heavyFirst = answers.timeOfDay == 'morning' ||
        (answers.timeOfDay == 'afternoon' && isSchoolDay);

    slots.sort((a, b) {
      final k1 = _kOrder(a.kind);
      final k2 = _kOrder(b.kind);
      if (k1 != k2) return k1.compareTo(k2);

      final p1 = _pOrder(a.unit.priority);
      final p2 = _pOrder(b.unit.priority);
      if (p1 != p2) {
        return heavyFirst ? p1.compareTo(p2) : p2.compareTo(p1);
      }

      final l = a.unit.lessonId.compareTo(b.unit.lessonId);
      if (l != 0) return l;

      final u = _compareUnitIds(a.unit.unitId, b.unit.unitId);
      if (u != 0) return u;

      return a.partNumber.compareTo(b.partNumber);
    });
  }

  void _preventConsecutiveSameLesson(List<_Slot> slots) {
    if (slots.length < 2) return;

    for (int i = 1; i < slots.length; i++) {
      if (slots[i].unit.lessonId != slots[i - 1].unit.lessonId) continue;
      if (slots[i].kind != slots[i - 1].kind) continue;

      int? swapIdx;
      for (int j = i + 1; j < slots.length; j++) {
        if (slots[j].kind != slots[i].kind) continue;
        if (slots[j].unit.lessonId != slots[i - 1].unit.lessonId) {
          swapIdx = j;
          break;
        }
      }

      if (swapIdx == null) continue;

      final tmp = slots[i];
      slots[i] = slots[swapIdx];
      slots[swapIdx] = tmp;
    }
  }

  int _pOrder(BlockPriority p) {
    switch (p) {
      case BlockPriority.high:
        return 0;
      case BlockPriority.medium:
        return 1;
      case BlockPriority.low:
        return 2;
    }
  }

  int _kOrder(_Kind k) {
    switch (k) {
      case _Kind.learning:
        return 0;
      case _Kind.practice:
        return 1;
      case _Kind.review:
        return 2;
    }
  }

  // ==========================================================
  //              زمان‌بندی بلوک‌ها
  // ==========================================================
  List<StudyBlock> _assignTimes(
    List<_Slot> slots, {
    bool isSchoolDay = false,
  }) {
    final out = <StudyBlock>[];
    if (slots.isEmpty) return out;

    int cur = _roundTo15(_startMinForDay(isSchoolDay));
    final softMax = _maxEndMinForDay(isSchoolDay);
    final maxEnd = softMax + 60;

    final useLunch = !isSchoolDay;
    const lunchStart = 13 * 60;
    final lunchEnd = (answers.timeOfDay == 'night' && !isSchoolDay)
        ? 16 * 60
        : 15 * 60;

    const dinnerStart = 21 * 60;
    const dinnerEnd = 21 * 60 + 30;

    int consecutive = 0;
    int lastEndMin = -1;

    for (int i = 0; i < slots.length; i++) {
      final s = slots[i];
      int d = _roundTo15(s.durationMin);
      final minD = _minDurationFor(s.unit.group);
      if (d < minD) d = minD;

      // ⚡ استفاده‌ی صحیح از _Kind.learning
      final cap = s.kind == _Kind.learning
          ? _maxLearningMinutes
          : _maxSessionMinutes;
      if (d > cap) d = cap;

      if (useLunch) {
        if (cur < lunchEnd && cur + d > lunchStart) {
          cur = lunchEnd;
          consecutive = 0;
        }
        if (cur >= lunchStart && cur < lunchEnd) {
          cur = lunchEnd;
          consecutive = 0;
        }
      }

      if (cur < dinnerStart && cur + d > dinnerStart) {
        final spaceBefore = dinnerStart - cur;
        if (spaceBefore >= 45) {
          int newD = _roundTo15(spaceBefore);
          if (newD > _maxSessionMinutes) newD = _maxSessionMinutes;
          d = newD;
        } else if (spaceBefore >= 30) {
          d = 30;
        } else {
          cur = dinnerEnd;
          consecutive = 0;
        }
      }
      if (cur >= dinnerStart && cur < dinnerEnd) {
        cur = dinnerEnd;
        consecutive = 0;
      }

      if (cur + d > maxEnd) break;

      if (out.isNotEmpty && lastEndMin >= 0) {
        final gap = cur - lastEndMin;
        if (gap >= 15) {
          out.add(StudyBlock(
            timeStart: _mToT(lastEndMin),
            timeEnd: _mToT(cur),
            lessonId: '_break',
            lessonName: _breakLabel(lastEndMin, gap),
            durationMinutes: gap,
            color: Colors.transparent,
            priority: BlockPriority.low,
            isBreak: true,
            kind: 'break',
          ));
        }
      }

      out.add(StudyBlock(
        timeStart: _mToT(cur),
        timeEnd: _mToT(cur + d),
        lessonId: s.unit.lessonId,
        lessonName: s.unit.lessonName,
        unitId: s.unit.unitId,
        unitName: s.unit.unitName,
        durationMinutes: d,
        color: s.unit.color,
        priority: s.unit.priority,
        kind: s.kind.name,
        partNumber: 0,
      ));

      lastEndMin = cur + d;
      cur += d;
      consecutive += d;

      if (i < slots.length - 1) {
        final br = consecutive >= 120 ? 30 : 15;
        if (consecutive >= 120) consecutive = 0;
        cur += br;
      }
    }

    return out;
  }

  String _breakLabel(int startMin, int durMin) {
    if (startMin >= 13 * 60 && startMin < 15 * 60 && durMin >= 30) {
      return 'ناهار';
    }
    if (startMin >= 21 * 60 && startMin < 21 * 60 + 30 && durMin >= 30) {
      return 'شام';
    }
    return 'استراحت';
  }

  // ==========================================================
  //              Helpers
  // ==========================================================
  DateTime _getStartDate() {
    if (answers.startDate != null) {
      final d = answers.startDate!;
      return DateTime(d.year, d.month, d.day);
    }
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }
  int _calculateReviewWeeks(int m) {
    if (m <= 3) return 0;
    if (m <= 6) return 2;
    if (m <= 9) return 3;
    return 4;
  }

  List<String> _getWeekDays(DateTime weekStart) {
    const all = [
      'شنبه',
      'یکشنبه',
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنجشنبه',
      'جمعه'
    ];

    final weekEnd = weekStart.add(const Duration(days: 6));
    if (_isInHoliday(weekStart) || _isInHoliday(weekEnd)) {
      return all;
    }

    switch (answers.daysPerWeek) {
      case 3:
        return ['شنبه', 'دوشنبه', 'چهارشنبه'];
      case 5:
        return ['شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه'];
      case 7:
        return all;
      default:
        return ['شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه'];
    }
  }

  bool _isInHoliday(DateTime date) {
    final p = PersianDate.fromDateTime(date);
    final monthName = p.monthName;
    final day = p.day;

    if (monthName == 'اسفند' && day >= 29) return true;
    if (monthName == 'فروردین' && day <= 13) return true;

    if (monthName == 'خرداد' && day >= 30) return true;
    if (monthName == 'تیر') return true;
    if (monthName == 'مرداد') return true;

    return false;
  }

  Color _color(LessonGroup g) {
    switch (g) {
      case LessonGroup.technical:
        return const Color(0xFF8B5CF6);
      case LessonGroup.basic:
        return const Color(0xFF06B6D4);
      case LessonGroup.general:
        return const Color(0xFF10B981);
      case LessonGroup.nonTechnical:
        return const Color(0xFFF59E0B);
    }
  }

  BlockPriority _priority(LessonGroup g) {
    if (g == LessonGroup.technical) return BlockPriority.high;
    if (g == LessonGroup.basic) return BlockPriority.medium;
    return BlockPriority.low;
  }

  int _startMinForDay(bool isSchoolDay) {
    if (isSchoolDay) {
      return 16 * 60;
    }

    switch (answers.timeOfDay) {
      case 'morning':
        return 7 * 60;
      case 'afternoon':
        return 10 * 60;
      case 'night':
        return 11 * 60;
      default:
        return 10 * 60;
    }
  }

  int _maxEndMinForDay(bool isSchoolDay) {
    if (isSchoolDay) {
      switch (answers.timeOfDay) {
        case 'morning':
          return 22 * 60 + 30;
        case 'afternoon':
          return 23 * 60;
        case 'night':
          return 25 * 60;
        default:
          return 23 * 60;
      }
    }

    switch (answers.timeOfDay) {
      case 'morning':
        return 22 * 60 + 30;
      case 'afternoon':
        return 23 * 60;
      case 'night':
        return 25 * 60;
      default:
        return 23 * 60;
    }
  }

  int _roundTo15(num m) => (m / 15).round() * 15;

  /// ⚡ حداکثر مدت جلسه (داینامیک، همیشه مضرب ۱۵)
  int get _maxSessionMinutes {
    final raw = (answers.hoursPerDay * 12).round().clamp(60, 105);
    return _roundTo15(raw);
  }

  /// ⚡ حداکثر مدت جلسه‌ی یادگیری (همیشه مضرب ۱۵)
  int get _maxLearningMinutes {
    final raw = (_maxSessionMinutes * 1.3).round().clamp(60, 135);
    return _roundTo15(raw);
  }
  /// ⚡ حداقل تعداد جلسه در روز بر اساس ساعت مطالعه
  int get _minSessionsForDay {
    final h = answers.hoursPerDay;
    if (h <= 5) return 4;
    if (h <= 7) return 5;
    return 6;
  }
  int _minDurationFor(String group) {
    if (group == 'technical') return 60;
    if (group == 'basic') return 45;
    return 30;
  }

  /// ⚡ حداقل مدت برای هر نوع (برای split هوشمند)
  int _minDurationForKind(String group, _Kind kind) {
    if (kind == _Kind.learning) {
      if (group == 'technical') return 60;
      if (group == 'basic') return 45;
      return 30;
    }
    if (kind == _Kind.practice) {
      if (group == 'technical') return 45;
      if (group == 'basic') return 30;
      return 30;
    }
    return 30;
  }

  String _toPersianNum(int n) {
    const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((d) => digits[int.parse(d)]).join();
  }

  String _mToT(int m) {
    final h = (m ~/ 60) % 24;
    final mm = m % 60;
    return '${h.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}';
  }
}

// ==========================================================
//              کلاس‌های کمکی
// ==========================================================
enum _Kind { learning, practice, review }

class _CycleSpec {
  final int offsetWeeks;
  final double weight;
  final _Kind kind;
  const _CycleSpec(this.offsetWeeks, this.weight, this.kind);
}

class _Unit {
  final String lessonId;
  final String lessonName;
  final String unitId;
  final String unitName;
  final String group;
  final BlockPriority priority;
  final UnitPriority unitPriority;
  final Color color;
  final int naturalMin;
  int startWeek;

  _Unit({
    required this.lessonId,
    required this.lessonName,
    required this.unitId,
    required this.unitName,
    required this.group,
    required this.priority,
    required this.unitPriority,
    required this.color,
    required this.naturalMin,
    this.startWeek = 0,
  });
}

class _Slot {
  final _Unit unit;
  final int durationMin;
  final _Kind kind;
  int partNumber;

  _Slot({
    required this.unit,
    required this.durationMin,
    required this.kind,
    this.partNumber = 0,
  });

  _Slot copyWith({int? durationMin}) => _Slot(
        unit: unit,
        durationMin: durationMin ?? this.durationMin,
        kind: kind,
        partNumber: partNumber,
      );
}