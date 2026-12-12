  import 'package:flutter/material.dart';

  enum BlockPriority {
    high,
    medium,
    low,
  }

  class StudyBlock {
    final String timeStart;
    final String timeEnd;
    final String lessonId;
    final String lessonName;
    final String? unitId;
    final String? unitName;
    final int durationMinutes;
    final Color color;
    final BlockPriority priority;
    final bool isDone;
    final bool isBreak;
final String kind;
final int partNumber;
final int totalParts;     // ← جدید    // ← جدید

    const StudyBlock({
      required this.timeStart,
      required this.timeEnd,
      required this.lessonId,
      required this.lessonName,
      this.unitId,
      this.unitName,
      required this.durationMinutes,
      required this.color,
      required this.priority,
      this.isDone = false,
      this.isBreak = false,
      this.kind = '',
      this.partNumber = 0,
       this.totalParts = 0,  
    });

    StudyBlock copyWith({
      String? timeStart,
      int? totalParts,          // توی پارامترها
      String? timeEnd,
      String? lessonId,
      String? lessonName,
      String? unitId,
      String? unitName,
      int? durationMinutes,
      Color? color,
      BlockPriority? priority,
      bool? isDone,
      bool? isBreak,
      String? kind,
      int? partNumber,
    }) {
      return StudyBlock(
        timeStart: timeStart ?? this.timeStart,
        timeEnd: timeEnd ?? this.timeEnd,
        lessonId: lessonId ?? this.lessonId,
        lessonName: lessonName ?? this.lessonName,
        unitId: unitId ?? this.unitId,
        unitName: unitName ?? this.unitName,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        color: color ?? this.color,
        priority: priority ?? this.priority,
        isDone: isDone ?? this.isDone,
        isBreak: isBreak ?? this.isBreak,
        kind: kind ?? this.kind,
        partNumber: partNumber ?? this.partNumber,
        totalParts: totalParts ?? this.totalParts,   // توی بدنه
      );
    }

    Map<String, dynamic> toJson() {
      return {
        'timeStart': timeStart,
        'timeEnd': timeEnd,
        'lessonId': lessonId,
        'lessonName': lessonName,
        'unitId': unitId,
        'unitName': unitName,
        'durationMinutes': durationMinutes,
        'color': color.value,
        'priority': priority.name,
        'isDone': isDone,
        'isBreak': isBreak,
        'kind': kind,
        'partNumber': partNumber,
        'totalParts': totalParts,   // ← اضافه کن
      };
    }

    factory StudyBlock.fromJson(Map<String, dynamic> json) {
      return StudyBlock(
        timeStart: json['timeStart'] as String,
        timeEnd: json['timeEnd'] as String,
        lessonId: json['lessonId'] as String,
        lessonName: json['lessonName'] as String,
        unitId: json['unitId'] as String?,
        unitName: json['unitName'] as String?,
        durationMinutes: json['durationMinutes'] as int,
        color: Color(json['color'] as int),
        priority: BlockPriority.values.firstWhere(
          (e) => e.name == json['priority'],
          orElse: () => BlockPriority.medium,
        ),
        isDone: json['isDone'] as bool? ?? false,
        isBreak: json['isBreak'] as bool? ?? false,
        kind: json['kind'] as String? ?? '',
        partNumber: json['partNumber'] as int? ?? 0,
        totalParts: json['totalParts'] as int? ?? 0,   // ← اضافه کن
      );
    }
  }