import 'quiz_question_lite.dart';
import 'quiz_result.dart';

/// ⚡ وضعیت یه آزمون در حال اجرا
class QuizSession {
  final List<QuizQuestionLite> questions;
  final String mode; // 'quick' | 'lesson' | 'topic'
  final String? lessonKey;
  final int? topicNumber;

  final DateTime startedAt;

  /// ⚡ جواب‌های کاربر: index → selected option (0-3)
  final Map<int, int> _answers = {};

  int _currentIndex = 0;

  QuizSession({
    required this.questions,
    required this.mode,
    this.lessonKey,
    this.topicNumber,
  }) : startedAt = DateTime.now();

  // ==========================================================
  //              اطلاعات
  // ==========================================================

  int get total => questions.length;
  int get currentIndex => _currentIndex;
  QuizQuestionLite get currentQuestion => questions[_currentIndex];

  double get progress => total == 0 ? 0 : (_currentIndex + 1) / total;

  int get answeredCount => _answers.length;
  bool get isCurrentAnswered => _answers.containsKey(_currentIndex);

  /// ⚡ جواب سوال فعلی (0-3 یا null)
  int? get currentAnswer => _answers[_currentIndex];

  /// ⚡ خوندن جواب یه سوال خاص (برای progress bar)
  int? getAnswerAt(int index) => _answers[index];

  /// ⚡ خوندن همه‌ی جواب‌ها (برای پاس دادن به کارنامه)
  Map<int, int> get answers => Map.unmodifiable(_answers);

  bool get isCurrentCorrect {
    final ans = _answers[_currentIndex];
    if (ans == null) return false;
    return currentQuestion.isCorrect(ans);
  }

  bool get isLast => _currentIndex >= total - 1;
  bool get isFirst => _currentIndex == 0;

  int get correctSoFar {
    int count = 0;
    for (final entry in _answers.entries) {
      if (questions[entry.key].isCorrect(entry.value)) count++;
    }
    return count;
  }

  // ==========================================================
  //              ناوبری
  // ==========================================================

  void next() {
    if (_currentIndex < total - 1) {
      _currentIndex++;
    }
  }

  void previous() {
    if (_currentIndex > 0) {
      _currentIndex--;
    }
  }

  void goTo(int index) {
    if (index >= 0 && index < total) {
      _currentIndex = index;
    }
  }

  // ==========================================================
  //              جواب دادن
  // ==========================================================

  void answer(int selectedIndex) {
    if (selectedIndex < 0 || selectedIndex > 3) return;
    // ⚡ اگه همون گزینه دوباره کلیک شد → حذف کن (toggle)
    if (_answers[_currentIndex] == selectedIndex) {
      _answers.remove(_currentIndex);
    } else {
      _answers[_currentIndex] = selectedIndex;
    }
  }

  void answerAt(int index, int selectedIndex) {
    if (index < 0 || index >= total) return;
    if (selectedIndex < 0 || selectedIndex > 3) return;
    _answers[index] = selectedIndex;
  }

  // ==========================================================
  //              خروجی
  // ==========================================================

    QuizResult buildResult({String? tableName}) {
    int correct = 0;
    int wrong = 0;
    int unanswered = 0;
    final reviewIds = <int>[];
    final allIds = <int>[];

    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      allIds.add(q.id);

      final ans = _answers[i];
      if (ans == null) {
        unanswered++;
        continue;
      }

      if (q.isCorrect(ans)) {
        correct++;
      } else {
        wrong++;
        reviewIds.add(q.id);
      }
    }

    // ⚡ نمره خام با نمره منفی کنکور
    // هر غلط = -۱/۳
    final double rawScore = correct - (wrong / 3.0);

    final duration = DateTime.now().difference(startedAt).inSeconds;

    return QuizResult(
      id: '${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now(),
      totalQuestions: total,
      correctCount: correct,
      wrongCount: wrong,
      unansweredCount: unanswered,          // ⚡ جدید
      rawScore: rawScore,                    // ⚡ جدید
      durationSeconds: duration,
      mode: mode,
      lessonKey: lessonKey,
      topicNumber: topicNumber,
      wrongQuestionIds: reviewIds,
      tableName: tableName,
      questionIds: allIds,
      userAnswers: Map.of(_answers),
    );
  }
}