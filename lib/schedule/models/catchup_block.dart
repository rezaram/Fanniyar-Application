import 'package:flutter/material.dart';
import 'study_block.dart';

class CatchupBlock {
  final String originalBlockId;
  final String lessonId;
  final String lessonName;
  final String? unitId;
  final String? unitName;
  final String originalKind;
  final int partNumber;
  final int durationMinutes;
  final int colorValue;
  final String timeStart;
  final String timeEnd;
  final int totalParts;   // ← جدید

  const CatchupBlock({
    required this.originalBlockId,
    required this.lessonId,
    required this.lessonName,
    this.unitId,
    this.unitName,
    required this.originalKind,
    required this.partNumber,
    required this.durationMinutes,
    required this.colorValue,
    required this.timeStart,
    required this.timeEnd,
    this.totalParts = 0,    // ← اضافه کن
  });

Map<String, dynamic> toJson() => {
      'originalBlockId': originalBlockId,
      'lessonId': lessonId,
      'lessonName': lessonName,
      'unitId': unitId,
      'unitName': unitName,
      'originalKind': originalKind,
      'partNumber': partNumber,
      'totalParts': totalParts,    // ← این خط اضافه شد
      'durationMinutes': durationMinutes,
      'colorValue': colorValue,
      'timeStart': timeStart,
      'timeEnd': timeEnd,
    };

  factory CatchupBlock.fromJson(Map<String, dynamic> json) {
    return CatchupBlock(
      originalBlockId: json['originalBlockId'] as String,
      lessonId: json['lessonId'] as String,
      lessonName: json['lessonName'] as String,
      unitId: json['unitId'] as String?,
      unitName: json['unitName'] as String?,
      originalKind: json['originalKind'] as String? ?? 'review',
      partNumber: json['partNumber'] as int? ?? 0,
      durationMinutes: json['durationMinutes'] as int,
      colorValue: json['colorValue'] as int,
      timeStart: json['timeStart'] as String? ?? '',
      timeEnd: json['timeEnd'] as String? ?? '',
      totalParts: json['totalParts'] as int? ?? 0,
    );
  }

  StudyBlock toStudyBlock() {
    return StudyBlock(
      timeStart: timeStart,
      timeEnd: timeEnd,
      lessonId: lessonId,
      lessonName: lessonName,
      unitId: originalBlockId,
      unitName: unitName,
      durationMinutes: durationMinutes,
      color: Color(colorValue),
      priority: BlockPriority.medium,
      kind: 'catchup_$originalKind',
      partNumber: partNumber,
          totalParts: totalParts,   // ← اضافه کن
    );
  }
}