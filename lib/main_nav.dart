import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'app_colors.dart';
import 'schedule_notifier.dart';
import 'app_theme.dart';
import 'home_screen.dart';
import 'study_screen.dart';
import 'schedule_screen.dart';
import 'settings_screen.dart';
import 'my_schedule_screen.dart';
import 'quiz/screens/quiz_home_screen.dart';
import 'services/notification_service.dart';
import 'schedule/models/user_answers.dart';
import 'tour_keys.dart';
import 'widgets/onboarding_tour.dart';

class MainNav extends StatefulWidget {
  final String userName;
  final String userField;
  final String userGrade;

  const MainNav({
    super.key,
    required this.userName,
    required this.userField,
    required this.userGrade,
  });

  @override
  State<MainNav> createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int _currentIndex = 2;

  @override
  void initState() {
    super.initState();
    _initHasSchedule();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.checkAndScheduleMissedDayReminder();
      _maybeShowTour();
    });
  }

  Future<void> _initHasSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    ScheduleNotifier.hasSchedule.value =
        prefs.getBool('hasSchedule') ?? false;
  }

  Future<void> _maybeShowTour() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('hasSeenTour') ?? false;
    if (seen || !mounted) return;

    setState(() => _currentIndex = 2);

    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      barrierLabel: 'tour',
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, __, ___) => OnboardingTour(
        accentColor: context.colors.gradientStart,
        onFinish: () async {
          Navigator.pop(dialogContext);
          final p = await SharedPreferences.getInstance();
          await p.setBool('hasSeenTour', true);
        },
        steps: [
          TourStep(
            targetKey: tourScheduleKey,
            title: 'برنامه درسی 📓',
            description:
                'اینجا برنامه‌ی هفتگی‌ت رو می‌بینی. هر روز جلسات مطالعه‌ت با ساعت و مدت مشخص شده.',
            icon: Icons.calendar_today_rounded,
          ),
          TourStep(
            targetKey: tourProgressKey,
            title: 'پیشرفت من 📊',
            description:
                'اینجا دقیقاً می‌بینی چند درصد از هر کتاب و پودمان رو خوندی.',
            icon: Icons.insights_rounded,
          ),
          TourStep(
            targetKey: tourStudyKey,
            title: 'ثبت مطالعه ⏱️',
            description:
                'ساعت مطالعه‌ت رو اینجا دستی هم می‌تونی ثبت کنی، نه فقط با تیک زدن.',
            icon: Icons.timer_rounded,
          ),
          TourStep(
            targetKey: tourAiKey,
            title: 'آزمون فنی 📚',
            description:
                'اینجا از ۱۱ هزار سوال می‌تونی آزمون بدی و خودت رو محک بزنی.',
            icon: Icons.quiz_rounded,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final screens = [
      const SettingsScreen(),
      const StudyScreen(),
      const HomeScreen(),
      QuizHomeScreen(userField: widget.userField),
      _buildScheduleTab(),
    ];

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
        bottomNavigationBar: _buildBottomNav(colors),
      ),
    );
  }

  Widget _buildScheduleTab() {
    return const _ScheduleTab();
  }

  Widget _buildBottomNav(AppColors colors) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            height: 76,
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(40),
              border: Border.all(
                color: colors.border,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.gradientStart.withOpacity(0.1),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 15,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildNavItem(
                      0, Icons.settings_outlined, 'تنظیمات', colors),
                  KeyedSubtree(
                    key: tourStudyKey,
                    child: _buildNavItem(
                        1, Icons.timer_outlined, 'مطالعه', colors),
                  ),
                  _buildCenterItem(colors),
                  KeyedSubtree(
                    key: tourScheduleKey,
                    child: _buildNavItem(4,
                        Icons.calendar_today_outlined, 'برنامه درسی', colors),
                  ),
                  KeyedSubtree(
                    key: tourAiKey,
                    child: _buildNavItem(
                        3,
                        Icons.edit_note_rounded,
                        'تست',
                        colors,
                        iconSize: 28), // 🆕 آیکون بزرگ‌تر
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
      int index, IconData icon, String label, AppColors colors,
      {double iconSize = 22}) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: isSelected ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? colors.gradientStart.withOpacity(0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: isSelected
                ? Border.all(
                    color: colors.gradientStart.withOpacity(0.3),
                    width: 1,
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? colors.gradientStart
                    : colors.iconInactive,
                size: iconSize,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: isSelected
                      ? colors.gradientStart
                      : colors.iconInactive,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterItem(AppColors colors) {
    final isSelected = _currentIndex == 2;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = 2),
      child: AnimatedScale(
        scale: isSelected ? 1.08 : 1.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutBack,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.gradientStart
                        .withOpacity(isSelected ? 0.5 : 0.2),
                    blurRadius: isSelected ? 25 : 15,
                    spreadRadius: isSelected ? 2 : 1,
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: isSelected
                      ? [colors.gradientStart, colors.gradientEnd]
                      : [
                          colors.border,
                          colors.cardBackground,
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: colors.cardBackground,
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.home_rounded,
                color: isSelected
                    ? Colors.white
                    : colors.iconInactive,
                size: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleTab extends StatefulWidget {
  const _ScheduleTab();

  @override
  State<_ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<_ScheduleTab> {
  bool _isLoading = true;
  bool _hasSchedule = false;
  UserAnswers? _answers;

  @override
  void initState() {
    super.initState();
    ScheduleNotifier.hasSchedule.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    ScheduleNotifier.hasSchedule.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final prefs = await SharedPreferences.getInstance();
    final has = prefs.getBool('hasSchedule') ?? false;

    UserAnswers? answers;
    if (has) {
      final str = prefs.getString('userAnswers');
      if (str != null) {
        try {
          answers = UserAnswers.fromJson(
            jsonDecode(str) as Map<String, dynamic>,
          );
        } catch (e) {
          debugPrint('❌ Error loading UserAnswers: $e');
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _hasSchedule = has && answers != null;
      _answers = answers;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!_hasSchedule || _answers == null) {
      return const ScheduleScreen();
    }
    return MyScheduleScreen(answers: _answers!);
  }
}