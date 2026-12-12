import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 🎉 شرشره (Confetti) — وقتی نمره بالای ۸۵٪ باشه
class ConfettiOverlay extends StatefulWidget {
  final Widget child;
  final bool show;

  const ConfettiOverlay({
    super.key,
    required this.child,
    required this.show,
  });

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_Particle> _particles;

  static const List<Color> _colors = [
    Color(0xFF3B82F6), // آبی
    Color(0xFFA855F7), // بنفش
    Color(0xFF10B981), // سبز
    Color(0xFFF59E0B), // نارنجی
    Color(0xFFEC4899), // صورتی
    Color(0xFF06B6D4), // فیروزه
    Color(0xFFEF4444), // قرمز
    Color(0xFF8B5CF6), // بنفش روشن
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2, milliseconds: 500),
    );

    _generateParticles();

    if (widget.show) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay old) {
    super.didUpdateWidget(old);
    if (widget.show && !old.show) {
      _generateParticles();
      _controller.forward(from: 0);
    }
  }

  void _generateParticles() {
    final random = math.Random();
    _particles = List.generate(120, (i) {
      return _Particle(
        x: random.nextDouble(),
        y: -random.nextDouble() * 0.5 - 0.1,
        size: 6 + random.nextDouble() * 8,
        color: _colors[random.nextInt(_colors.length)],
        speed: 0.7 + random.nextDouble() * 0.8,
        rotation: random.nextDouble() * math.pi * 2,
        rotationSpeed: (random.nextDouble() - 0.5) * 8,
        swayPhase: random.nextDouble() * math.pi * 2,
        swayAmount: 0.02 + random.nextDouble() * 0.06,
        shape: random.nextBool() ? _Shape.rect : _Shape.circle,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.show)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _ConfettiPainter(
                      particles: _particles,
                      progress: _controller.value,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  Particle Model
// ═══════════════════════════════════════════════════════════
enum _Shape { rect, circle }

class _Particle {
  final double x;        // 0..1 (نسبی به عرض صفحه)
  final double y;        // شروع (نسبی به ارتفاع)
  final double size;
  final Color color;
  final double speed;
  final double rotation;
  final double rotationSpeed;
  final double swayPhase;
  final double swayAmount;
  final _Shape shape;

  const _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.color,
    required this.speed,
    required this.rotation,
    required this.rotationSpeed,
    required this.swayPhase,
    required this.swayAmount,
    required this.shape,
  });
}

// ═══════════════════════════════════════════════════════════
//  Painter
// ═══════════════════════════════════════════════════════════
class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  _ConfettiPainter({
    required this.particles,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // فید اوت تدریجی در انتها
    final opacity = progress < 0.85
        ? 1.0
        : (1.0 - (progress - 0.85) / 0.15).clamp(0.0, 1.0);

    for (final p in particles) {
      // موقعیت عمودی با gravity
      final t = progress * p.speed;
      final yPos = p.y + t * 2.2;

      // اگه از پایین رد شد → skip
      if (yPos > 1.1) continue;

      // نوسان افقی (sway)
      final sway = math.sin(t * 8 + p.swayPhase) * p.swayAmount;

      final xPos = p.x + sway;

      final paint = Paint()
        ..color = p.color.withOpacity(opacity)
        ..style = PaintingStyle.fill;

      final canvasX = xPos * size.width;
      final canvasY = yPos * size.height;

      canvas.save();
      canvas.translate(canvasX, canvasY);
      canvas.rotate(p.rotation + t * p.rotationSpeed);

      if (p.shape == _Shape.circle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        // مستطیل کوچیک (کاغذرنگی)
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 1.6,
          ),
          const Radius.circular(2),
        );
        canvas.drawRRect(rect, paint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}