class QuizExam {
  final int id;
  final String lessonKey;
  final int topicNumber;
  final int examNumber;
  final bool isReview;
  final int totalQuestions;
  final DateTime createdAt;

  QuizExam({
    required this.id,
    required this.lessonKey,
    required this.topicNumber,
    required this.examNumber,
    required this.isReview,
    required this.totalQuestions,
    required this.createdAt,
  });

  factory QuizExam.fromMap(Map<String, dynamic> m) => QuizExam(
        id: m['id'] as int,
        lessonKey: m['lesson_key'] as String,
        topicNumber: m['topic_number'] as int,
        examNumber: m['exam_number'] as int,
        isReview: (m['is_review'] as int? ?? 0) == 1,
        totalQuestions: m['total_questions'] as int,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  String get displayName =>
      isReview ? 'آزمون از غلط‌ها و نزده‌ها' : 'آزمون $examNumber';
}