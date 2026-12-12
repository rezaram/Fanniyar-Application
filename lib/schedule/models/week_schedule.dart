import 'day_schedule.dart';

/// برنامه‌ی یه هفته
class WeekSchedule {
  /// شماره‌ی هفته (۱، ۲، ۳، ...)
  final int weekNumber;

  /// تعداد کل هفته‌ها
  final int totalWeeks;

  /// تاریخ شروع هفته (میلادی)
  final DateTime startDate;

  /// تاریخ پایان هفته (میلادی)
  final DateTime endDate;

  /// آیا هفته‌ی جمع‌بندی هست؟
  final bool isReview;

  /// روزها
  final List<DaySchedule> days;

  /// تاریخ ساخت
  final DateTime createdAt;

  const WeekSchedule({
    required this.weekNumber,
    required this.totalWeeks,
    required this.startDate,
    required this.endDate,
    this.isReview = false,
    required this.days,
    required this.createdAt,
  });

  /// تعداد بلوک‌های انجام‌شده
  int get totalDone => days.fold(0, (sum, d) => sum + d.doneCount);

  /// تعداد کل بلوک‌ها
  int get totalBlocks => days.fold(0, (sum, d) => sum + d.blocks.length);

  /// درصد پیشرفت کلی
  double get progress => totalBlocks == 0 ? 0 : totalDone / totalBlocks;

  /// روزهای فعال
  int get activeDays => days.where((d) => !d.isRestDay).length;

  /// مدت کل هفته (دقیقه)
  int get totalMinutes =>
      days.fold(0, (sum, d) => sum + d.totalMinutes);

  /// کپی با تغییرات
  WeekSchedule copyWith({
    int? weekNumber,
    int? totalWeeks,
    DateTime? startDate,
    DateTime? endDate,
    bool? isReview,
    List<DaySchedule>? days,
    DateTime? createdAt,
  }) {
    return WeekSchedule(
      weekNumber: weekNumber ?? this.weekNumber,
      totalWeeks: totalWeeks ?? this.totalWeeks,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isReview: isReview ?? this.isReview,
      days: days ?? this.days,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekNumber': weekNumber,
      'totalWeeks': totalWeeks,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'isReview': isReview,
      'days': days.map((d) => d.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory WeekSchedule.fromJson(Map<String, dynamic> json) {
    return WeekSchedule(
      weekNumber: json['weekNumber'] as int,
      totalWeeks: json['totalWeeks'] as int,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      isReview: json['isReview'] as bool? ?? false,
      days: (json['days'] as List)
          .map((e) => DaySchedule.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}