import 'study_block.dart';
import 'package:flutter/material.dart';

class SkippedItem {
  final String blockId;
  final DateTime date;
  final String lessonId;
  final String lessonName;
  final String? unitId;
  final String? unitName;
  final String kind;
  final int partNumber;
  final int totalParts;
  final int durationMinutes;
  final int colorValue;
  final DateTime skippedAt;

  const SkippedItem({
    required this.blockId,
    required this.date,
    required this.lessonId,
    required this.lessonName,
    this.unitId,
    this.unitName,
    required this.kind,
    required this.partNumber,
    required this.totalParts,
    required this.durationMinutes,
    required this.colorValue,
    required this.skippedAt,
  });

  Map<String, dynamic> toJson() => {
        'blockId': blockId,
        'date': date.toIso8601String(),
        'lessonId': lessonId,
        'lessonName': lessonName,
        'unitId': unitId,
        'unitName': unitName,
        'kind': kind,
        'partNumber': partNumber,
        'totalParts': totalParts,
        'durationMinutes': durationMinutes,
        'colorValue': colorValue,
        'skippedAt': skippedAt.toIso8601String(),
      };

  factory SkippedItem.fromJson(Map<String, dynamic> json) {
    return SkippedItem(
      blockId: json['blockId'] as String,
      date: DateTime.parse(json['date'] as String),
      lessonId: json['lessonId'] as String,
      lessonName: json['lessonName'] as String,
      unitId: json['unitId'] as String?,
      unitName: json['unitName'] as String?,
      kind: json['kind'] as String,
      partNumber: json['partNumber'] as int? ?? 0,
      totalParts: json['totalParts'] as int? ?? 0,
      durationMinutes: json['durationMinutes'] as int? ?? 0,
      colorValue: json['colorValue'] as int? ?? 0xFF9CA3AF,
      skippedAt: DateTime.parse(json['skippedAt'] as String),
    );
  }

  StudyBlock toBlock() => StudyBlock(
        timeStart: '',
        timeEnd: '',
        lessonId: lessonId,
        lessonName: lessonName,
        unitId: unitId,
        unitName: unitName,
        durationMinutes: durationMinutes,
        color: Color(colorValue),
        priority: BlockPriority.medium,
        kind: kind,
        partNumber: partNumber,
        totalParts: totalParts,
      );

  String get kindLabel {
    switch (kind) {
      case 'learning':
        if (partNumber > 0 && totalParts > 0) {
          return 'یادگیری ${_toPersian(partNumber)} از ${_toPersian(totalParts)}';
        }
        return 'یادگیری';
      case 'practice':
        return 'تمرین';
      case 'review':
        return 'مرور';
      default:
        return '';
    }
  }

  String _toPersian(int n) {
    const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((d) => digits[int.parse(d)]).join();
  }
}