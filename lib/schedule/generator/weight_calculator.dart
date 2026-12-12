import '../../curriculum.dart';
import '../models/user_answers.dart';

/// محاسبه‌ی وزن‌ها برای توزیع زمان
/// 
/// فرمول اصلی:
/// وزن گروه = ضریب گروه × ضریب ضعف × ضریب هدف
class WeightCalculator {
  final UserAnswers answers;
  final double? totalHoursOverride;

  WeightCalculator(this.answers, {this.totalHoursOverride});

  /// ساعت کل (با امکان override)
  double get _totalHours => totalHoursOverride ?? answers.totalHours;

  // ==========================================================
  //              محاسبه‌ی وزن گروه‌ها
  // ==========================================================

  /// وزن هر گروه (تخصصی، پایه، عمومی، غیرفنی)
  Map<LessonGroup, double> calculateGroupWeights() {
    final weights = <LessonGroup, double>{};

    for (final group in answers.selectedGroups) {
      weights[group] = _groupWeight(group);
    }

    return weights;
  }

  /// وزن یه گروه خاص
  double _groupWeight(LessonGroup group) {
    final coefficient = _groupCoefficient(group);
    final weakness = _weaknessMultiplier(group);
    final goal = answers.goalMultiplier(group);

    return coefficient * weakness * goal;
  }

  /// ضریب هر گروه (ثابت)
  double _groupCoefficient(LessonGroup group) {
    switch (group) {
      case LessonGroup.technical:
        return 12.0;
      case LessonGroup.basic:
        return 6.0;
      case LessonGroup.general:
        return 3.0;
      case LessonGroup.nonTechnical:
        return 3.0;
    }
  }

  /// ضریب ضعف کاربر
  double _weaknessMultiplier(LessonGroup group) {
    final strength = answers.groupStrengths[group];
    if (strength == null) return 2.0; // پیش‌فرض: متوسط

    switch (strength) {
      case UnitPriority.last:
        return 3.0; // ضعیف
      case UnitPriority.normal:
        return 2.0; // متوسط
      case UnitPriority.first:
        return 1.0; // خوب
    }
  }

  // ==========================================================
  //              توزیع زمان بین گروه‌ها
  // ==========================================================

  /// سهم هر گروه از زمان کل (ساعت)
  Map<LessonGroup, double> distributeTimeByGroup({
    double? overrideTotalHours,
  }) {
    final weights = calculateGroupWeights();
    final totalWeight = weights.values.reduce((a, b) => a + b);

    if (totalWeight == 0) return {};

    final totalTime = overrideTotalHours ?? _totalHours;

    final distribution = <LessonGroup, double>{};
    for (final entry in weights.entries) {
      distribution[entry.key] = (entry.value / totalWeight) * totalTime;
    }

    return distribution;
  }

  // ==========================================================
  //              توزیع زمان بین کتاب‌ها
  // ==========================================================

  /// سهم هر کتاب از گروهش (ساعت)
  Map<String, double> distributeTimeByLesson(
    Map<LessonGroup, double> groupTime,
  ) {
    final lessonsTime = <String, double>{};

    final allLessons = getLessonsForField(answers.field);
final selectedLessons = allLessons
    .where((l) => answers.selectedLessons.contains(l.id)) // 🆕
    .toList();

    // گروه‌بندی درس‌ها بر اساس گروه
    final lessonsByGroup = <LessonGroup, List<Lesson>>{};
    for (final lesson in selectedLessons) {
      lessonsByGroup.putIfAbsent(lesson.group, () => []).add(lesson);
    }

    // تقسیم زمان هر گروه بین کتاب‌هاش
    for (final entry in lessonsByGroup.entries) {
      final group = entry.key;
      final lessons = entry.value;
      final groupTimeHours = groupTime[group] ?? 0;

      if (lessons.isEmpty) continue;

      final timePerLesson = groupTimeHours / lessons.length;

      for (final lesson in lessons) {
        lessonsTime[lesson.id] = timePerLesson;
      }
    }

    return lessonsTime;
  }

  // ==========================================================
  //              توزیع زمان بین پودمان‌ها
  // ==========================================================

  /// سهم هر پودمان از کتابش (ساعت)
  Map<String, double> distributeTimeByUnit({
    required Lesson lesson,
    required double lessonTimeHours,
  }) {
    final unitsTime = <String, double>{};
    final units = lesson.units;

    if (units.isEmpty) return unitsTime;

    // محاسبه‌ی وزن هر پودمان
    final unitWeights = <String, double>{};
    double totalWeight = 0;

    for (final unit in units) {
      final weight = _unitWeightMultiplier(unit.priority);
      unitWeights[unit.id] = weight;
      totalWeight += weight;
    }

    // نرمال‌سازی
    for (final unit in units) {
      final weight = unitWeights[unit.id] ?? 1;
      unitsTime[unit.id] =
          (weight / totalWeight) * lessonTimeHours;
    }

    return unitsTime;
  }

  /// ضریب اولویت پودمان
  double _unitWeightMultiplier(UnitPriority priority) {
    switch (priority) {
      case UnitPriority.first:
        return 1.3;
      case UnitPriority.normal:
        return 1.0;
      case UnitPriority.last:
        return 0.7;
    }
  }

  // ==========================================================
  //              چیدمان هفته (اختیاری)
  // ==========================================================

  /// ترتیب کتاب‌ها بر اساس اولویت
  List<Lesson> sortLessonsByPriority() {
    final allLessons = getLessonsForField(answers.field);
final selected = allLessons 
    .where((l) => answers.selectedLessons.contains(l.id)) // 🆕
    .toList();

    selected.sort((a, b) {
      final strengthA = _weaknessMultiplier(a.group);
      final strengthB = _weaknessMultiplier(b.group);

      if (strengthA != strengthB) {
        return strengthB.compareTo(strengthA);
      }

      final coefA = _groupCoefficient(a.group);
      final coefB = _groupCoefficient(b.group);

      return coefB.compareTo(coefA);
    });

    return selected;
  }
}