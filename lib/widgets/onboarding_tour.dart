import 'package:flutter/material.dart';

class TourStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;

  const TourStep({
    required this.targetKey,
    required this.title,
    required this.description,
    required this.icon,
  });
}

class OnboardingTour extends StatefulWidget {
  final List<TourStep> steps;
  final VoidCallback onFinish;
  final Color accentColor;

  const OnboardingTour({
    super.key,
    required this.steps,
    required this.onFinish,
    required this.accentColor,
  });

  @override
  State<OnboardingTour> createState() => _OnboardingTourState();
}

class _OnboardingTourState extends State<OnboardingTour> {
  int _current = 0;
  Rect? _targetRect;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateTarget());
  }

  void _updateTarget() {
    final key = widget.steps[_current].targetKey;
    final ctx = key.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final offset = box.localToGlobal(Offset.zero);
    final size = box.size;
    const pad = 8.0;
    setState(() {
      _targetRect = Rect.fromLTWH(
        offset.dx - pad,
        offset.dy - pad,
        size.width + pad * 2,
        size.height + pad * 2,
      );
    });
  }

  void _next() {
    if (_current >= widget.steps.length - 1) {
      widget.onFinish();
      return;
    }
    setState(() => _current++);
    Future.delayed(const Duration(milliseconds: 60), _updateTarget);
  }

  String _toPersian(int n) {
    const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_current];
    final screen = MediaQuery.of(context).size;
    final rect = _targetRect;

    bool showAbove = rect != null && rect.center.dy > screen.height / 2;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // تیرگی + حفره
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HolePainter(rect: rect),
                ),
              ),
            ),

            // شماره‌ی مرحله
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 24,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_toPersian(_current + 1)} از ${_toPersian(widget.steps.length)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            // دکمه‌ی رد کردن
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              left: 20,
              child: TextButton(
                onPressed: widget.onFinish,
                child: const Text(
                  'رد کردن',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ),

            // تولتیپ
            if (rect != null)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                left: 20,
                right: 20,
                top: showAbove ? null : rect.bottom + 16,
                bottom: showAbove ? screen.height - rect.top + 16 : null,
                child: _buildTooltip(step),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTooltip(TourStep step) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: widget.accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(step.icon, color: widget.accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  step.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            step.description,
            style: const TextStyle(
              fontSize: 13,
              height: 1.7,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _next,
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.accentColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _current == widget.steps.length - 1
                    ? 'شروع می‌کنم! 🚀'
                    : 'بعدی',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HolePainter extends CustomPainter {
  final Rect? rect;
  _HolePainter({this.rect});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withOpacity(0.78);
    if (rect == null) {
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(rect!, const Radius.circular(22)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Colors.white.withOpacity(0.9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect!, const Radius.circular(22)),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HolePainter old) => old.rect != rect;
}