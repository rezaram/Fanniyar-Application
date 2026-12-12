import '../schedule/models/catchup_analysis.dart';
import '../schedule/models/day_schedule.dart';
import '../schedule/models/missed_session.dart';
import '../schedule/models/schedule_plan.dart';
import '../schedule/models/study_block.dart';
import 'done_blocks_service.dart';

class SmartCatchupService {
  /// تحلیل هوشمند: برای هر زنجیره‌ی learning، missed ها رو بازگردانی و
  /// آخر زنجیره رو قربانی کن
  static CatchupAnalysis analyze({
    required SchedulePlan plan,
    required List<MissedSession> missedSessions,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // فقط learningها رو در نظر بگیر
    final learningMissed =
        missedSessions.where((s) => s.block.kind == 'learning').toList();

    // گروه‌بندی missed بر اساس unitId
    final missedByUnit = <String, List<MissedSession>>{};
    for (final s in learningMissed) {
      final unitId = s.block.unitId ?? '';
      if (unitId.isEmpty) continue;
      missedByUnit.putIfAbsent(unitId, () => []).add(s);
    }

    final restores = <CatchupDecision>[];
    final drops = <CatchupDecision>[];

    // برای هر unit
    for (final entry in missedByUnit.entries) {
      final unitId = entry.key;
      final missedList = List<MissedSession>.from(entry.value)
        ..sort((a, b) {
          if (a.date != b.date) return a.date.compareTo(b.date);
          return a.block.partNumber.compareTo(b.block.partNumber);
        });

      // پیدا کردن future learning slots این unit
      final futureSlots = <_FutureSlot>[];
      for (final week in plan.weeks) {
        for (final day in week.days) {
          if (day.isRestDay) continue;
          final dayDate =
              DateTime(day.date.year, day.date.month, day.date.day);
          if (!dayDate.isAfter(today)) continue;

          for (final block in day.blocks) {
            if (block.isBreak) continue;
            if (block.kind != 'learning') continue;
            if (block.unitId != unitId) continue;

            futureSlots.add(_FutureSlot(
              date: day.date,
              block: block,
              day: day,
            ));
          }
        }
      }

      futureSlots.sort((a, b) => a.date.compareTo(b.date));

      // تعداد قربانی = min(missed, future)
      final count =
          missedList.length < futureSlots.length
              ? missedList.length
              : futureSlots.length;

      for (int i = 0; i < count; i++) {
        final missed = missedList[i];
        final slot = futureSlots[i];

        // restore: missed → اسلات جدید
        restores.add(CatchupDecision(
          unitId: unitId,
          lessonName: missed.block.lessonName,
          unitName: missed.block.unitName ?? '',
          partNumber: missed.block.partNumber,
          durationMinutes: missed.block.durationMinutes,
          type: CatchupDecisionType.restore,
          missedBlockId: makeBlockId(
            date: missed.date,
            unitId: missed.block.unitId,
            kind: missed.block.kind,
            partNumber: missed.block.partNumber,
          ),
          missedOriginalDate: missed.date,
          targetDate: slot.date,
        ));

        // drop: صاحب قبلی اسلات قربانی میشه
        drops.add(CatchupDecision(
          unitId: unitId,
          lessonName: slot.block.lessonName,
          unitName: slot.block.unitName ?? '',
          partNumber: slot.block.partNumber,
          durationMinutes: slot.block.durationMinutes,
          type: CatchupDecisionType.drop,
          droppedBlockId: makeBlockId(
            date: slot.date,
            unitId: slot.block.unitId,
            kind: slot.block.kind,
            partNumber: slot.block.partNumber,
          ),
          droppedOriginalDate: slot.date,
        ));
      }
    }

    // pending: missed هایی که restore نشدن (چون future کافی نبود)
    final pending = <CatchupDecision>[];
    for (final s in learningMissed) {
      final id = makeBlockId(
        date: s.date,
        unitId: s.block.unitId,
        kind: s.block.kind,
        partNumber: s.block.partNumber,
      );
      final isRestored = restores.any((r) => r.missedBlockId == id);
      if (!isRestored) {
        pending.add(CatchupDecision(
          unitId: s.block.unitId ?? '',
          lessonName: s.block.lessonName,
          unitName: s.block.unitName ?? '',
          partNumber: s.block.partNumber,
          durationMinutes: s.block.durationMinutes,
          type: CatchupDecisionType.restore,
          missedBlockId: id,
          missedOriginalDate: s.date,
        ));
      }
    }

    return CatchupAnalysis(
      restores: restores,
      drops: drops,
      pending: pending,
    );
  }
}

class _FutureSlot {
  final DateTime date;
  final StudyBlock block;
  final DaySchedule day;

  _FutureSlot({
    required this.date,
    required this.block,
    required this.day,
  });
}