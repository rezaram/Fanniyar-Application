import 'dart:math' as math;
import 'package:flutter/material.dart';

class CircularTimer extends StatelessWidget {
  final double progress; // 0..1 (remaining/total)
  final List<Color> gradientColors;
  final Color trackColor;
  final double size;
  final double strokeWidth;
  final Widget child;

  const CircularTimer({
    super.key,
    required this.progress,
    required this.gradientColors,
    required this.trackColor,
    required this.child,
    this.size = 260,
    this.strokeWidth = 12,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // درخشش ملایم پشت دایره
          Container(
            width: size * 0.9,
            height: size * 0.9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: gradientColors.first.withOpacity(0.18),
                  blurRadius: 50,
                  spreadRadius: 6,
                ),
              ],
            ),
          ),
          // حلقه‌ی پیشرفت
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (_, value, __) => CustomPaint(
              size: Size(size, size),
              painter: _TimerPainter(
                progress: value,
                colors: gradientColors,
                trackColor: trackColor,
                strokeWidth: strokeWidth,
              ),
            ),
          ),
          // محتوا (متن زمان و ...)
          child,
        ],
      ),
    );
  }
}

class _TimerPainter extends CustomPainter {
  final double progress;
  final List<Color> colors;
  final Color trackColor;
  final double strokeWidth;

  _TimerPainter({
    required this.progress,
    required this.colors,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width - strokeWidth) / 2;

    // ── حلقه‌ی پس‌زمینه ──
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    // ── قوس پیشرفت با گرادیانت ──
    final rect = Rect.fromCircle(center: center, radius: radius);

    final sweepShader = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: 3 * math.pi / 2,
      colors: colors,
    ).createShader(rect);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = sweepShader;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _TimerPainter old) =>
      old.progress != progress ||
      old.colors != colors ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}