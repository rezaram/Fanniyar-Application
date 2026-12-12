  import 'package:flutter/material.dart';
  import '../curriculum.dart';
  import '../schedule/models/schedule_plan.dart';
  import '../schedule/models/user_answers.dart';
  import '../services/done_blocks_service.dart';

  class UnitProgress {
    final String unitId;
    final String unitName;
    final int doneLearnings;
    final int totalLearnings;
    final bool inPlan;

    const UnitProgress({
      required this.unitId,
      required this.unitName,
      required this.doneLearnings,
      required this.totalLearnings,
      required this.inPlan,
    });

    double get progress {
      if (totalLearnings == 0) return 0;
      return doneLearnings / totalLearnings;
    }
  }

  class BookProgress {
    final String lessonId;
    final String bookName;
    final List<UnitProgress> units;

    const BookProgress({
      required this.lessonId,
      required this.bookName,
      required this.units,
    });

    int get totalLearnings =>
        units.fold(0, (s, u) => s + u.totalLearnings);

    int get doneLearnings => units.fold(0, (s, u) => s + u.doneLearnings);

    double get progress {
      if (totalLearnings == 0) return 0;
      return doneLearnings / totalLearnings;
    }
  }

  class GroupProgress {
    final LessonGroup group;
    final List<BookProgress> books;

    const GroupProgress({
      required this.group,
      required this.books,
    });

    int get totalLearnings =>
        books.fold(0, (s, b) => s + b.totalLearnings);

    int get doneLearnings => books.fold(0, (s, b) => s + b.doneLearnings);

    double get progress {
      if (totalLearnings == 0) return 0;
      return doneLearnings / totalLearnings;
    }
  }

  class ProgressService {
    static List<GroupProgress> calculate({
      required SchedulePlan plan,
      required Set<String> doneIds,
      required UserAnswers answers,
    }) {
      // ⚡ شمارش یادگیری‌های هر واحد از روی plan
      final totalByUnit = <String, int>{};
      final doneByUnit = <String, int>{};
      final unitsInPlan = <String>{};

      for (final week in plan.weeks) {
        for (final day in week.days) {
          for (final block in day.blocks) {
            if (block.isBreak) continue;
            if (block.kind != 'learning') continue;
            final unitId = block.unitId ?? '';
            if (unitId.isEmpty) continue;

            unitsInPlan.add(unitId);
            totalByUnit[unitId] = (totalByUnit[unitId] ?? 0) + 1;

            final id = makeBlockId(
              date: day.date,
              unitId: block.unitId,
              kind: block.kind,
              partNumber: block.partNumber,
            );
            if (doneIds.contains(id)) {
              doneByUnit[unitId] = (doneByUnit[unitId] ?? 0) + 1;
            }
          }
        }
      }

      // ⚡ گروه‌بندی کتاب‌ها
      final allLessons = getLessonsForField(answers.field);
      final byGroup = <LessonGroup, List<BookProgress>>{};

      for (final lesson in allLessons) {
  if (!answers.selectedLessons.contains(lesson.id)) continue; // 🆕

        final units = <UnitProgress>[];
        for (final unit in lesson.units) {
          units.add(UnitProgress(
            unitId: unit.id,
            unitName: unit.name,
            doneLearnings: doneByUnit[unit.id] ?? 0,
            totalLearnings: totalByUnit[unit.id] ?? 0,
            inPlan: unitsInPlan.contains(unit.id),
          ));
        }

        byGroup.putIfAbsent(lesson.group, () => []).add(BookProgress(
              lessonId: lesson.id,
              bookName: lesson.bookName,
              units: units,
            ));
      }

      // ⚡ ترتیب گروه‌ها: تخصصی → پایه → عمومی → غیرفنی
      const order = [
        LessonGroup.technical,
        LessonGroup.basic,
        LessonGroup.general,
        LessonGroup.nonTechnical,
      ];

      final result = <GroupProgress>[];
      for (final g in order) {
        if (byGroup.containsKey(g)) {
          result.add(GroupProgress(
            group: g,
            books: byGroup[g]!,
          ));
        }
      }
      return result;
    }
  }