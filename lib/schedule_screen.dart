import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'app_colors.dart';
import 'curriculum.dart';
import 'my_schedule_screen.dart';
import 'schedule_questionnaire.dart';
import 'schedule/models/user_answers.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  bool _hasSchedule = false;
  bool _isLoading = true;
  String _userField = 'شبکه و نرم‌افزار';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _hasSchedule = prefs.getBool('hasSchedule') ?? false;
      _userField = prefs.getString('field') ?? 'شبکه و نرم‌افزار';
      _isLoading = false;
    });
  }

  void _startQuestionnaire() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ScheduleQuestionnaire(
          userField: _userField,   // ⚡ از prefs
        ),
      ),
    );
  }

    void _openSchedule() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MyScheduleScreen(
          answers: UserAnswers(
            goal: 'konkur',
            monthsAvailable: 3,
            selectedLessons: const {}, // 🆕
            timeOfDay: 'morning',
            hoursPerDay: 4,
            daysPerWeek: 5,
            groupStrengths: {},
            grade: 'دوازدهم',
            field: _userField,
          ),
        ),
      ),
    );
  }

  Future<void> _resetSchedule() async {
    final colors = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        backgroundColor: colors.cardBackground,
        title: Text(
          'ساخت برنامه‌ی جدید',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        content: Text(
          'برنامه‌ی فعلی پاک میشه. مطمئنی؟',
          style: TextStyle(
            color: colors.textSecondary,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'لغو',
              style: TextStyle(color: colors.textTertiary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'بله',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSchedule', false);
    await prefs.remove('scheduleData');

    if (!mounted) return;
    setState(() => _hasSchedule = false);
    _startQuestionnaire();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: CircularProgressIndicator(
            color: context.colors.gradientStart,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 60),   // ← padding کمتر
          child: _hasSchedule
              ? _buildHasSchedule()
              : _buildNoSchedule(),
        ),
      ),
    );
  }

  // ==========================================================
  //                  حالت ۱: برنامه نداره
  // ==========================================================
  Widget _buildNoSchedule() {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),   // ← از 10 به 6

        // ============ لوگو با پس‌زمینه‌ی گرادیانت ملایم ============
                // ============ لوگو با پس‌زمینه‌ی گرادیانت ملایم ============
        Container(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),   // ← از 24 به 40
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(
              colors: [
                colors.gradientStart.withOpacity(0.08),
                colors.gradientEnd.withOpacity(0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              const _AnimatedScheduleIllustration(),

              const SizedBox(height: 32),   // ← از 18 به 32

              Text(
                'از کجا شروع کنم؟',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                  height: 1.2,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 16),   // ← از 10 به 16

              Text(
                'می‌خوای برات یه برنامه‌ی درسی شخصی بسازم؟\nفقط چند تا سوال کوتاه ازت می‌پرسم.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: colors.textTertiary,
                  height: 1.8,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),   // ← از 32 به 24

        // ============ دکمه‌ی اصلی ============
        _PulsingButton(
          onTap: _startQuestionnaire,
          colors: colors,
        ),

        const SizedBox(height: 24),   // ← از 32 به 24

        // ============ جداکننده ============
        Row(
          children: [
            Expanded(child: Container(height: 1, color: colors.border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'چطور کار می‌کنه؟',
                style: TextStyle(
                  fontSize: 12,
                  color: colors.textTertiary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            Expanded(child: Container(height: 1, color: colors.border)),
          ],
        ),

        const SizedBox(height: 18),   // ← از 24 به 18

        // ============ مراحل ============
        _buildStep(
          number: '۱',
          title: 'به چند تا سوال جواب می‌دی',
          subtitle: 'درباره‌ی سبک زندگی و درس‌هات',
        ),
        const SizedBox(height: 10),   // ← از 14 به 10
        _buildStep(
          number: '۲',
          title: 'برنامه‌ت ساخته میشه',
          subtitle: 'متناسب با جواب‌های تو',
        ),
        const SizedBox(height: 10),   // ← از 14 به 10
        _buildStep(
          number: '۳',
          title: 'هر روز تیک می‌زنی',
          subtitle: 'و پیشرفتت رو دنبال می‌کنی',
        ),
      ],
    );
  }

  // ============ مرحله (با کادر ملایم) ============
  Widget _buildStep({
    required String number,
    required String title,
    required String subtitle,
  }) {
    final colors = context.colors;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,   // ← از 18 به 16
          vertical: 12,     // ← از 16 به 12
        ),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.border.withOpacity(0.6),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ============ عدد درشت ============
            SizedBox(
              width: 46,   // ← از 50 به 46
              child: Text(
                number,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 42,   // ← از 48 به 42
                  fontWeight: FontWeight.w900,
                  color: colors.gradientStart.withOpacity(0.22),
                  height: 1,
                  letterSpacing: -2,
                  fontFamily: 'Georgia',
                  fontFamilyFallback: const [
                    'Times New Roman',
                    'serif',
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),   // ← از 16 به 14

            // ============ متن ============
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                      height: 1.3,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 3),   // ← از 4 به 3
                  Text(
                    subtitle,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.textTertiary,
                      height: 1.4,   // ← از 1.5 به 1.4
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //                  حالت ۲: برنامه داره
  // ==========================================================
  Widget _buildHasSchedule() {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'برنامه درسی',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'اینجا می‌تونی برنامه‌ت رو ببینی',
          style: TextStyle(
            fontSize: 13,
            color: colors.textTertiary,
          ),
        ),
        const SizedBox(height: 24),
        _buildScheduleCard(),
        const SizedBox(height: 14),
        _buildTodayProgressCard(),
        const SizedBox(height: 14),
        _buildWeekProgressCard(),
        const SizedBox(height: 24),
        _buildResetButton(),
      ],
    );
  }

  // ============ کارت «برنامه من» ============
  Widget _buildScheduleCard() {
    final colors = context.colors;

    return GestureDetector(
      onTap: _openSchedule,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colors.gradientStart, colors.gradientEnd],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.book_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'از کجا شروع کنم؟',
                      style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'برای دیدن برنامه بزن',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: colors.iconInactive,
            ),
          ],
        ),
      ),
    );
  }

  // ============ کارت پیشرفت امروز ============
  Widget _buildTodayProgressCard() {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.today_rounded,
                size: 18,
                color: colors.gradientStart,
              ),
              const SizedBox(width: 8),
              Text(
                'پیشرفت امروز',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: CircularProgressIndicator(
                        value: 0.6,
                        strokeWidth: 8,
                        backgroundColor: colors.divider,
                        valueColor: AlwaysStoppedAnimation(
                          colors.gradientStart,
                        ),
                      ),
                    ),
                    Text(
                      '۶۰٪',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '۳ از ۵ جلسه',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ادامه بده، داری خوب پیش می‌ری',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============ کارت پیشرفت هفته ============
  Widget _buildWeekProgressCard() {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.trending_up_rounded,
                size: 18,
                color: colors.gradientStart,
              ),
              const SizedBox(width: 8),
              Text(
                'پیشرفت این هفته',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '۱۲ از ۲۳ جلسه',
                style: TextStyle(
                  fontSize: 14,
                  color: colors.textSecondary,
                ),
              ),
              Text(
                '۵۳٪',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: colors.gradientStart,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: 0.53,
              minHeight: 10,
              backgroundColor: colors.divider,
              valueColor: AlwaysStoppedAnimation(
                colors.gradientStart,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============ دکمه ساخت مجدد ============
  Widget _buildResetButton() {
    final colors = context.colors;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: _resetSchedule,
        icon: Icon(
          Icons.refresh_rounded,
          color: colors.gradientStart,
        ),
        label: Text(
          'ساخت برنامه‌ی جدید',
          style: TextStyle(
            color: colors.gradientStart,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: colors.gradientStart.withOpacity(0.3),
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: colors.cardBackground,
        ),
      ),
    );
  }
}

// ==========================================================
//          تصویر اصلی: تقویم با تیک + ستاره‌ها
// ==========================================================

class _AnimatedScheduleIllustration extends StatefulWidget {
  const _AnimatedScheduleIllustration();

  @override
  State<_AnimatedScheduleIllustration> createState() =>
      _AnimatedScheduleIllustrationState();
}

class _AnimatedScheduleIllustrationState
    extends State<_AnimatedScheduleIllustration>
    with TickerProviderStateMixin {
  late AnimationController _floatController;
  late AnimationController _glowController;
  late AnimationController _sparkleController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
  }

  @override
  void dispose() {
    _floatController.dispose();
    _glowController.dispose();
    _sparkleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _floatController,
        _glowController,
        _sparkleController,
      ]),
      builder: (context, child) {
        final floatOffset = -6 * _floatController.value;   // ← از 8 به 6
        final glowValue = _glowController.value;

        return Transform.translate(
          offset: Offset(0, floatOffset),
          child: SizedBox(
            width: 140,   // ← از 180 به 140
            height: 140,  // ← از 180 به 140
            child: Stack(
              alignment: Alignment.center,
              children: [
                // ============ هاله‌ی نورانی ============
                Container(
                  width: 128 + (glowValue * 15),   // ← کوچیک‌تر
                  height: 128 + (glowValue * 15),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        colors.gradientStart.withOpacity(0.2),
                        colors.gradientStart.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),

                // ============ کارت تقویم اصلی ============
                Container(
                  width: 90,    // ← از 110 به 90
                  height: 90,   // ← از 110 به 90
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),   // ← از 28 به 24
                    gradient: LinearGradient(
                      colors: [
                        colors.gradientStart,
                        colors.gradientEnd,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colors.gradientStart.withOpacity(
                          0.4 + (glowValue * 0.15),
                        ),
                        blurRadius: 20 + (glowValue * 12),   // ← کمتر
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // ============ تقویم ============
                      const Center(
                        child: Icon(
                          Icons.calendar_month_rounded,
                          size: 46,   // ← از 56 به 46
                          color: Colors.white,
                        ),
                      ),

                      // ============ تیک روی تقویم ============
                      Positioned(
                        bottom: 8,    // ← از 10 به 8
                        right: 8,
                        child: Container(
                          width: 28,   // ← از 34 به 28
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 18,   // ← از 22 به 18
                            color: colors.gradientStart,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ============ ستاره ۱ ============
                Positioned(
                  top: 15 + (4 * _glowController.value),
                  left: 15,
                  child: _buildSparkle(
                    colors.gradientStart,
                    _sparkleController.value,
                  ),
                ),

                // ============ ستاره ۲ ============
                Positioned(
                  top: 25,
                  right: 20 - (4 * _glowController.value),
                  child: _buildSparkle(
                    colors.gradientEnd,
                    1 - _sparkleController.value,
                  ),
                ),

                // ============ ستاره ۳ ============
                Positioned(
                  bottom: 25,
                  left: 25,
                  child: _buildSparkle(
                    colors.gradientEnd,
                    _sparkleController.value,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSparkle(Color color, double animationValue) {
    final opacity = 0.3 + (animationValue * 0.7);
    final scale = 0.7 + (animationValue * 0.3);

    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        child: Icon(
          Icons.auto_awesome,
          size: 12,   // ← از 14 به 12
          color: color,
        ),
      ),
    );
  }
}

// ==========================================================
//                  دکمه‌ی pulse
// ==========================================================

class _PulsingButton extends StatefulWidget {
  final VoidCallback onTap;
  final AppColors colors;

  const _PulsingButton({
    required this.onTap,
    required this.colors,
  });

  @override
  State<_PulsingButton> createState() => _PulsingButtonState();
}

class _PulsingButtonState extends State<_PulsingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 1.0 + (_controller.value * 0.012);
        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: double.infinity,
            height: 62,   // ← از 68 به 62
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  colors: [
                    widget.colors.gradientStart,
                    widget.colors.gradientEnd,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.colors.gradientStart.withOpacity(
                      0.3 + (_controller.value * 0.1),
                    ),
                    blurRadius: 18 + (_controller.value * 8),
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: widget.onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'بزن بریم',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(width: 10),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}