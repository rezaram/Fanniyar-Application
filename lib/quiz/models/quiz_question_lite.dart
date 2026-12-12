/// ⚡ مدل سبک سوال (برای استفاده در آزمون)
class QuizQuestionLite {
  final int id;
  final String lessonKey;
  final String lessonTitle;
  final int topicNumber;
  final String topicTitle;
  final String question;
  final String option1;
  final String option2;
  final String option3;
  final String option4;
  final int correctIndex; // 1, 2, 3, or 4
  final String? answerText;

  const QuizQuestionLite({
    required this.id,
    required this.lessonKey,
    required this.lessonTitle,
    required this.topicNumber,
    required this.topicTitle,
    required this.question,
    required this.option1,
    required this.option2,
    required this.option3,
    required this.option4,
    required this.correctIndex,
    this.answerText,
  });

  factory QuizQuestionLite.fromMap(Map<String, dynamic> map) {
    return QuizQuestionLite(
      id: map['id'] as int,
      lessonKey: map['lesson_key'] as String,
      lessonTitle: map['lesson_title'] as String,
      topicNumber: map['topic_number'] as int,
      topicTitle: map['topic_title'] as String,
      question: (map['question'] as String?) ?? '',
      option1: (map['option_1'] as String?) ?? '',
      option2: (map['option_2'] as String?) ?? '',
      option3: (map['option_3'] as String?) ?? '',
      option4: (map['option_4'] as String?) ?? '',
      correctIndex: map['correct_index'] as int,
      answerText: map['answer_text'] as String?,
    );
  }

  List<String> get options => [option1, option2, option3, option4];

  /// ⚡ چک کن جواب کاربر درسته
  /// selectedIndex: 0-3 (از UI)
  /// correctIndex: 1-4 (از دیتابیس)
  bool isCorrect(int selectedIndex) {
    return selectedIndex == correctIndex;
  }

  bool get hasAnswer => answerText != null && answerText!.isNotEmpty;
}