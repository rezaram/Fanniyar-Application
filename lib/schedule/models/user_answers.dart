import '../../curriculum.dart';

/// پاسخ‌های کاربر به پرسشنامه
class UserAnswers {
  final String goal;
  final int monthsAvailable;
  final Set<String> selectedLessons; // 🆕 به جای selectedGroups
  final String timeOfDay;
  final double hoursPerDay;
  final int daysPerWeek;
  final Map<LessonGroup, UnitPriority> groupStrengths;
  final String grade;
  final String field;
  final bool hasSchool;
  final DateTime? startDate;

  const UserAnswers({
    required this.goal,
    required this.monthsAvailable,
    required this.selectedLessons, // 🆕
    required this.timeOfDay,
    required this.hoursPerDay,
    required this.daysPerWeek,
    required this.groupStrengths,
    required this.grade,
    required this.field,
    this.hasSchool = false,
    this.startDate,
  });

  // ==========================================================
  //              🆕 Getter — سازگاری با کد قدیمی
  // ==========================================================
  /// ⚡ خودکار از selectedLessons محاسبه می‌شه
  /// الگوریتم قدیمی که از selectedGroups استفاده می‌کنه، بدون تغییر کار می‌کنه
  Set<LessonGroup> get selectedGroups {
    final all = getLessonsForField(field);
    final result = <LessonGroup>{};
    for (final l in all) {
      if (selectedLessons.contains(l.id)) result.add(l.group);
    }
    return result;
  }

  // ==========================================================
  //              Getterهای قبلی (بدون تغییر)
  // ==========================================================
  int get totalWeeks {
    switch (monthsAvailable) {
      case 1:
        return 4;
      case 3:
        return 12;
      case 6:
        return 24;
      case 12:
        return 52;
      default:
        return 4;
    }
  }

  double get totalHours => hoursPerDay * daysPerWeek * totalWeeks;

  bool get isKonkur => goal == 'konkur';

  double goalMultiplier(LessonGroup group) {
    if (!isKonkur) return 1.0;

    switch (group) {
      case LessonGroup.technical:
        return 1.5;
      case LessonGroup.basic:
        return 1.3;
      case LessonGroup.general:
        return 1.0;
      case LessonGroup.nonTechnical:
        return 0.8;
    }
  }

  // ==========================================================
  //              JSON
  // ==========================================================
  Map<String, dynamic> toJson() {
    return {
      'goal': goal,
      'monthsAvailable': monthsAvailable,
      'selectedLessons': selectedLessons.toList(), // 🆕
      'timeOfDay': timeOfDay,
      'hoursPerDay': hoursPerDay,
      'daysPerWeek': daysPerWeek,
      'groupStrengths': groupStrengths.map(
        (k, v) => MapEntry(k.name, v.name),
      ),
      'grade': grade,
      'field': field,
      'hasSchool': hasSchool,
      'startDate': startDate?.toIso8601String(),
    };
  }

  factory UserAnswers.fromJson(Map<String, dynamic> json) {
    final field = json['field'] as String? ?? 'شبکه و نرم‌افزار';

    // 🆕 سازگاری با نسخه‌ی قدیمی (اگه selectedLessons نبود، از selectedGroups بساز)
    Set<String> lessons;
    if (json.containsKey('selectedLessons')) {
      lessons = (json['selectedLessons'] as List).cast<String>().toSet();
    } else if (json.containsKey('selectedGroups')) {
      final oldGroups = (json['selectedGroups'] as List)
          .map((g) => LessonGroup.values.firstWhere(
                (lg) => lg.name == g,
                orElse: () => LessonGroup.technical,
              ))
          .toSet();
      final allLessons = getLessonsForField(field);
      lessons = allLessons
          .where((l) => oldGroups.contains(l.group))
          .map((l) => l.id)
          .toSet();
    } else {
      lessons = {};
    }

    final strengthsRaw =
        (json['groupStrengths'] as Map).cast<String, dynamic>();
    final strengths = <LessonGroup, UnitPriority>{};
    for (final entry in strengthsRaw.entries) {
      final group = LessonGroup.values.firstWhere(
        (lg) => lg.name == entry.key,
        orElse: () => LessonGroup.technical,
      );
      final priority = UnitPriority.values.firstWhere(
        (up) => up.name == entry.value,
        orElse: () => UnitPriority.normal,
      );
      strengths[group] = priority;
    }

    return UserAnswers(
      goal: json['goal'] as String? ?? 'konkur',
      monthsAvailable: json['monthsAvailable'] as int? ?? 3,
      selectedLessons: lessons, // 🆕
      timeOfDay: json['timeOfDay'] as String? ?? 'morning',
      hoursPerDay: (json['hoursPerDay'] as num?)?.toDouble() ?? 4.0,
      daysPerWeek: json['daysPerWeek'] as int? ?? 5,
      groupStrengths: strengths,
      grade: json['grade'] as String? ?? 'دوازدهم',
      field: field,
      hasSchool: json['hasSchool'] as bool? ?? false,
      startDate: json['startDate'] != null
          ? DateTime.parse(json['startDate'] as String)
          : null,
    );
  }
}