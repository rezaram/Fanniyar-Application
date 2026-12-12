import 'week_schedule.dart';

/// برنامه‌ی کامل کاربر (چند هفته یا چند ماه)
class SchedulePlan {
  /// تاریخ کنکور
  final DateTime examDate;

  /// تاریخ شروع (امروز)
  final DateTime startDate;

  /// کل هفته‌ها
  final int totalWeeks;

  /// هفته‌های یادگیری (پودمان جدید)
  final int learningWeeks;

  /// هفته‌های جمع‌بندی (مرور)
  final int reviewWeeks;

  /// برنامه‌ی هر هفته
  final List<WeekSchedule> weeks;

  /// تاریخ ساخت
  final DateTime createdAt;

  /// ⚡ هشدار (اگه وقت کمه)
  final String? warning;

  const SchedulePlan({
    required this.examDate,
    required this.startDate,
    required this.totalWeeks,
    required this.learningWeeks,
    required this.reviewWeeks,
    required this.weeks,
    required this.createdAt,
    this.warning,
  });

  /// تعداد ماه‌های باقی‌مونده
  int get monthsRemaining {
    final diff = examDate.difference(startDate).inDays;
    return (diff / 30).floor();
  }

  /// تاریخ پایان برنامه (آخرین هفته)
  DateTime get endDate {
    return startDate.add(Duration(days: totalWeeks * 7));
  }

  /// هفته‌ی فعلی (بر اساس تاریخ امروز)
  int get currentWeekIndex {
    final now = DateTime.now();
    final diff = now.difference(startDate).inDays;
    final weekIdx = (diff / 7).floor();
    if (weekIdx < 0) return 0;
    if (weekIdx >= totalWeeks) return totalWeeks - 1;
    return weekIdx;
  }

  /// کل بلوک‌های انجام‌شده
  int get totalDone => weeks.fold(0, (sum, w) => sum + w.totalDone);

  /// کل بلوک‌ها
  int get totalBlocks => weeks.fold(0, (sum, w) => sum + w.totalBlocks);

  /// درصد پیشرفت کل
  double get progress => totalBlocks == 0 ? 0 : totalDone / totalBlocks;

  /// کپی با تغییرات
  SchedulePlan copyWith({
    DateTime? examDate,
    DateTime? startDate,
    int? totalWeeks,
    int? learningWeeks,
    int? reviewWeeks,
    List<WeekSchedule>? weeks,
    DateTime? createdAt,
    String? warning,
    bool clearWarning = false,   // ⚡ برای پاک کردن warning
  }) {
    return SchedulePlan(
      examDate: examDate ?? this.examDate,
      startDate: startDate ?? this.startDate,
      totalWeeks: totalWeeks ?? this.totalWeeks,
      learningWeeks: learningWeeks ?? this.learningWeeks,
      reviewWeeks: reviewWeeks ?? this.reviewWeeks,
      weeks: weeks ?? this.weeks,
      createdAt: createdAt ?? this.createdAt,
      warning: clearWarning ? null : (warning ?? this.warning),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'examDate': examDate.toIso8601String(),
      'startDate': startDate.toIso8601String(),
      'totalWeeks': totalWeeks,
      'learningWeeks': learningWeeks,
      'reviewWeeks': reviewWeeks,
      'weeks': weeks.map((w) => w.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'warning': warning,   // ⚡ جدید
    };
  }

  factory SchedulePlan.fromJson(Map<String, dynamic> json) {
    return SchedulePlan(
      examDate: DateTime.parse(json['examDate'] as String),
      startDate: DateTime.parse(json['startDate'] as String),
      totalWeeks: json['totalWeeks'] as int,
      learningWeeks: json['learningWeeks'] as int,
      reviewWeeks: json['reviewWeeks'] as int,
      weeks: (json['weeks'] as List)
          .map((e) => WeekSchedule.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      warning: json['warning'] as String?,   // ⚡ جدید
    );
  }
}