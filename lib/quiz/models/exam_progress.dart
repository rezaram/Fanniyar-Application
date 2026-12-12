import 'dart:convert';

class ExamProgress {
  final int examId;
  final int currentIndex;
  final Map<int, int> userAnswers;
  final int elapsedSeconds;
  final DateTime startedAt;

  ExamProgress({
    required this.examId,
    required this.currentIndex,
    required this.userAnswers,
    required this.elapsedSeconds,
    required this.startedAt,
  });

  factory ExamProgress.fromMap(Map<String, dynamic> m) {
    final raw = m['user_answers'] as String;
    final map = <int, int>{};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded.forEach((k, v) {
        map[int.parse(k)] = v as int;
      });
    } catch (_) {}

    return ExamProgress(
      examId: m['exam_id'] as int,
      currentIndex: m['current_index'] as int,
      userAnswers: map,
      elapsedSeconds: (m['elapsed_seconds'] as int?) ?? 0,
      startedAt: DateTime.parse(m['started_at'] as String),
    );
  }
}