import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../utils/persian_date.dart';

class CountdownBanner extends StatefulWidget {
  final DateTime startDate;
  final DateTime examDate;
  final int currentWeekIndex;
  final int totalWeeks;
  final int learningWeeks;
  final int reviewWeeks;
  final bool isReview;

  const CountdownBanner({
    super.key,
    required this.startDate,
    required this.examDate,
    required this.currentWeekIndex,
    required this.totalWeeks,
    required this.learningWeeks,
    required this.reviewWeeks,
    required this.isReview,
  });

  @override
  State<CountdownBanner> createState() => _CountdownBannerState();
}

class _CountdownBannerState extends State<CountdownBanner>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // محاسبات
    final now = DateTime.now();
    final remainingDays = widget.examDate.difference(now).inDays;
    // ⚡ چک کن برنامه شروع شده یا نه
final today = DateTime(now.year, now.month, now.day);
final startOnly = DateTime(
  widget.startDate.year,
  widget.startDate.month,
  widget.startDate.day,
);
final daysUntilStart = startOnly.difference(today).inDays;
final notStartedYet = daysUntilStart > 0;
    // ⚡ progress بر اساس مدت باقی‌مونده (۱۲ ماه = ۰٪)
    final progress = ((365 - remainingDays) / 365).clamp(0.0, 1.0);

    // ماه و روز باقی‌مونده
    final months = remainingDays ~/ 30;
    final days = remainingDays % 30;

    final timeText = months > 0
        ? '$months ماه و $days روز'
        : '$remainingDays روز';

    // رنگ گرادیانت بر اساس فاصله
    List<Color> gradientColors;
    if (remainingDays > 180) {
      // > ۶ ماه: سبز
      gradientColors = const [
        Color(0xFF3B82F6),
        Color(0xFF06B6D4),
        Color(0xFF10B981),
      ];
    } else if (remainingDays > 90) {
      // ۳-۶ ماه: آبی-نارنجی
      gradientColors = const [
        Color(0xFF3B82F6),
        Color(0xFF8B5CF6),
        Color(0xFFF59E0B),
      ];
    } else if (remainingDays > 30) {
      // ۱-۳ ماه: نارنجی
      gradientColors = const [
        Color(0xFFF59E0B),
        Color(0xFFEF4444),
        Color(0xFFEC4899),
      ];
    } else {
      // < ۱ ماه: قرمز
      gradientColors = const [
        Color(0xFFEF4444),
        Color(0xFFDC2626),
        Color(0xFF991B1B),
      ];
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withOpacity(0.35),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============ بج وضعیت ============
Row(
  children: [
Container(
  padding: const EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 4,
  ),
  decoration: BoxDecoration(
    color: Colors.white.withOpacity(0.2),
    borderRadius: BorderRadius.circular(10),
  ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.isReview ? '🔄' : '🎯',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(width: 6),
          Text(
            widget.isReview
                ? 'دوران جمع‌بندی'
                : 'تا کنکور فنی',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
    // ⚡ بج «شروع از فردا»
    if (notStartedYet) ...[
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🚀', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 6),
            Text(
              daysUntilStart == 1
                  ? 'شروع از فردا'
                  : 'شروع از ${toPersianNumber(daysUntilStart)} روز دیگه',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ],
  ],
),

          const SizedBox(height: 12),

          // ============ زمان باقی‌مونده ============
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
Text(
  timeText,
  style: const TextStyle(
    color: Colors.white,
    fontSize: 22,
    fontWeight: FontWeight.w900,
    height: 1.05,
    letterSpacing: -0.5,
  ),
),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${toPersianNumber(remainingDays)} روز فرصت داری',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),

const SizedBox(height: 12),
          // ============ خط مار ============
SizedBox(
  height: 55,
  child: AnimatedBuilder(
              animation: Listenable.merge([
                _pulseController,
                _waveController,
              ]),
              builder: (context, child) {
                return CustomPaint(
                  painter: _SnakeLinePainter(
                    progress: progress,
                    pulseValue: _pulseController.value,
                    waveValue: _waveController.value,
                  ),
                  size: Size.infinite,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
//              CustomPainter خط مار
// ==========================================================
class _SnakeLinePainter extends CustomPainter {
  final double progress;
  final double pulseValue;
  final double waveValue;

  _SnakeLinePainter({
    required this.progress,
    required this.pulseValue,
    required this.waveValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final centerY = h / 2;

    // موج سینوسی
    final path = Path();
    final amplitude = h * 0.25;
    final waves = 2.5;

    path.moveTo(0, centerY);
    for (double x = 0; x <= w; x += 1) {
      final t = x / w;
      final y = centerY + amplitude * math.sin(t * waves * 2 * math.pi);
      path.lineTo(x, y);
    }

    // ============ پس‌زمینه (خالی) ============
    final emptyPaint = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, emptyPaint);

    // ============ قسمت پرشده ============
    final filledPath = Path();
    filledPath.moveTo(0, centerY);
    final filledWidth = w * progress;
    for (double x = 0; x <= filledWidth; x += 1) {
      final t = x / w;
      final y = centerY + amplitude * math.sin(t * waves * 2 * math.pi);
      filledPath.lineTo(x, y);
    }

    final filledPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(filledPath, filledPaint);

    // ============ نقطه‌ی شروع ============
    _drawDot(
      canvas,
      Offset(0, centerY),
      color: Colors.white.withOpacity(0.7),
      radius: 6,
    );

    // ============ نقطه‌ی کنکور ============
    final endT = 1.0;
    final endY = centerY + amplitude * math.sin(endT * waves * 2 * math.pi);
    _drawDot(
      canvas,
      Offset(w, endY),
      color: Colors.white.withOpacity(0.5),
      radius: 6,
    );

    // ============ نقطه‌ی الان (پالس) ============
    final nowX = filledWidth;
    final nowT = progress;
    final nowY =
        centerY + amplitude * math.sin(nowT * waves * 2 * math.pi);

    // هاله‌ی پالس
    final pulseRadius = 12 + (pulseValue * 12);
    final pulsePaint = Paint()
      ..color = Colors.white.withOpacity(0.4 - (pulseValue * 0.3))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(nowX, nowY), pulseRadius, pulsePaint);

    // نقطه‌ی اصلی
    _drawDot(
      canvas,
      Offset(nowX, nowY),
      color: Colors.white,
      radius: 7,
    );

    // ============ آیکون‌های شروع و پایان ============
    final labelStyle = const TextStyle(
      color: Colors.white70,
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );

    // شروع
    _drawText(
      canvas,
      'شروع',
      Offset(0, h - 4),
      labelStyle,
      align: TextAlign.left,
      maxWidth: 50,
    );

    // الان
    _drawText(
      canvas,
      'الان',
      Offset(nowX - 15, h - 4),
      const TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w900,
      ),
      align: TextAlign.center,
      maxWidth: 30,
    );

    // کنکور
    _drawText(
      canvas,
      'کنکور',
      Offset(w - 40, h - 4),
      labelStyle,
      align: TextAlign.right,
      maxWidth: 40,
    );
  }

  void _drawDot(Canvas canvas, Offset center,
      {required Color color, required double radius}) {
    final paint = Paint()..color = color;
    canvas.drawCircle(center, radius, paint);
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style, {
    TextAlign align = TextAlign.left,
    double maxWidth = 100,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      textAlign: align,
    )..layout(maxWidth: maxWidth);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _SnakeLinePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.waveValue != waveValue;
  }
}