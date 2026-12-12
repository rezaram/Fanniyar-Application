class QuizResult {
  final String id;
  final DateTime date;
  final int totalQuestions;
  final int correctCount;
  final int wrongCount;
  final int unansweredCount;
  final double rawScore;
  final int durationSeconds;
  final String mode;
  final String? lessonKey;
  final int? topicNumber;
  final List<int> wrongQuestionIds;
  final String? tableName;
  final List<int> questionIds;
  final Map<int, int> userAnswers;
  final String? examTitle;       // 🆕

  const QuizResult({
    required this.id,
    required this.date,
    required this.totalQuestions,
    required this.correctCount,
    required this.wrongCount,
    this.unansweredCount = 0,
    this.rawScore = 0,
    required this.durationSeconds,
    required this.mode,
    this.lessonKey,
    this.topicNumber,
    required this.wrongQuestionIds,
    this.tableName,
    this.questionIds = const [],
    this.userAnswers = const {},
    this.examTitle,               // 🆕
  });

  /// ⚡ درصد بدون نمره منفی (خام)
  double get percentage =>
      totalQuestions == 0 ? 0 : (correctCount / totalQuestions) * 100;

  /// ⚡ درصد با نمره منفی کنکور (استاندارد)
  double get percentageWithNegative =>
      totalQuestions == 0 ? 0 : (rawScore / totalQuestions) * 100;

  /// ⚡ درصد نمایشی (با نمره منفی) — رند شده
  int get percentageInt => percentageWithNegative.round();

  /// ⚡ درصد خام رند شده
  int get percentageRawInt => percentage.round();

  /// ⚡ نمره خام گرد شده به یک رقم اعشار
  String get formattedRawScore {
    final sign = rawScore >= 0 ? '+' : '';
    return '$sign${rawScore.toStringAsFixed(2)}';
  }

  String get formattedDuration {
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'totalQuestions': totalQuestions,
        'correctCount': correctCount,
        'wrongCount': wrongCount,
        'unansweredCount': unansweredCount,
        'rawScore': rawScore,
        'durationSeconds': durationSeconds,
        'mode': mode,
        'lessonKey': lessonKey,
        'topicNumber': topicNumber,
        'wrongQuestionIds': wrongQuestionIds,
        'tableName': tableName,
        'questionIds': questionIds,
        'userAnswers': userAnswers.map((k, v) => MapEntry(k.toString(), v)),
        'examTitle': examTitle,     // 🆕
      };

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    final uaRaw = json['userAnswers'] as Map?;
    final ua = <int, int>{};
    if (uaRaw != null) {
      uaRaw.forEach((k, v) {
        ua[int.parse(k as String)] = v as int;
      });
    }

    return QuizResult(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      totalQuestions: json['totalQuestions'] as int,
      correctCount: json['correctCount'] as int,
      wrongCount: json['wrongCount'] as int,
      unansweredCount: json['unansweredCount'] as int? ?? 0,
      rawScore: (json['rawScore'] as num?)?.toDouble() ?? 0,
      durationSeconds: json['durationSeconds'] as int,
      mode: json['mode'] as String,
      lessonKey: json['lessonKey'] as String?,
      topicNumber: json['topicNumber'] as int?,
      wrongQuestionIds: (json['wrongQuestionIds'] as List)
          .map((e) => e as int)
          .toList(),
      tableName: json['tableName'] as String?,
      questionIds: (json['questionIds'] as List?)
              ?.map((e) => e as int)
              .toList() ??
          const [],
      userAnswers: ua,
      examTitle: json['examTitle'] as String?,       // 🆕
    );
  }

  /// 🆕 برای تغییر examTitle بعد از build
  QuizResult copyWith({
    String? examTitle,
  }) =>
      QuizResult(
        id: id,
        date: date,
        totalQuestions: totalQuestions,
        correctCount: correctCount,
        wrongCount: wrongCount,
        unansweredCount: unansweredCount,
        rawScore: rawScore,
        durationSeconds: durationSeconds,
        mode: mode,
        lessonKey: lessonKey,
        topicNumber: topicNumber,
        wrongQuestionIds: wrongQuestionIds,
        tableName: tableName,
        questionIds: questionIds,
        userAnswers: userAnswers,
        examTitle: examTitle ?? this.examTitle,
      );
}