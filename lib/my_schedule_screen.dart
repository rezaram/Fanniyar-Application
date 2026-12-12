import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';
import 'app_colors.dart';
import 'schedule_notifier.dart';
import 'intro_screen.dart';
import 'services/dropped_blocks_service.dart';
import 'schedule/models/user_answers.dart';
import 'schedule/models/skipped_item.dart';
import 'schedule/models/schedule_plan.dart';

import 'schedule/models/week_schedule.dart';
import 'schedule/models/day_schedule.dart';
import 'schedule/models/study_block.dart';
import 'schedule/models/missed_action.dart';
import 'schedule/models/missed_session.dart';

import 'schedule/generator/schedule_generator.dart';
import 'schedule/generator/schedule_generator_407.dart'; // 🆕
import 'services/catchup_service.dart';
import 'services/missed_sessions_service.dart';
import 'services/done_blocks_service.dart';

import 'widgets/missed_sessions_card.dart';

import 'utils/persian_date.dart';
import 'day_detail_screen.dart';
import 'week_detail_screen.dart';
import 'screens/archive_screen.dart';
import 'services/skipped_blocks_service.dart';

class MyScheduleScreen extends StatefulWidget {
  final UserAnswers answers;

  const MyScheduleScreen({
    super.key,
    required this.answers,
  });

  @override
  State<MyScheduleScreen> createState() => _MyScheduleScreenState();
}

class _MyScheduleScreenState extends State<MyScheduleScreen> {
  late SchedulePlan _plan;
  bool _isLoading = true;
  Set<String> _doneIds = {};
  Set<String> _caughtUpIds = {};
  Set<String> _skippedIds = {};
  final Map<String, MissedAction> _missedActions = {};
  final Map<String, AssignedSlot> _missedSlots = {};
  bool _missedApplied = false;
  bool _warningShown = false;
  List<MissedSession> _missedSessions = [];
  bool _warningDismissed = false;

  @override
  void initState() {
    super.initState();
    _generatePlan();
    _loadDone();
    _loadWarningDismissed();
  }
Future<void> _loadWarningDismissed() async {
  final prefs = await SharedPreferences.getInstance();
  final dismissedDate = prefs.getString('warningDismissedDate');
  if (dismissedDate == null) return;

  final now = DateTime.now();
  final today = '${now.year}-${now.month}-${now.day}';
  if (dismissedDate == today) {
    if (!mounted) return;
    setState(() => _warningDismissed = true);
  }
}

Future<void> _dismissWarning() async {
  setState(() => _warningDismissed = true);
  final prefs = await SharedPreferences.getInstance();
  final now = DateTime.now();
  await prefs.setString(
    'warningDismissedDate',
    '${now.year}-${now.month}-${now.day}',
  );
}
  Future<void> _loadDone() async {
    final ids = await DoneBlocksService.load();
    final caughtUp = await MissedSessionsService.getCaughtUpIds();
    final skipped = await SkippedBlocksService.loadIds();
    if (!mounted) return;
    setState(() {
      _doneIds = ids;
      _caughtUpIds = caughtUp;
      _skippedIds = skipped;
    });
  }

  void _generatePlan() {
    // 🆕 سوییچ بین 406 و 407
    final plan = widget.answers.grade == 'یازدهم'
        ? ScheduleGenerator407(widget.answers).generatePlan()
        : ScheduleGenerator(widget.answers).generatePlan();
    _plan = plan;
    setState(() => _isLoading = false);
  }

  void _showWarningDialog() {
    if (!mounted) return;
    final colors = context.colors;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          backgroundColor: colors.cardBackground,
          title: Row(
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'وقت کمه!',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 320,
            child: Text(
              _plan.warning ?? '',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: colors.textSecondary,
                height: 1.7,
                fontSize: 13,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'باشه',
                style: TextStyle(
                  color: colors.gradientStart,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWarningBanner() {
    final colors = context.colors;
    const warnColor = Color(0xFFF59E0B);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: warnColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: warnColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: warnColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: warnColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'وقت کمه!',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _plan.warning ?? '',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: colors.textSecondary,
                    height: 1.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _dismissWarning,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: warnColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: warnColor.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 16,
                color: warnColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _blockId(DaySchedule day, StudyBlock block) => makeBlockId(
        date: day.date,
        unitId: block.unitId,
        kind: block.kind,
        partNumber: block.partNumber,
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: colors.background,
        body: Center(
          child: CircularProgressIndicator(color: colors.gradientStart),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'برنامه من',
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          centerTitle: true,
          actions: [
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: GestureDetector(
                onTap: _showIntro,
                child: Container(
                  width: 42,
                  height: 42,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.gradientStart.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.gradientStart.withOpacity(0.25),
                      width: 1.2,
                    ),
                  ),
                  child: Icon(
                    Icons.help_outline_rounded,
                    color: colors.gradientStart,
                    size: 22,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ⚡ بنر «آماده‌شو» یا کارت HERO امروز
              if (_daysUntilStart > 0) ...[
                _buildReadyToStartBanner(_daysUntilStart),
                const SizedBox(height: 16),
              ] else ...[
                _buildTodayHero(),
                const SizedBox(height: 16),
              ],

              // ⚡ بنر هشدار (اگه warning داره)
              if (_plan.warning != null && !_warningDismissed) ...[
                _buildWarningBanner(),
                const SizedBox(height: 16),
              ],

              // ⚡ کارت عقب‌افتاده (اگه وجود داره)
              _buildMissedSessions(),
              // ⚡ سه کارت آمار (کوچیک)
              _buildMiniStatsRow(),
              const SizedBox(height: 24),

              // ⚡ این هفته (۷ روز)
              _buildRestOfWeekSection(),
              const SizedBox(height: 24),

              // ⚡ هفته‌های بعدی
              _buildNextWeeksSection(),
              const SizedBox(height: 24),

              _buildArchiveButton(),
              const SizedBox(height: 12),
              // ⚡ دکمه‌ی برنامه‌ریزی مجدد
              _buildRegenerateButton(),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //              داده‌ها
  // ==========================================================
  WeekSchedule? get _currentWeek {
    if (_plan.weeks.isEmpty) return null;
    final idx = _plan.currentWeekIndex.clamp(0, _plan.weeks.length - 1);
    return _plan.weeks[idx];
  }

  /// ⚡ چند روز تا شروع برنامه مونده
  int get _daysUntilStart {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startOnly = DateTime(
      _plan.startDate.year,
      _plan.startDate.month,
      _plan.startDate.day,
    );
    final diff = startOnly.difference(today).inDays;
    return diff > 0 ? diff : 0;
  }

  /// ⚡ آیا امروز روز اول برنامه‌ست؟
  bool get _isFirstDay {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startOnly = DateTime(
      _plan.startDate.year,
      _plan.startDate.month,
      _plan.startDate.day,
    );
    return today == startOnly;
  }

  DaySchedule? get _today {
    final w = _currentWeek;
    if (w == null) return null;
    final now = DateTime.now();
    final td = DateTime(now.year, now.month, now.day);

    for (final d in w.days) {
      final dd = DateTime(d.date.year, d.date.month, d.date.day);
      if (dd == td) return d;
    }

    for (final d in w.days) {
      if (!d.isRestDay) return d;
    }

    return w.days.isNotEmpty ? w.days.first : null;
  }

  List<DaySchedule> get _allWeek {
    final w = _currentWeek;
    if (w == null) return [];
    return w.days;
  }

  List<WeekSchedule> get _nextWeeks {
    final start = _plan.currentWeekIndex + 1;
    if (start >= _plan.weeks.length) return [];
    return _plan.weeks.sublist(start);
  }

  // ==========================================================
  //              نوار باریک شمارش معکوس
  // ==========================================================
  Widget _buildCompactCountdownBar() {
    final colors = context.colors;
    final now = DateTime.now();
    final totalDays = _plan.examDate.difference(_plan.startDate).inDays;
    final elapsedDays = now.difference(_plan.startDate).inDays;
    final remainingDays = _plan.examDate.difference(now).inDays;
    final progress = totalDays > 0
        ? (elapsedDays / totalDays).clamp(0.0, 1.0)
        : 0.0;

    final months = remainingDays ~/ 30;
    final days = remainingDays % 30;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.border.withOpacity(0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.gradientStart.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.hourglass_bottom_rounded,
                  size: 18,
                  color: colors.gradientStart,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      months > 0
                          ? '$months ماه و $days روز مونده'
                          : '$remainingDays روز مونده',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'تا کنکور فنی',
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$remainingDays',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: colors.gradientStart,
                  height: 1,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: 0, end: progress),
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 5,
                  backgroundColor: colors.border,
                  valueColor: AlwaysStoppedAnimation(
                    colors.gradientStart,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //              سه کارت آمار کوچیک
  // ==========================================================
  Widget _buildMiniStatsRow() {
    final colors = context.colors;
    final currentWeekIdx = _plan.currentWeekIndex;

    int totalAll = 0;
    int doneAll = 0;
    for (final w in _plan.weeks) {
      for (final d in w.days) {
        for (final b in d.blocks) {
          if (b.isBreak) continue;
          totalAll++;
          if (_doneIds.contains(_blockId(d, b))) doneAll++;
        }
      }
    }
    final overallProgress = totalAll == 0 ? 0.0 : doneAll / totalAll;
    final overallPercent = (overallProgress * 100).toInt();

    final now = DateTime.now();
    final daysRemaining = _plan.examDate.difference(now).inDays;

    return Row(
      children: [
        Expanded(
          child: _buildMiniStat(
            icon: Icons.today_rounded,
            color: const Color(0xFF8B5CF6),
            value: '${currentWeekIdx + 1}',
            label: 'هفته جاری',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildMiniStat(
            icon: Icons.insights_rounded,
            color: const Color(0xFF10B981),
            value: '$overallPercent٪',
            label: 'پیشرفت کل',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildMiniStat(
            icon: Icons.hourglass_bottom_rounded,
            color: const Color(0xFFEF4444),
            value: '$daysRemaining',
            label: 'روز مونده',
          ),
        ),
      ],
    );
  }

  // ==========================================================
  //              بنر «برنامه‌ت آماده‌ست» (قبل از شروع)
  // ==========================================================
  Widget _buildReadyToStartBanner(int daysUntil) {
    final colors = context.colors;
    final startP = PersianDate.fromDateTime(_plan.startDate);

    const gradientColors = [
      Color(0xFF8B5CF6),
      Color(0xFF6366F1),
      Color(0xFF3B82F6),
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withOpacity(0.4),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.25),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🚀',
                                style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 6),
                            Text(
                              daysUntil == 1
                                  ? 'شروع از فردا'
                                  : 'شروع از ${toPersianNumber(daysUntil)} روز دیگه',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${startP.day} ${startP.monthName}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 1.5,
                          ),
                        ),
                        child: const Center(
                          child:
                              Text('📚', style: TextStyle(fontSize: 30)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'برنامه‌ت آماده‌ست!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                height: 1.2,
                                letterSpacing: -0.5,
                                shadows: [
                                  Shadow(
                                    color: Colors.black26,
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              daysUntil == 1
                                  ? 'از فردا رسماً شروع می‌شه'
                                  : 'از ${toPersianNumber(daysUntil)} روز دیگه شروع می‌شه',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Text('💡',
                                style: TextStyle(fontSize: 18)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'برنامه‌ت رو ببین 👀',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'برنامه‌ی این هفته و هفته‌ی آینده رو می‌تونی از بخش‌های پایین ببینی 👇',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  height: 1.6,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: -60,
              right: -50,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.15),
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -80,
              left: -60,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.1),
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStat({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: colors.textPrimary,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: colors.textTertiary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.25), width: 1.2),
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: colors.textPrimary,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: colors.textTertiary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //              کارت HERO امروز
  // ==========================================================
  Widget _buildTodayHero() {
    final colors = context.colors;
    final today = _today;

    if (today == null) return const SizedBox.shrink();

    final persianDate = PersianDate.fromDateTime(today.date);

    if (today.isRestDay) {
      return _buildRestDayHero(today, persianDate, colors);
    }

    final studyBlocks = today.blocks.where((b) => !b.isBreak).toList();
    final totalCount = studyBlocks.length;
    final doneCount = studyBlocks
        .where((b) => _doneIds.contains(_blockId(today, b)))
        .length;
    final progress = totalCount == 0 ? 0.0 : doneCount / totalCount;
    final totalMin = studyBlocks.fold<int>(
      0,
      (sum, b) => sum + b.durationMinutes,
    );
    final totalHours = (totalMin / 60).toStringAsFixed(1);
    final percent = (progress * 100).toInt();

    final isComplete = progress >= 1.0 && totalCount > 0;

    final List<Color> gradientColors = isComplete
        ? const [
            Color(0xFF059669),
            Color(0xFF10B981),
            Color(0xFF34D399),
          ]
        : const [
            Color(0xFF8B5CF6),
            Color(0xFF6366F1),
            Color(0xFF3B82F6),
            Color(0xFF0891B2),
          ];

    return GestureDetector(
      onTap: () => _openDayDetail(today),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: gradientColors[0].withOpacity(0.4),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
            BoxShadow(
              color: gradientColors[2].withOpacity(0.2),
              blurRadius: 40,
              offset: const Offset(0, 20),
              spreadRadius: -5,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradientColors,
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isComplete ? '🎉' : '📍',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isComplete ? 'تموم شد' : 'امروز',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${today.dayName}، ${persianDate.day} ${persianDate.monthName}',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$percent',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 58,
                            fontWeight: FontWeight.w900,
                            height: 1,
                            letterSpacing: -2,
                            shadows: [
                              Shadow(
                                color: Colors.black26,
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding:
                              const EdgeInsets.only(bottom: 10, right: 4),
                          child: Text(
                            '٪',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              isComplete
                                  ? 'کامل انجام دادی ✨'
                                  : (progress > 0
                                      ? 'داری خوب پیش می‌ری'
                                      : 'آماده‌ای شروع کنی؟'),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          tween: Tween(begin: 0, end: progress),
                          builder: (context, value, _) {
                            return Align(
                              alignment: Alignment.centerRight,
                              child: FractionallySizedBox(
                                widthFactor: value.clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withOpacity(0.75),
                                        Colors.white,
                                      ],
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _buildHeroStat(
                          icon: Icons.book_rounded,
                          text: '$doneCount از $totalCount',
                        ),
                        const SizedBox(width: 18),
                        _buildHeroStat(
                          icon: Icons.timer_rounded,
                          text: '$totalHours ساعت',
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ],
                    ),
                    // ⚡ راهنما (فقط روز اول)

                  ],
                ),
              ),
              Positioned(
                top: -50,
                left: -50,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -80,
                right: -60,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withOpacity(0.08),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Transform.rotate(
                      angle: 0.45,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Transform.translate(
                          offset: const Offset(85, -85),
                          child: Container(
                            width: 220,
                            height: 900,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withOpacity(0.22),
                                  Colors.white.withOpacity(0.08),
                                  Colors.white.withOpacity(0.0),
                                ],
                                stops: const [0.0, 0.4, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //              کارت HERO روز تعطیل
  // ==========================================================
  Widget _buildRestDayHero(
    DaySchedule today,
    PersianDate persianDate,
    AppColors colors,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withOpacity(0.35),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFF59E0B),
                    Color(0xFFF97316),
                    Color(0xFFEF4444),
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.25),
                            width: 1,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('🌴', style: TextStyle(fontSize: 14)),
                            SizedBox(width: 6),
                            Text(
                              'تعطیل',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${today.dayName}، ${persianDate.day} ${persianDate.monthName}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child:
                              Text('☕', style: TextStyle(fontSize: 30)),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'امروز استراحت کن!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                height: 1.2,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'بدن و ذهن نیاز به استراحت دارن.\nفردا با انرژی بیشتر ادامه بده 💪',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 13,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.tips_and_updates_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'یه مرور سبک یا یه کتاب غیردرسی هم می‌تونه مفید باشه',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.95),
                              fontSize: 12,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: -60,
              right: -60,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.15),
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -80,
              left: -40,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.1),
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroStat({required IconData icon, required String text}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.85), size: 15),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildPillStat({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required AppColors colors,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: colors.textPrimary,
              height: 1,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: colors.textTertiary,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required AppColors colors,
  }) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 13, color: color),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: colors.textPrimary,
            height: 1,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colors.textTertiary,
            height: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoLine({
    required IconData icon,
    required String text,
    required AppColors color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 13, color: color.textTertiary),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontSize: 11.5,
            color: color.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildArrowButton({
    required IconData icon,
    required bool enabled,
    VoidCallback? onTap,
  }) {
    final colors = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled
              ? colors.gradientStart.withOpacity(0.1)
              : colors.divider.withOpacity(0.5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled ? colors.gradientStart : colors.textTertiary,
        ),
      ),
    );
  }

  Widget _buildSummaryStat({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          '$value $label',
          style: TextStyle(
            fontSize: 12,
            color: colors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  //              این هفته (همه‌ی ۷ روز)
  // ==========================================================
  Widget _buildRestOfWeekSection() {
    final colors = context.colors;
    final days = _allWeek;

    if (days.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: colors.gradientStart,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'این هفته',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _buildSmallDayCard(days[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildSmallDayCard(DaySchedule day) {
    final colors = context.colors;
    final persianDate = PersianDate.fromDateTime(day.date);
    final isRest = day.isRestDay;
    final studyBlocks = day.blocks.where((b) => !b.isBreak).toList();
    final totalCount = studyBlocks.length;
    final doneCount = studyBlocks
        .where((b) => _doneIds.contains(_blockId(day, b)))
        .length;
    final progress = totalCount == 0 ? 0.0 : doneCount / totalCount;
    final isComplete = progress >= 1.0 && totalCount > 0;
    final isStarted = progress > 0 && !isComplete;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dayDate = DateTime(
      day.date.year,
      day.date.month,
      day.date.day,
    );
    final isToday = dayDate == today;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardBg = isRest
        ? (isDark
            ? colors.divider.withOpacity(0.5)
            : colors.divider.withOpacity(0.3))
        : (isToday && isDark
            ? colors.gradientStart.withOpacity(0.08)
            : colors.cardBackground);

    final borderColor = isToday
        ? colors.gradientStart
        : (isComplete
            ? const Color(0xFF10B981)
            : (isRest
                ? colors.border.withOpacity(0.5)
                : (isDark
                    ? colors.border.withOpacity(0.9)
                    : colors.border)));

    final double borderWidth = isToday
        ? 2.5
        : (isComplete ? 2.0 : 1.5);

    return GestureDetector(
      onTap: isRest ? null : () => _openDayDetail(day),
      child: Container(
        width: 110,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: borderColor,
            width: borderWidth,
          ),
          boxShadow: isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: isToday
                        ? colors.gradientStart.withOpacity(0.25)
                        : Colors.black.withOpacity(0.06),
                    blurRadius: isToday ? 12 : 10,
                    offset: const Offset(0, 3),
                  ),
                  if (isToday)
                    BoxShadow(
                      color: colors.gradientStart.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                      spreadRadius: -2,
                    ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isToday)
                  Container(
                    margin: const EdgeInsets.only(left: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: colors.gradientStart,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text(
                      'امروز',
                      style: TextStyle(
                        fontSize: 7,
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    day.dayName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: isRest
                          ? colors.textTertiary
                          : colors.textPrimary,
                    ),
                  ),
                ),
                if (!isRest && isComplete)
                  const Text('✅', style: TextStyle(fontSize: 11)),
              ],
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: isRest
                        ? [
                            colors.textTertiary,
                            colors.textTertiary.withOpacity(0.5),
                          ]
                        : (isToday
                            ? [
                                colors.gradientStart,
                                colors.gradientEnd,
                              ]
                            : (isComplete
                                ? [
                                    const Color(0xFF10B981),
                                    const Color(0xFF06B6D4),
                                  ]
                                : [
                                    colors.gradientStart.withOpacity(0.55),
                                    colors.gradientEnd.withOpacity(0.55),
                                  ])),
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: Text(
                    '${persianDate.day}',
                    style: TextStyle(
                      fontSize: isToday ? 42 : 36,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1,
                      letterSpacing: -2,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    persianDate.monthName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isRest
                          ? colors.textTertiary
                          : (isToday
                              ? colors.gradientStart
                              : colors.textSecondary),
                      height: 1,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (!isRest && (isStarted || isComplete))
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  tween: Tween(begin: 0, end: progress),
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 4,
                      backgroundColor:
                          isDark ? colors.border : colors.divider,
                      valueColor: AlwaysStoppedAnimation(
                        isComplete
                            ? const Color(0xFF10B981)
                            : colors.gradientStart,
                      ),
                    );
                  },
                ),
              )
            else if (isRest)
              Text(
                'تعطیل',
                style: TextStyle(
                  fontSize: 10,
                  color: colors.textTertiary,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              Text(
                '$totalCount جلسه',
                style: TextStyle(
                  fontSize: 10,
                  color: colors.textTertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (!isRest && (isStarted || isComplete)) ...[
              const SizedBox(height: 3),
              Text(
                '$doneCount/$totalCount',
                style: TextStyle(
                  fontSize: 10,
                  color: isComplete
                      ? const Color(0xFF10B981)
                      : colors.textTertiary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //              هفته‌های بعدی
  // ==========================================================
  Widget _buildNextWeeksSection() {
    final colors = context.colors;
    final next = _nextWeeks;

    if (next.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: colors.textTertiary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'هفته‌های بعدی',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 12,
              color: colors.textTertiary,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 145,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: next.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) => _buildNextWeekCard(
                next[i],
                isNext: i == 0,        // ⚡ فقط هفته‌ی بعد باز
                isFinal: next[i] == _plan.weeks.last,
              ),
          ),
        ),
      ],
    );
  }

  Widget _buildFinalWeekCard(WeekSchedule week) {
    final colors = context.colors;
    final startP = PersianDate.fromDateTime(week.startDate);
    final endP = PersianDate.fromDateTime(week.endDate);

    final canOpen = week == _plan.weeks[_plan.currentWeekIndex + 1];

    return GestureDetector(
      onTap: canOpen
          ? () => _openNextWeek(week)
          : () => _showLockedDialog(),
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [
              Color(0xFFDC2626),
              Color(0xFFF59E0B),
            ],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF59E0B).withOpacity(0.45),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: -30,
              right: -30,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.35),
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('🏆', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'هفته کنکور',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.3,
                            shadows: [
                              Shadow(
                                color: Colors.black26,
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Icon(
                        canOpen
                            ? Icons.arrow_back_ios_new_rounded
                            : Icons.lock_rounded,
                        size: canOpen ? 10 : 12,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${startP.shortFormatted} تا ${endP.shortFormatted}',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.9),
                          Colors.white.withOpacity(0.3),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'تو می‌تونی! 💪',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.2,
                      shadows: [
                        Shadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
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

  Widget _buildNextWeekCard(
    WeekSchedule week, {
    required bool isNext,
    required bool isFinal,
  }) {
    if (isFinal) return _buildFinalWeekCard(week);
    final colors = context.colors;
    final startP = PersianDate.fromDateTime(week.startDate);
    final endP = PersianDate.fromDateTime(week.endDate);

    final allBlocks = week.days
        .expand((d) => d.blocks.where((b) => !b.isBreak))
        .toList();
    final total = allBlocks.length;
    int done = 0;
    for (final d in week.days) {
      for (final b in d.blocks) {
        if (b.isBreak) continue;
        if (_doneIds.contains(_blockId(d, b))) done++;
      }
    }
    final progress = total == 0 ? 0.0 : done / total;
    final percent = (progress * 100).toInt();
    final isReview = week.isReview;
    final isComplete = progress >= 1.0 && total > 0;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final borderColor = isComplete
        ? const Color(0xFF10B981)
        : (isReview
            ? const Color(0xFFF59E0B).withOpacity(0.6)
            : (isDark
                ? colors.border.withOpacity(0.9)
                : colors.border));

    return GestureDetector(
      onTap: isNext
          ? () => _openNextWeek(week)
          : () => _showLockedDialog(),
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: borderColor,
            width: 1.5,
          ),
          boxShadow: isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isReview)
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(
                      Icons.refresh_rounded,
                      size: 12,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                Expanded(
                  child: Text(
                    isReview
                        ? 'جمع‌بندی'
                        : 'هفته ${toPersianNumber(week.weekNumber)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: isComplete
                          ? const Color(0xFF10B981)
                          : (isReview
                              ? const Color(0xFFF59E0B)
                              : colors.textPrimary),
                    ),
                  ),
                ),
                Icon(
                  isNext
                      ? Icons.arrow_back_ios_new_rounded
                      : Icons.lock_rounded,
                  size: isNext ? 10 : 12,
                  color: isNext
                      ? colors.gradientStart
                      : colors.textTertiary,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${startP.shortFormatted} تا ${endP.shortFormatted}',
              style: TextStyle(
                fontSize: 10,
                color: colors.textTertiary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //              دکمه‌ی برنامه‌ریزی مجدد
  // ==========================================================
  Widget _buildRegenerateButton() {
    final colors = context.colors;

    return GestureDetector(
      onTap: _confirmRegenerate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFF59E0B).withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.refresh_rounded,
                color: Color(0xFFF59E0B),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'برنامه‌ریزی مجدد',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'با سوالات جدید، برنامه‌ت رو از نو بساز',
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
              size: 14,
              color: colors.iconInactive,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArchiveButton() {
    final colors = context.colors;
    final count = _skippedIds.length;

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ArchiveScreen(),
          ),
        );
        await _loadDone();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.border.withOpacity(0.8),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.gradientStart.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.folder_rounded,
                color: colors.gradientStart,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'بایگانی',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'جلسات رد شده',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            if (count > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colors.gradientStart.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: colors.gradientStart,
                  ),
                ),
              ),
            const SizedBox(width: 6),
            Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 14,
              color: colors.iconInactive,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRegenerate() async {
    final colors = context.colors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: colors.cardBackground,
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          title: Row(
            textDirection: TextDirection.rtl,
            children: [
              const Text('🔄', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'برنامه‌ریزی مجدد',
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 320,
            child: Text(
              'برنامه‌ی فعلی پاک میشه و از اول ساخته میشه. مطمئنی؟',
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: colors.textSecondary,
                height: 1.7,
                fontSize: 13,
              ),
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
                backgroundColor: const Color(0xFFF59E0B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'بله، بساز',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSchedule', false);
    await prefs.remove('userAnswers');
    await DoneBlocksService.clear();

    ScheduleNotifier.hasSchedule.value = false;

    if (!mounted) return;

    Navigator.popUntil(context, (route) => route.isFirst);
  }

  // ==========================================================
  //              باز کردن جزئیات روز
  // ==========================================================
  Future<void> _openDayDetail(DaySchedule day) async {
    debugPrint(
        '🔍 BEFORE: ${day.blocks.length} blocks (${day.blocks.where((b) => !b.isBreak).length} study)');

    final mergedDay = await CatchupService.mergeDayWithCatchups(day);

    debugPrint(
        '🔍 AFTER: ${mergedDay.blocks.length} blocks (${mergedDay.blocks.where((b) => !b.isBreak).length} study)');

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DayDetailScreen(day: mergedDay),
      ),
    );
    await _loadDone();
  }

  void _showIntro() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => IntroScreen(
          onContinue: () => Navigator.pop(context),
        ),
      ),
    );
  }

  Widget _buildMissedSessions() {
    final missed = MissedSessionsService.getMissedSessions(
      plan: _plan,
      doneIds: _doneIds,
      caughtUpIds: _caughtUpIds,
      skippedIds: _skippedIds,
    );
    if (missed.isEmpty) return const SizedBox.shrink();

    _missedSessions = missed;

    return MissedSessionsCard(
      sessions: missed,
      actions: _missedActions,
      onAction: _handleMissedAction,
      onApplySingle: _applySingleMissedSession,
      onCatchupAll: _handleCatchupAll,
      onShowAll: _showAllMissed,
    );
  }

  void _showAllMissed() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (modalContext, setModalState) => DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) => Container(
              decoration: BoxDecoration(
                color: context.colors.background,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 12),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.colors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: context.colors.gradientStart,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'همه‌ی جلسات عقب‌افتاده',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.colors.textTertiary,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: MissedSessionsCard(
                        sessions: _missedSessions,
                        actions: _missedActions,
                        onAction: (s, a) {
                          _handleMissedAction(s, a).then((_) {
                            setModalState(() {});
                          });
                        },
                        onApplySingle: (s, a) async {
                          await _applySingleMissedSession(s, a);
                          setModalState(() {});
                        },
                        onCatchupAll: () async {
                          await _handleCatchupAll();
                          setModalState(() {});
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showLockedDialog() {
    final colors = context.colors;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: colors.cardBackground,
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          title: Row(
            textDirection: TextDirection.rtl,
            children: [
              const Text('🔒', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'هنوز باز نشده!',
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 320,
            child: Text(
              'اول هفته‌ی جاری و هفته‌ی بعد رو تموم کن،\nبعد این هفته خودش باز میشه 😊',
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: colors.textSecondary,
                height: 1.7,
                fontSize: 13,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'باشه',
                style: TextStyle(
                  color: colors.gradientStart,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //              مدیریت جلسات عقب‌افتاده
  // ==========================================================
  Future<void> _handleMissedAction(
    MissedSession session,
    MissedAction action,
  ) async {
    final id = makeBlockId(
      date: session.date,
      unitId: session.block.unitId,
      kind: session.originalKind,
      partNumber: session.block.partNumber,
    );

    final current = _missedActions[id] ?? MissedAction.pending;
    if (current == action) {
      setState(() {
        _missedActions[id] = MissedAction.pending;
        _missedSlots.remove(id);
      });
      return;
    }

if (action == MissedAction.catchup) {
  // ⚡ جبران خودکار (بدون BottomSheet)
  final auto = await CatchupService.autoAssign(
    sessions: [session],
    plan: _plan,
    hoursPerDay: widget.answers.hoursPerDay,
    maxEndMin: _computeCatchupMaxEnd(),
    minStartMin: _computeCatchupMinStart(),
    maxDayMinutes: _computeCatchupMaxDayMinutes(),
    existingSlots: _missedSlots,
    hasSchool: widget.answers.hasSchool,   // ⚡ اضافه شد
  );
  final slot = auto[id];
  if (slot == null) {
    _showNoSpaceDialog();
    return;
  }
  setState(() {
    _missedActions[id] = MissedAction.catchup;
    _missedSlots[id] = slot;
  });
  return;
}

    setState(() {
      _missedActions[id] = action;
    });
  }

  int _computeCatchupMinStart() {
    switch (widget.answers.timeOfDay) {
      case 'morning':
        return 7 * 60;
      case 'afternoon':
        return 10 * 60;
      case 'night':
        return 11 * 60;
      default:
        return 10 * 60;
    }
  }

  int _computeCatchupMaxDayMinutes() {
    final base = widget.answers.hoursPerDay * 60;
    return (base * 1.5).round();
  }

  int _computeCatchupMaxEnd() {
    switch (widget.answers.timeOfDay) {
      case 'morning':
        return 22 * 60 + 30;
      case 'afternoon':
        return 23 * 60;
      case 'night':
        return 25 * 60;
      default:
        return 23 * 60;
    }
  }

Future<void> _handleCatchupAll() async {
  final sessions = _missedSessions;
  if (sessions.isEmpty) return;

  // ⚡ جبران خودکار همه
  final auto = await CatchupService.autoAssign(
    sessions: sessions,
    plan: _plan,
    hoursPerDay: widget.answers.hoursPerDay,
    maxEndMin: _computeCatchupMaxEnd(),
    minStartMin: _computeCatchupMinStart(),
    maxDayMinutes: _computeCatchupMaxDayMinutes(),
    hasSchool: widget.answers.hasSchool,   // ⚡ اضافه شد
  );

  if (!mounted) return;

    if (auto.isEmpty) {
      _showNoSpaceDialog();
      return;
    }

    final toApply = <MissedSession>[];
    final assignments = <String, AssignedSlot>{};

    for (final s in sessions) {
      final id = makeBlockId(
        date: s.date,
        unitId: s.block.unitId,
        kind: s.originalKind,
        partNumber: s.block.partNumber,
      );
      final slot = auto[id];
      if (slot != null) {
        toApply.add(s);
        assignments[id] = slot;
      }
    }

    if (toApply.isEmpty) {
      _showNoSpaceDialog();
      return;
    }

    await CatchupService.applyCatchups(
      sessions: toApply,
      assignments: assignments,
    );

    if (!mounted) return;

    setState(() {
      for (final s in toApply) {
        final id = makeBlockId(
          date: s.date,
          unitId: s.block.unitId,
          kind: s.originalKind,
          partNumber: s.block.partNumber,
        );
        _missedActions.remove(id);
        _missedSlots.remove(id);
      }
      _missedSessions.removeWhere((s) {
        final sId = makeBlockId(
          date: s.date,
          unitId: s.block.unitId,
          kind: s.originalKind,
          partNumber: s.block.partNumber,
        );
        return assignments.containsKey(sId);
      });
    });

    final remaining = sessions.length - toApply.length;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            remaining > 0
                ? '✅ ${toApply.length} جبران شد • ⚠️ $remaining جا نشد'
                : '✅ همه‌ی ${toApply.length} جلسه جبران شد',
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        backgroundColor: context.colors.gradientStart,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 4),
      ),
    );

    await _loadDone();
  }

  List<StudyBlock> _slotsToBlocks(Map<String, AssignedSlot> slots) {
    final result = <StudyBlock>[];
    for (final slot in slots.values) {
      result.add(StudyBlock(
        timeStart: _mToT(slot.startMin),
        timeEnd: _mToT(slot.endMin),
        lessonId: '_catchup',
        lessonName: 'جبرانی',
        durationMinutes: slot.endMin - slot.startMin,
        color: const Color(0xFF10B981),
        priority: BlockPriority.medium,
      ));
    }
    return result;
  }

  void _showNoSpaceDialog() {
    final colors = context.colors;
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          backgroundColor: colors.cardBackground,
          title: Row(
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'جا نیست',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 300,
            child: Text(
              'روزهای آینده پر هستن و جای کافی برای این جلسه نیست.\n\nمی‌تونی:\n• خودت یه روز انتخاب کنی\n• جلسه رو رد کنی',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: colors.textSecondary,
                height: 1.7,
                fontSize: 13,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'باشه',
                style: TextStyle(
                  color: colors.gradientStart,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _applySingleMissedSession(
    MissedSession session,
    MissedAction action,
  ) async {
    final id = makeBlockId(
      date: session.date,
      unitId: session.block.unitId,
      kind: session.originalKind,
      partNumber: session.block.partNumber,
    );

if (action == MissedAction.catchup) {
  AssignedSlot? slot = _missedSlots[id];
  if (slot == null) {
    final auto = await CatchupService.autoAssign(
      sessions: [session],
      plan: _plan,
      hoursPerDay: widget.answers.hoursPerDay,
      maxEndMin: _computeCatchupMaxEnd(),
      minStartMin: _computeCatchupMinStart(),
      maxDayMinutes: _computeCatchupMaxDayMinutes(),
      existingSlots: _missedSlots,
      hasSchool: widget.answers.hasSchool,   // ⚡ اضافه شد
    );
    slot = auto[id];
  }
  if (slot == null) {
    _showNoSpaceDialog();
    return;
  }

      await CatchupService.applyCatchups(
        sessions: [session],
        assignments: {id: slot},
      );

      if (!mounted) return;
      setState(() {
        _missedActions.remove(id);
        _missedSlots.remove(id);
        _missedSessions.removeWhere((s) {
          final sId = makeBlockId(
            date: s.date,
            unitId: s.block.unitId,
            kind: s.originalKind,
            partNumber: s.block.partNumber,
          );
          return sId == id;
        });
      });

      final persianDate = PersianDate.fromDateTime(slot.date);
      final dayName = PersianDate.getWeekDayName(slot.date);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              '✅ ${session.block.lessonName} ← $dayName، ${persianDate.shortFormatted}',
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          backgroundColor: context.colors.gradientStart,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } else if (action == MissedAction.skipped) {
      final skippedItem = SkippedItem(
        blockId: id,
        date: session.date,
        lessonId: session.block.lessonId,
        lessonName: session.block.lessonName,
        unitId: session.block.unitId,
        unitName: session.block.unitName,
        kind: session.block.kind,
        partNumber: session.block.partNumber,
        totalParts: session.block.totalParts,
        durationMinutes: session.block.durationMinutes,
        colorValue: session.block.color.value,
        skippedAt: DateTime.now(),
      );
      await SkippedBlocksService.add(skippedItem);

      if (!mounted) return;
      setState(() {
        _missedActions.remove(id);
        _missedSlots.remove(id);
        _missedSessions.removeWhere((s) {
          final sId = makeBlockId(
            date: s.date,
            unitId: s.block.unitId,
            kind: s.originalKind,
            partNumber: s.block.partNumber,
          );
          return sId == id;
        });
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              '✅ ${session.block.lessonName} به بایگانی رفت',
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          backgroundColor: context.colors.gradientStart,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    await _loadDone();
  }

  // ==========================================================
  //              Helpers
  // ==========================================================
  DaySchedule? _findDayByDate(DateTime date) {
    for (final week in _plan.weeks) {
      for (final day in week.days) {
        if (day.date.year == date.year &&
            day.date.month == date.month &&
            day.date.day == date.day) {
          return day;
        }
      }
    }
    return null;
  }

  int _tToM(String t) {
    if (t.isEmpty) return 0;
    final p = t.split(':');
    if (p.length < 2) return 0;
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  String _mToT(int m) {
    final h = (m ~/ 60) % 24;
    final mm = m % 60;
    return '${h.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}';
  }

  Future<void> _openNextWeek(WeekSchedule week) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WeekDetailScreen(week: week),
      ),
    );
    await _loadDone();
  }
}

class _LevelInfo {
  final String emoji;
  final IconData icon;
  final String title;
  final Color color;
  final String message;

  const _LevelInfo({
    required this.emoji,
    required this.icon,
    required this.title,
    required this.color,
    required this.message,
  });
}