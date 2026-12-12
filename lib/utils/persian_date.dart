import 'package:shamsi_date/shamsi_date.dart';

/// تبدیل تاریخ میلادی به شمسی
/// با استفاده از پکیج shamsi_date
class PersianDate {
  final int year;
  final int month;
  final int day;

  const PersianDate({
    required this.year,
    required this.month,
    required this.day,
  });

  static const List<String> monthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  // ==========================================================
  //              تبدیل میلادی به شمسی
  // ==========================================================

  factory PersianDate.fromDateTime(DateTime date) {
    final j = Jalali.fromDateTime(date);
    return PersianDate(
      year: j.year,
      month: j.month,
      day: j.day,
    );
  }

  // ==========================================================
  //              Getter ها
  // ==========================================================

  String get monthName => monthNames[month - 1];

  /// «۱ مهر ۱۴۰۳»
  String get formatted => '$day $monthName $year';

  /// «۱ مهر»
  String get shortFormatted => '$day $monthName';

  /// اسم روز هفته از DateTime میلادی
  static String getWeekDayName(DateTime date) {
    switch (date.weekday) {
      case DateTime.saturday:
        return 'شنبه';
      case DateTime.sunday:
        return 'یکشنبه';
      case DateTime.monday:
        return 'دوشنبه';
      case DateTime.tuesday:
        return 'سه‌شنبه';
      case DateTime.wednesday:
        return 'چهارشنبه';
      case DateTime.thursday:
        return 'پنجشنبه';
      case DateTime.friday:
        return 'جمعه';
      default:
        return 'شنبه';
    }
  }

  /// تبدیل به عدد برای مقایسه
  int toComparable() => year * 10000 + month * 100 + day;

  @override
  String toString() => formatted;
}

// ==========================================================
//              توابع کمکی
// ==========================================================

/// تبدیل عدد به رقم فارسی
String toPersianNumber(int number) {
  const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return number
      .toString()
      .split('')
      .map((d) => persianDigits[int.parse(d)])
      .join();
}

/// محاسبه‌ی تعداد ماه بین دو تاریخ
int monthsBetween(DateTime from, DateTime to) {
  int months = (to.year - from.year) * 12 + (to.month - from.month);

  if (to.day < from.day) {
    months--;
  }

  return months < 0 ? 0 : months;
}

/// محاسبه‌ی روزهای باقی‌مونده بین دو تاریخ
int daysBetween(DateTime from, DateTime to) {
  return to.difference(from).inDays;
}