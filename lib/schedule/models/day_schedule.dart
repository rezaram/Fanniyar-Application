import 'study_block.dart';

/// برنامه‌ی یه روز
class DaySchedule {
  /// اسم روز (شنبه، یکشنبه، ...)
  final String dayName;

  /// شماره‌ی روز در هفته (۰ = شنبه)
  final int dayIndex;

  /// تاریخ این روز (میلادی)
  final DateTime date;

  /// بلوک‌های مطالعه
  final List<StudyBlock> blocks;

  const DaySchedule({
    required this.dayName,
    required this.dayIndex,
    required this.date,
    required this.blocks,
  });

  /// آیا روز تعطیله؟
  bool get isRestDay => blocks.isEmpty;

  /// تعداد بلوک‌های انجام‌شده
  int get doneCount => blocks.where((b) => b.isDone).length;

  /// درصد پیشرفت
  double get progress => blocks.isEmpty ? 0 : doneCount / blocks.length;

  /// مدت کل (دقیقه)
  int get totalMinutes =>
      blocks.fold(0, (sum, b) => sum + b.durationMinutes);

  /// کپی با تغییرات
  DaySchedule copyWith({
    String? dayName,
    int? dayIndex,
    DateTime? date,
    List<StudyBlock>? blocks,
  }) {
    return DaySchedule(
      dayName: dayName ?? this.dayName,
      dayIndex: dayIndex ?? this.dayIndex,
      date: date ?? this.date,
      blocks: blocks ?? this.blocks,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dayName': dayName,
      'dayIndex': dayIndex,
      'date': date.toIso8601String(),
      'blocks': blocks.map((b) => b.toJson()).toList(),
    };
  }

  factory DaySchedule.fromJson(Map<String, dynamic> json) {
    return DaySchedule(
      dayName: json['dayName'] as String,
      dayIndex: json['dayIndex'] as int,
      date: DateTime.parse(json['date'] as String),
      blocks: (json['blocks'] as List)
          .map((e) => StudyBlock.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}