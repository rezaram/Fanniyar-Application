import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account_screen.dart';
import 'app_theme.dart';
import 'user_data_notifier.dart';
import 'schedule/models/user_answers.dart';
import 'widgets/concours_guide_card.dart';
import 'widgets/motivational_quote.dart';
import 'schedule/models/schedule_plan.dart';
import 'services/progress_service.dart';
import 'services/done_blocks_service.dart';
import 'widgets/study_progress_section.dart';
import 'schedule/generator/schedule_generator.dart';
import 'schedule/generator/schedule_generator_407.dart'; // 🆕
import 'widgets/countdown_banner.dart';
import 'schedule_notifier.dart';
import 'study_notifier.dart';
import 'tour_keys.dart';
import 'toolbox/widgets/backpack_card.dart';
import 'widgets/ai_card.dart';
import 'toolbox/notebook/services/seed_notes.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _userName = '';
  String _userField = '';
  String _userGrade = '';
  bool _isLoading = true;

  SchedulePlan? _plan;
  UserAnswers? _answers;
  Set<String> _doneIds = {};
  List<GroupProgress> _progressGroups = [];

  int _streakDays = 0;
  double _avgDailyHours = 0;
  int _totalStudyHours = 0;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadCountdownData();
    _loadStats();
    SeedNotes.injectOnce();
    UserDataNotifier.name.addListener(_onUserDataChanged);
    UserDataNotifier.field.addListener(_onUserDataChanged);
    UserDataNotifier.grade.addListener(_onUserDataChanged);

    ScheduleNotifier.hasSchedule.addListener(_onScheduleChanged);

    StudyNotifier.revision.addListener(_onStudyChanged);
  }

  @override
  void dispose() {
    UserDataNotifier.name.removeListener(_onUserDataChanged);
    UserDataNotifier.field.removeListener(_onUserDataChanged);
    UserDataNotifier.grade.removeListener(_onUserDataChanged);

    ScheduleNotifier.hasSchedule.removeListener(_onScheduleChanged);
    StudyNotifier.revision.removeListener(_onStudyChanged);
    super.dispose();
  }

  Future<void> _onStudyChanged() async {
    if (!mounted) return;

    _loadStats();

    if (_plan == null || _answers == null) return;

    final doneIds = await DoneBlocksService.load();
    final groups = ProgressService.calculate(
      plan: _plan!,
      doneIds: doneIds,
      answers: _answers!,
    );

    if (!mounted) return;
    setState(() {
      _doneIds = doneIds;
      _progressGroups = groups;
    });
  }

  void _onUserDataChanged() {
    if (!mounted) return;
    setState(() {
      _userName = UserDataNotifier.name.value;
      _userField = UserDataNotifier.field.value;
      _userGrade = UserDataNotifier.grade.value;
    });
  }

  void _onScheduleChanged() {
    if (!mounted) return;
    _loadCountdownData();
    _loadStats();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final name = prefs.getString('name') ?? '';
    final field = prefs.getString('field') ?? '';
    final grade = prefs.getString('grade') ?? '';

    UserDataNotifier.name.value = name;
    UserDataNotifier.field.value = field;
    UserDataNotifier.grade.value = grade;

    setState(() {
      _userName = name;
      _userField = field;
      _userGrade = grade;
      _isLoading = false;
    });
  }

  Future<void> _loadCountdownData() async {
    final prefs = await SharedPreferences.getInstance();
    final answersStr = prefs.getString('userAnswers');
    final examDateStr = prefs.getString('examDate');
    final grade = prefs.getString('grade') ?? ''; // 🆕

    DateTime examDate;
    if (examDateStr != null) {
      examDate = DateTime.parse(examDateStr);
    } else {
      // 🆕 سوییچ بین 406 و 407
      examDate = grade == 'یازدهم'
          ? ScheduleGenerator407.defaultExamDate
          : ScheduleGenerator.defaultExamDate;
    }

    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day);
    final diffDays = examDate.difference(startDate).inDays;
    final totalMonths = (diffDays / 30).floor();
    final totalWeeks = totalMonths * 4;

    if (answersStr != null) {
      try {
        final answers = UserAnswers.fromJson(
          jsonDecode(answersStr) as Map<String, dynamic>,
        );

        // 🆕 سوییچ بین 406 و 407
        final plan = answers.grade == 'یازدهم'
            ? ScheduleGenerator407(answers).generatePlan()
            : ScheduleGenerator(answers).generatePlan();

        final doneIds = await DoneBlocksService.load();
        final groups = ProgressService.calculate(
          plan: plan,
          doneIds: doneIds,
          answers: answers,
        );

        if (!mounted) return;
        setState(() {
          _plan = plan;
          _answers = answers;
          _doneIds = doneIds;
          _progressGroups = groups;
        });
        return;
      } catch (e) {
        print('❌ Error loading countdown: $e');
      }
    }

    final plan = SchedulePlan(
      examDate: examDate,
      startDate: startDate,
      totalWeeks: totalWeeks,
      learningWeeks: totalWeeks,
      reviewWeeks: 0,
      weeks: [],
      createdAt: DateTime.now(),
    );

    if (!mounted) return;
    setState(() => _plan = plan);
  }

  // ==========================================================
  //              آمار واقعی
  // ==========================================================
  Future<void> _loadStats() async {
    final prefs = await SharedPreferences.getInstance();

    final studyStr = prefs.getString('studyData') ?? '{}';
    final blockStr = prefs.getString('blockStudyData') ?? '{}';

    final Map<String, dynamic> studyData =
        jsonDecode(studyStr) as Map<String, dynamic>;
    final Map<String, dynamic> blockData =
        jsonDecode(blockStr) as Map<String, dynamic>;

    final Map<String, double> hoursByDate = {};

    for (final e in studyData.entries) {
      hoursByDate[e.key] = (e.value as num).toDouble();
    }
    for (final e in blockData.entries) {
      final datePart = e.key.split('|').first;
      final minutes = (e.value as num).toDouble();
      hoursByDate[datePart] =
          (hoursByDate[datePart] ?? 0) + (minutes / 60);
    }

    double totalHours = 0;
    for (final h in hoursByDate.values) {
      totalHours += h;
    }

    int streak = 0;
    final now = DateTime.now();
    DateTime checkDate = DateTime(now.year, now.month, now.day);

    final todayKey = _dateKey(checkDate);
    final todayHours = hoursByDate[todayKey] ?? 0;
    if (todayHours <= 0) {
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    int safety = 0;
    while (safety < 400) {
      safety++;
      final key = _dateKey(checkDate);
      final h = hoursByDate[key] ?? 0;
      if (h <= 0) break;
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    double avg = 0;
    if (hoursByDate.isNotEmpty) {
      int activeDays = 0;
      double sum = 0;
      for (final h in hoursByDate.values) {
        if (h > 0) {
          activeDays++;
          sum += h;
        }
      }
      if (activeDays > 0) {
        avg = sum / activeDays;
      }
    }

    if (!mounted) return;
    setState(() {
      _streakDays = streak;
      _avgDailyHours = avg;
      _totalStudyHours = totalHours.round();
    });
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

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

    final colors = context.colors;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============ نوار بالا ============
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'سلام، $_userName 👋',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$_userGrade • $_userField',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            transitionDuration:
                                const Duration(milliseconds: 400),
                            reverseTransitionDuration:
                                const Duration(milliseconds: 350),
                            pageBuilder: (context, animation, secondary) =>
                                const AccountScreen(),
                            transitionsBuilder:
                                (context, animation, secondary, child) {
                              final curved = CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutCubic,
                                reverseCurve: Curves.easeInCubic,
                              );
                              return FadeTransition(
                                opacity: curved,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, 0.1),
                                    end: Offset.zero,
                                  ).animate(curved),
                                  child: child,
                                ),
                              );
                            },
                          ),
                        );
                      },
                      child: Hero(
                        tag: 'user_avatar',
                        child: Material(
                          color: Colors.transparent,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  colors.gradientStart,
                                  colors.gradientEnd,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: colors.gradientStart
                                      .withOpacity(0.3),
                                  blurRadius: 15,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                _userName.isNotEmpty ? _userName[0] : '?',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ============ بنر شمارش معکوس ============
                if (_plan != null) ...[
                  CountdownBanner(
                    startDate: _plan!.startDate,
                    examDate: _plan!.examDate,
                    currentWeekIndex: _plan!.currentWeekIndex,
                    totalWeeks: _plan!.totalWeeks,
                    learningWeeks: _plan!.learningWeeks,
                    reviewWeeks: _plan!.reviewWeeks,
                    isReview:
                        _plan!.currentWeekIndex >= _plan!.learningWeeks,
                  ),
                  const SizedBox(height: 24),
                ],

                // ═══ کوله‌پشتی + راهنمای کنکور ═══
                const SizedBox(
                  height: 145,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: BackpackCard()),
                      SizedBox(width: 10),
                      Expanded(child: ConcoursGuideCard()),
                      SizedBox(width: 10),
                      Expanded(child: AICard()),
                    ],
                  ),
                ),
                const SizedBox(height: 15),

                // ============ آمار این هفته ============
                _buildStatsSection(),
                const SizedBox(height: 15),

                // ============ پیشرفت درسی ============
                KeyedSubtree(
                  key: tourProgressKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_plan != null &&
                          _plan!.weeks.isNotEmpty &&
                          _answers != null &&
                          _progressGroups.isNotEmpty) ...[
                        StudyProgressSection(groups: _progressGroups),
                      ] else if (_plan == null || _plan!.weeks.isEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: colors.cardBackground,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: colors.gradientStart.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      colors.gradientStart.withOpacity(0.1),
                                ),
                                child: Icon(
                                  Icons.auto_awesome_rounded,
                                  color: colors.gradientStart,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'هنوز برنامه نداری',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: colors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'اول برنامه‌ی درسی بساز تا پیشرفتت رو ببینی',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.textTertiary,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ============ نقل‌قول ============
                const MotivationalQuote(),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //              بخش آمار این هفته
  // ==========================================================
  Widget _buildStatsSection() {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.gradientStart.withOpacity(0.25),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.insights_rounded,
                size: 14,
                color: colors.gradientStart,
              ),
              const SizedBox(width: 6),
              Text(
                'آمار این هفته',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: colors.stat1Icon,
                  bgColor: colors.stat1Bg,
                  value: _streakDays.toString(),
                  label: 'روز پیوسته',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.show_chart_rounded,
                  iconColor: colors.stat2Icon,
                  bgColor: colors.stat2Bg,
                  value: _avgDailyHours.toStringAsFixed(1),
                  label: 'میانگین ساعت',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.timer_rounded,
                  iconColor: colors.stat3Icon,
                  bgColor: colors.stat3Bg,
                  value: _totalStudyHours.toString(),
                  label: 'ساعت کل',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String value,
    required String label,
  }) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: colors.textTertiary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}