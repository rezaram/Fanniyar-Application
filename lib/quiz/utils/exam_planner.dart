/// 📋 ExamPlanner — الگوریتم تقسیم سوالات به آزمون‌ها
///
/// قاعده:
///   - هر آزمون ۵۰ سوال
///   - آخرین آزمون بین ۲۶ تا ۷۵ سوال
///   - اگر کل ≤ ۷۵ → یک آزمون
class ExamPlanner {
  ExamPlanner._();

  static List<int> splitIntoExams(int total) {
    if (total <= 0) return [];
    if (total <= 75) return [total];

    final result = <int>[];
    int remaining = total;

    while (remaining > 75) {
      result.add(50);
      remaining -= 50;
    }
    result.add(remaining);

    return result;
  }
}