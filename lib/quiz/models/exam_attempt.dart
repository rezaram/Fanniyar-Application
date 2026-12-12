class ExamAttempt {
  final int id;
  final int examId;
  final int correctCount;
  final int wrongCount;
  final int unansweredCount;
  final int durationSeconds;
  final DateTime completedAt;

  ExamAttempt({
    required this.id,
    required this.examId,
    required this.correctCount,
    required this.wrongCount,
    required this.unansweredCount,
    required this.durationSeconds,
    required this.completedAt,
  });

  int get total => correctCount + wrongCount + unansweredCount;

  int get percentageInt {
    if (total == 0) return 0;
    final p = (3 * correctCount - wrongCount) / (3 * total) * 100;
    return p.clamp(-100, 100).round();
  }

  factory ExamAttempt.fromMap(Map<String, dynamic> m) => ExamAttempt(
        id: m['id'] as int,
        examId: m['exam_id'] as int,
        correctCount: m['correct_count'] as int,
        wrongCount: m['wrong_count'] as int,
        unansweredCount: m['unanswered_count'] as int,
        durationSeconds: m['duration_seconds'] as int,
        completedAt: DateTime.parse(m['completed_at'] as String),
      );
}