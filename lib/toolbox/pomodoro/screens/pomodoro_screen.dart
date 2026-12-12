import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app_colors.dart';
import '../../../app_theme.dart';
import '../services/pomodoro_service.dart';
import '../widgets/circular_timer.dart';
import '../../data/study_techniques_data.dart';
import '../../screens/technique_detail_screen.dart';
class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen>
    with WidgetsBindingObserver {
  final _service = PomodoroService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _service.forceSync();
  }

  // ── رنگ‌های هر فاز ──
  List<Color> _gradientForPhase(PomodoroPhase p, AppColors colors) {
    switch (p) {
      case PomodoroPhase.focus:
      case PomodoroPhase.idle:
      case PomodoroPhase.done:
        return [colors.gradientStart, colors.gradientEnd];
      case PomodoroPhase.shortBreak:
        return [const Color(0xFF10B981), const Color(0xFF06B6D4)];
      case PomodoroPhase.longBreak:
        return [const Color(0xFF8B5CF6), const Color(0xFFEC4899)];
    }
  }

  String _labelForPhase(PomodoroPhase p) {
    switch (p) {
      case PomodoroPhase.idle:
        return 'آماده‌ی شروع';
      case PomodoroPhase.focus:
        return 'تمرکز';
      case PomodoroPhase.shortBreak:
        return 'استراحت کوتاه';
      case PomodoroPhase.longBreak:
        return 'استراحت طولانی';
      case PomodoroPhase.done:
        return 'پایان جلسه';
    }
  }

  String _emojiForPhase(PomodoroPhase p) {
    switch (p) {
      case PomodoroPhase.idle:
        return '⏱';
      case PomodoroPhase.focus:
        return '🍅';
      case PomodoroPhase.shortBreak:
        return '☕';
      case PomodoroPhase.longBreak:
        return '🌿';
      case PomodoroPhase.done:
        return '🎉';
    }
  }

  String _toFa(String s) {
    const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return s.split('').map((c) {
      final code = c.codeUnitAt(0);
      if (code >= 0x30 && code <= 0x39) return d[code - 0x30];
      return c;
    }).join();
  }

  String _fmtTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return _toFa('$m:$s');
  }

  int get _displaySeconds {
    if (_service.phase.value == PomodoroPhase.idle ||
        _service.phase.value == PomodoroPhase.done) {
      return _service.focusMinutes * 60;
    }
    return _service.remainingSeconds.value;
  }

  double get _progress {
    final total = _service.totalSeconds.value;
    if (total <= 0) return 0;
    return _service.remainingSeconds.value / total;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _service.phase,
          _service.remainingSeconds,
          _service.isRunning,
          _service.completedCycles,
        ]),
        builder: (context, _) {
          final phase = _service.phase.value;
          final gradient = _gradientForPhase(phase, colors);

          return Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: Icon(Icons.arrow_forward_rounded,
                    color: colors.textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
              title: Text(
                '⏱ پومودورو',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: colors.textPrimary,
                ),
              ),
              centerTitle: true,
actions: [
  IconButton(
    icon: Icon(
      Icons.info_outline_rounded,
      color: colors.textSecondary,
    ),
    tooltip: 'پومودورو چیه؟',
    onPressed: () {
      HapticFeedback.lightImpact();
      final technique = StudyTechniquesData.all.firstWhere(
        (t) => t.id == 'pomodoro',
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TechniqueDetailScreen(technique: technique),
        ),
      );
    },
  ),
  IconButton(
    icon: Icon(Icons.refresh_rounded,
        color: colors.textSecondary),
    onPressed: () {
      HapticFeedback.lightImpact();
      _service.reset();
    },
  ),
],
            ),
            body: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    gradient.first.withOpacity(0.06),
                    colors.background,
                  ],
                  radius: 1.2,
                  center: const Alignment(0, -0.4),
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 2),
                    _buildPhaseChip(phase, gradient, colors),
                    const SizedBox(height: 32),
                    _buildTimerCircle(phase, gradient, colors),
                    const SizedBox(height: 28),
                    _buildCycleDots(phase, gradient, colors),
                    const Spacer(flex: 2),
                    _buildControls(phase, gradient, colors),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  بج فاز بالای دایره
  // ═══════════════════════════════════════════
  Widget _buildPhaseChip(
      PomodoroPhase phase, List<Color> gradient, AppColors colors) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: gradient.first.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: gradient.first.withOpacity(0.25),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_emojiForPhase(phase),
              style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Text(
            _labelForPhase(phase),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: gradient.first,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  دایره‌ی تایمر
  // ═══════════════════════════════════════════
  Widget _buildTimerCircle(
      PomodoroPhase phase, List<Color> gradient, AppColors colors) {
    final screenW = MediaQuery.of(context).size.width;
    final circleSize = (screenW * 0.72).clamp(220.0, 300.0);

    return CircularTimer(
      progress: _progress,
      gradientColors: gradient,
      trackColor: colors.border.withOpacity(0.35),
      size: circleSize,
      strokeWidth: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // متن زمان
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontSize: 58,
              fontWeight: FontWeight.w200,
              color: colors.textPrimary,
              height: 1,
              letterSpacing: -1.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            child: Text(_fmtTime(_displaySeconds)),
          ),
          const SizedBox(height: 12),
          // زیرنویس: دور X از Y
          Text(
            _subtitleForPhase(phase),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: colors.textTertiary,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  String _subtitleForPhase(PomodoroPhase phase) {
    final done = _service.completedCycles.value;
    final total = _service.cyclesPerSet;
    switch (phase) {
      case PomodoroPhase.idle:
        return '${_toFa(total.toString())} دور، ${_toFa(_service.focusMinutes.toString())} دقیقه‌ای';
      case PomodoroPhase.focus:
        return 'دور ${_toFa((done + 1).toString())} از ${_toFa(total.toString())}';
      case PomodoroPhase.shortBreak:
        return 'آماده‌شو برای دور بعد';
      case PomodoroPhase.longBreak:
        return 'استراحت طولانی — خوب خستگی در کن';
      case PomodoroPhase.done:
        return 'جلسه تموم شد ✨';
    }
  }

  // ═══════════════════════════════════════════
  //  نقطه‌های دورها
  // ═══════════════════════════════════════════
  Widget _buildCycleDots(
      PomodoroPhase phase, List<Color> gradient, AppColors colors) {
    final total = _service.cyclesPerSet;
    final done = _service.completedCycles.value;
    final inFocus =
        phase == PomodoroPhase.focus || phase == PomodoroPhase.shortBreak;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final isDone = i < done;
        final isCurrent = inFocus && i == done;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 5),
          width: isCurrent ? 26 : 10,
          height: 10,
          decoration: BoxDecoration(
            color: isDone
                ? gradient.first
                : isCurrent
                    ? gradient.first.withOpacity(0.5)
                    : colors.border.withOpacity(0.5),
            borderRadius: BorderRadius.circular(10),
          ),
        );
      }),
    );
  }

  // ═══════════════════════════════════════════
  //  کنترل‌ها
  // ═══════════════════════════════════════════
  Widget _buildControls(
      PomodoroPhase phase, List<Color> gradient, AppColors colors) {
    final isRunning = _service.isRunning.value;
    final isIdle =
        phase == PomodoroPhase.idle || phase == PomodoroPhase.done;

    return Column(
      children: [
        // ── دکمه‌ی اصلی ──
        GestureDetector(
          onTap: () {
            HapticFeedback.mediumImpact();
            if (isIdle) {
              _service.start();
            } else if (isRunning) {
              _service.pause();
            } else {
              _service.resume();
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: gradient.first.withOpacity(0.35),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Icon(
                isIdle || !isRunning
                    ? Icons.play_arrow_rounded
                    : Icons.pause_rounded,
                key: ValueKey(isIdle ? 'play' : (isRunning ? 'pause' : 'resume')),
                size: 40,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        // ── دکمه‌های ثانویه ──
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSecondaryBtn(
              colors: colors,
              icon: Icons.replay_rounded,
              label: 'از اول',
              onTap: () {
                HapticFeedback.lightImpact();
                _service.reset();
              },
            ),
            if (!isIdle) ...[
              const SizedBox(width: 40),
              _buildSecondaryBtn(
                colors: colors,
                icon: Icons.skip_next_rounded,
                label: 'رد کردن',
                onTap: () {
                  HapticFeedback.lightImpact();
                  _service.skip();
                },
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildSecondaryBtn({
    required AppColors colors,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colors.border.withOpacity(0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: colors.textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}