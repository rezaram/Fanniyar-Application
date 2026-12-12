import 'package:flutter/material.dart';
import '../../curriculum.dart';
import '../models/study_block.dart';

class StudySession {
  final String lessonId;
  final String lessonName;
  final String unitId;
  final String unitName;
  final double hours;
  final Color color;
  final BlockPriority priority;
  final UnitPriority unitPriority;

  const StudySession({
    required this.lessonId,
    required this.lessonName,
    required this.unitId,
    required this.unitName,
    required this.hours,
    required this.color,
    required this.priority,
    required this.unitPriority,
  });
} 