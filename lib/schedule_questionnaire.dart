import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'app_colors.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'schedule/generator/schedule_generator.dart';
import 'schedule/generator/schedule_generator_407.dart';
import 'intro_screen.dart';
import 'curriculum.dart';
import 'schedule_notifier.dart';
import 'my_schedule_screen.dart';
import 'services/backup_service.dart';
import 'schedule/models/user_answers.dart';

class ScheduleQuestionnaire extends StatefulWidget {
  final String userField;

  const ScheduleQuestionnaire({
    super.key,
    required this.userField,
  });

  @override
  State<ScheduleQuestionnaire> createState() =>
      _ScheduleQuestionnaireState();
}

class _ScheduleQuestionnaireState extends State<ScheduleQuestionnaire> {
  int _currentStep = 0;
  final int _totalSteps = 6;

  // 🆕 پایه کاربر از prefs
  String _userGradeFromPrefs = 'دوازدهم';
  bool _gradeLoaded = false;

  // ============ پاسخ‌ها ============
  String? _goal;
  int? _monthsAvailable;
  Set<String> _selectedLessons = {};
  Set<LessonGroup> _expandedGroups = {};
  String? _timeOfDay;
  double _hoursPerDay = 4;
  int? _daysPerWeek;
  final Map<String, UnitPriority?> _lessonStrengths = {};

  @override
  void initState() {
    super.initState();
    _loadUserGrade();
  }

  // 🆕 خوندن پایه از prefs
  Future<void> _loadUserGrade() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userGradeFromPrefs = prefs.getString('grade') ?? 'دوازدهم';
      _gradeLoaded = true;
    });
  }

  /// 🆕 درس‌ها بر اساس پایه — 407 برای یازدهم، 406 برای بقیه
  List<Lesson> _getLessons() {
    return _userGradeFromPrefs == 'یازدهم'
        ? getLessonsForField407(widget.userField)
        : getLessonsForField(widget.userField);
  }

  /// 🆕 getter خودکار — گروه‌های انتخاب‌شده رو از درسا محاسبه می‌کنه
  Set<LessonGroup> get _selectedGroups {
    final all = _getLessons(); // 🆕
    final result = <LessonGroup>{};
    for (final l in all) {
      if (_selectedLessons.contains(l.id)) result.add(l.group);
    }
    return result;
  }

  // ============ پیام ساعت ============
  String get _hoursMessage {
    if (_hoursPerDay < 5) return 'شروع خوبی 👌';
    if (_hoursPerDay < 7) return 'جدی گرفتی! 💪';
    if (_hoursPerDay < 9) return 'عالی! 🔥';
    return 'قهرمان! 🏆';
  }

  // ============ برو بعدی ============
  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _finish();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _finish() async {
    if (_lessonStrengths.isEmpty) {
      for (final g in _selectedGroups) {
        _lessonStrengths[g.name] = UnitPriority.normal;
      }
    }

    final Map<LessonGroup, UnitPriority> strengths = {};
    for (final entry in _lessonStrengths.entries) {
      final group = _getGroupFromName(entry.key);
      strengths[group] = entry.value ?? UnitPriority.normal;
    }

    final answers = UserAnswers(
      goal: _goal ?? 'konkur',
      monthsAvailable: 3,
      selectedLessons: _selectedLessons,
      timeOfDay: _timeOfDay ?? 'morning',
      hoursPerDay: _hoursPerDay,
      daysPerWeek: _daysPerWeek ?? 5,
      groupStrengths: strengths,
      grade: _userGradeFromPrefs,
      field: widget.userField,
      hasSchool: true,
      startDate: DateTime.now().add(const Duration(days: 1)),
    );

    // ⚡ ذخیره در prefs
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userAnswers', jsonEncode(answers.toJson()));
    await prefs.setBool('hasSchedule', true);

    // 🆕 بک‌آپ خودکار
    BackupService.backupToServer();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => _BuildingScheduleScreen(answers: answers),
      ),
    );
  }

  LessonGroup _getGroupFromName(String name) {
    for (final g in LessonGroup.values) {
      if (g.name == name) return g;
    }
    return LessonGroup.technical;
  }

  // ============ چک کن می‌تونه بره بعدی ============
  bool get _canProceed {
    switch (_currentStep) {
      case 0:
        return _goal != null;
      case 1:
        return _selectedLessons.isNotEmpty;
      case 2:
        return _timeOfDay != null;
      case 3:
        return true;
      case 4:
        return _daysPerWeek != null;
      case 5:
        if (_selectedGroups.isEmpty) return false;
        for (final g in _selectedGroups) {
          if (_lessonStrengths[g.name] == null) return false;
        }
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // 🆕 تا وقتی grade لود نشده، لودینگ
    if (!_gradeLoaded) {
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
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, animation) {
                    final slide = Tween<Offset>(
                      begin: const Offset(0.3, 0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    );
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: slide,
                        child: child,
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(_currentStep),
                    child: _buildCurrentStep(),
                  ),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //              محتوای مرحله جاری
  // ==========================================================
  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildGoalStep();
      case 1:
        return _buildGroupsStep();
      case 2:
        return _buildTimeOfDayStep();
      case 3:
        return _buildHoursStep();
      case 4:
        return _buildDaysStep();
      case 5:
        return _buildStrengthsStep();
      default:
        return const SizedBox();
    }
  }

  // ==========================================================
  //              هدر: Progress + Back
  // ==========================================================
  Widget _buildHeader() {
    final colors = context.colors;
    final progress = (_currentStep + 1) / _totalSteps;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: _prevStep,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.cardBackground,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'مرحله ${_toPersianNumber(_currentStep + 1)} از ${_toPersianNumber(_totalSteps)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${(progress * 100).toInt()}٪',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.gradientStart,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCubic,
                    tween: Tween(begin: 0, end: progress),
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        backgroundColor: colors.divider,
                        valueColor: AlwaysStoppedAnimation(
                          colors.gradientStart,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //  سوال ۱: هدف
  // ==========================================================
  Widget _buildGoalStep() {
    return _buildQuestionLayout(
      icon: Icons.emoji_events_rounded,
      iconColor: const Color(0xFFF59E0B),
      title: 'هدفت چیه؟',
      subtitle: 'بدونم برات چه برنامه‌ای بسازم',
      child: Column(
        children: [
          _buildBigOptionCard(
            icon: '🎓',
            title: 'کنکور فنی',
            subtitle: 'ورود به دانشگاه',
            color: const Color(0xFF8B5CF6),
            isSelected: _goal == 'konkur',
            onTap: () {
              setState(() => _goal = 'konkur');
              Future.delayed(const Duration(milliseconds: 250), () {
                if (mounted) _nextStep();
              });
            },
          ),
          const SizedBox(height: 14),
          _buildBigOptionCard(
            icon: '📚',
            title: 'امتحانات پایان‌ترم',
            subtitle: 'قبولی توی مدرسه',
            color: const Color(0xFF06B6D4),
            isSelected: _goal == 'exam',
            onTap: () {
              setState(() => _goal = 'exam');
              Future.delayed(const Duration(milliseconds: 250), () {
                if (mounted) _nextStep();
              });
            },
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //  سوال ۲: گروه‌ها + انتخاب دروس (Accordion)
  // ==========================================================
  Widget _buildGroupsStep() {
    final allLessons = _getLessons(); // 🆕

    final groups = [
      _GroupInfo(
        group: LessonGroup.technical,
        icon: '🔧',
        title: 'تخصصی',
        subtitle: 'شبکه، برنامه‌نویسی، ...',
        color: const Color(0xFF8B5CF6),
      ),
      _GroupInfo(
        group: LessonGroup.basic,
        icon: '📖',
        title: 'پایه',
        subtitle: 'ریاضی، فیزیک، شیمی',
        color: const Color(0xFF06B6D4),
      ),
      _GroupInfo(
        group: LessonGroup.general,
        icon: '📚',
        title: 'عمومی',
        subtitle: 'فارسی، عربی، دینی، زبان',
        color: const Color(0xFF10B981),
      ),
      _GroupInfo(
        group: LessonGroup.nonTechnical,
        icon: '🎨',
        title: 'غیرفنی',
        subtitle: 'الزامات، اخلاق، نوآوری',
        color: const Color(0xFFF59E0B),
      ),
    ];

    return _buildQuestionLayout(
      icon: Icons.school_rounded,
      iconColor: const Color(0xFF8B5CF6),
      title: 'کدوم درس‌ها رو می‌خوای؟',
      subtitle: 'روی هر گروه بزن تا همه انتخاب شن، یا فلش رو بزن تا تکی انتخاب کنی',
      child: Column(
        children: groups.map((info) {
          final groupLessons =
              allLessons.where((l) => l.group == info.group).toList();
          if (groupLessons.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildGroupAccordion(info, groupLessons),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================================
  //  Accordion گروه
  // ==========================================================
  Widget _buildGroupAccordion(_GroupInfo info, List<Lesson> groupLessons) {
    final colors = context.colors;
    final selectedCount = groupLessons
        .where((l) => _selectedLessons.contains(l.id))
        .length;
    final totalCount = groupLessons.length;
    final isExpanded = _expandedGroups.contains(info.group);

    final bool allSelected = selectedCount == totalCount && totalCount > 0;
    final bool noneSelected = selectedCount == 0;
    final bool someSelected = !allSelected && !noneSelected;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selectedCount > 0
              ? info.color.withOpacity(0.5)
              : colors.border.withOpacity(0.6),
          width: selectedCount > 0 ? 1.8 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _toggleGroupSelection(info.group, groupLessons),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: allSelected
                          ? info.color
                          : (someSelected
                              ? info.color.withOpacity(0.35)
                              : Colors.transparent),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: allSelected || someSelected
                            ? info.color
                            : colors.border,
                        width: 2,
                      ),
                    ),
                    child: allSelected
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 16)
                        : (someSelected
                            ? const Icon(Icons.remove_rounded,
                                color: Colors.white, size: 16)
                            : null),
                  ),
                  const SizedBox(width: 12),

                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: info.color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(info.icon,
                          style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              info.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (selectedCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: info.color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$selectedCount/$totalCount',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: info.color,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          info.subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isExpanded) {
                          _expandedGroups.remove(info.group);
                        } else {
                          _expandedGroups.add(info.group);
                        }
                      });
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 250),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: colors.textTertiary,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                children: groupLessons
                    .map((lesson) => _buildLessonTile(info, lesson))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //  تایل درس (چک‌باکس)
  // ==========================================================
  Widget _buildLessonTile(_GroupInfo info, Lesson lesson) {
    final colors = context.colors;
    final isSelected = _selectedLessons.contains(lesson.id);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: GestureDetector(
        onTap: () {
          setState(() {
            if (isSelected) {
              _selectedLessons.remove(lesson.id);
            } else {
              _selectedLessons.add(lesson.id);
            }
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? info.color.withOpacity(0.08)
                : colors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? info.color.withOpacity(0.4)
                  : colors.border.withOpacity(0.5),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isSelected ? info.color : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? info.color : colors.border,
                    width: 1.8,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 14)
                    : null,
              ),
              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  lesson.bookName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? colors.textPrimary
                        : colors.textSecondary,
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),

              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.divider.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'ض ${_toPersianNumber(lesson.coefficient)}',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: colors.textTertiary,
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
  //  Toggle انتخاب همه‌ی دروس یه گروه
  // ==========================================================
  void _toggleGroupSelection(LessonGroup group, List<Lesson> groupLessons) {
    setState(() {
      final ids = groupLessons.map((l) => l.id).toSet();
      final selectedInGroup =
          ids.where((id) => _selectedLessons.contains(id)).toSet();

      if (selectedInGroup.length == ids.length && ids.isNotEmpty) {
        _selectedLessons.removeAll(ids);
      } else {
        _selectedLessons.addAll(ids);
      }
    });
  }

  // ==========================================================
  //  سوال ۳: صبح / عصر / شب
  // ==========================================================
  Widget _buildTimeOfDayStep() {
    return _buildQuestionLayout(
      icon: Icons.wb_twilight_rounded,
      iconColor: const Color(0xFFF59E0B),
      title: 'کِی بهتر می‌خونی؟',
      subtitle: 'وقتی ذهنت آماده‌ست',
      child: Column(
        children: [
          _buildBigOptionCard(
            icon: '☀️',
            title: 'صبح',
            subtitle: '۶ تا ۱۱',
            color: const Color(0xFFF59E0B),
            isSelected: _timeOfDay == 'morning',
            onTap: () {
              setState(() => _timeOfDay = 'morning');
              Future.delayed(const Duration(milliseconds: 250), () {
                if (mounted) _nextStep();
              });
            },
          ),
          const SizedBox(height: 14),
          _buildBigOptionCard(
            icon: '🌤️',
            title: 'عصر',
            subtitle: '۱۵ تا ۱۹',
            color: const Color(0xFFF97316),
            isSelected: _timeOfDay == 'afternoon',
            onTap: () {
              setState(() => _timeOfDay = 'afternoon');
              Future.delayed(const Duration(milliseconds: 250), () {
                if (mounted) _nextStep();
              });
            },
          ),
          const SizedBox(height: 14),
          _buildBigOptionCard(
            icon: '🌙',
            title: 'شب',
            subtitle: '۲۰ تا ۱۲ یا ۱ بامداد',
            color: const Color(0xFF6366F1),
            isSelected: _timeOfDay == 'night',
            onTap: () {
              setState(() => _timeOfDay = 'night');
              Future.delayed(const Duration(milliseconds: 250), () {
                if (mounted) _nextStep();
              });
            },
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //  سوال ۴: ساعت مطالعه (Slider)
  // ==========================================================
  Widget _buildHoursStep() {
    final colors = context.colors;

    return _buildQuestionLayout(
      icon: Icons.timer_rounded,
      iconColor: const Color(0xFF06B6D4),
      title: 'روزی چقدر می‌تونی بخونی؟',
      subtitle: 'واقع‌بین باش، بعداً سخت‌ترش می‌کنیم',
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 40,
              vertical: 24,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: LinearGradient(
                colors: [
                  colors.gradientStart.withOpacity(0.1),
                  colors.gradientEnd.withOpacity(0.1),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: colors.gradientStart.withOpacity(0.2),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Text(
                  _hoursPerDay.round().toString(),
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: colors.gradientStart,
                    height: 1,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'ساعت در روز',
                  style: TextStyle(
                    fontSize: 15,
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Container(
              key: ValueKey(_hoursMessage),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: colors.gradientStart.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _hoursMessage,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.gradientStart,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 8,
              activeTrackColor: colors.gradientStart,
              inactiveTrackColor: colors.divider,
              thumbColor: colors.gradientStart,
              overlayColor: colors.gradientStart.withOpacity(0.15),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 14,
              ),
              overlayShape: const RoundSliderOverlayShape(
                overlayRadius: 28,
              ),
            ),
            child: Slider(
              value: _hoursPerDay,
              min: 3,
              max: 9,
              divisions: 6,
              onChanged: (val) {
                setState(() => _hoursPerDay = val);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '۳ ساعت',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '۹ ساعت',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //  سوال ۵: چند روز در هفته
  // ==========================================================
  Widget _buildDaysStep() {
    return _buildQuestionLayout(
      icon: Icons.calendar_today_rounded,
      iconColor: const Color(0xFF10B981),
      title: 'چند روز در هفته؟',
      subtitle: 'استراحت هم لازمه',
      child: Row(
        children: [
          Expanded(
            child: _buildSmallOptionCard(
              number: '۳',
              label: 'روز',
              sublabel: 'سبک',
              color: const Color(0xFF06B6D4),
              isSelected: _daysPerWeek == 3,
              onTap: () {
                setState(() => _daysPerWeek = 3);
                Future.delayed(const Duration(milliseconds: 250), () {
                  if (mounted) _nextStep();
                });
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildSmallOptionCard(
              number: '۵',
              label: 'روز',
              sublabel: 'متعادل',
              color: const Color(0xFF10B981),
              isSelected: _daysPerWeek == 5,
              onTap: () {
                setState(() => _daysPerWeek = 5);
                Future.delayed(const Duration(milliseconds: 250), () {
                  if (mounted) _nextStep();
                });
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildSmallOptionCard(
              number: '۷',
              label: 'روز',
              sublabel: 'جدی',
              color: const Color(0xFFF59E0B),
              isSelected: _daysPerWeek == 7,
              onTap: () {
                setState(() => _daysPerWeek = 7);
                Future.delayed(const Duration(milliseconds: 250), () {
                  if (mounted) _nextStep();
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //  سوال ۶: قوی بودن دروس
  // ==========================================================
  Widget _buildStrengthsStep() {
    final groups = _selectedGroups.toList();

    return _buildQuestionLayout(
      icon: Icons.bar_chart_rounded,
      iconColor: const Color(0xFF10B981),
      title: 'هر گروه چقدر قوی هستی؟',
      subtitle: 'صادق باش تا برنامه‌ت بهتر بشه 😊',
      child: Column(
        children: groups.map((group) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildGroupStrengthCard(group),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGroupStrengthCard(LessonGroup group) {
    final colors = context.colors;
    final strength = _lessonStrengths[group.name];

    final String emoji;
    final Color color;
    final String title;

    switch (group) {
      case LessonGroup.technical:
        emoji = '🔧';
        color = const Color(0xFF8B5CF6);
        title = 'تخصصی';
        break;
      case LessonGroup.basic:
        emoji = '📖';
        color = const Color(0xFF06B6D4);
        title = 'پایه';
        break;
      case LessonGroup.general:
        emoji = '📚';
        color = const Color(0xFF10B981);
        title = 'عمومی';
        break;
      case LessonGroup.nonTechnical:
        emoji = '🎨';
        color = const Color(0xFFF59E0B);
        title = 'غیرفنی';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: strength != null
              ? color.withOpacity(0.4)
              : colors.border.withOpacity(0.6),
          width: strength != null ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildStrengthChip(
                  label: 'ضعیف',
                  color: const Color(0xFFEF4444),
                  isSelected: strength == UnitPriority.last,
                  onTap: () {
                    setState(() {
                      _lessonStrengths[group.name] = UnitPriority.last;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStrengthChip(
                  label: 'متوسط',
                  color: const Color(0xFFF59E0B),
                  isSelected: strength == UnitPriority.normal,
                  onTap: () {
                    setState(() {
                      _lessonStrengths[group.name] = UnitPriority.normal;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStrengthChip(
                  label: 'خوب',
                  color: const Color(0xFF10B981),
                  isSelected: strength == UnitPriority.first,
                  onTap: () {
                    setState(() {
                      _lessonStrengths[group.name] = UnitPriority.first;
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStrengthChip({
    required String label,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.15)
              : colors.divider.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isSelected ? color : colors.textTertiary,
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //  قالب سوال
  // ==========================================================
  Widget _buildQuestionLayout({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final colors = context.colors;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: iconColor, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
              height: 1.3,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              color: colors.textTertiary,
            ),
          ),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }

  // ==========================================================
  //  کارت بزرگ
  // ==========================================================
  Widget _buildBigOptionCard({
    required String icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.1)
              : colors.cardBackground,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? color : colors.border.withOpacity(0.6),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? color.withOpacity(0.2)
                  : Colors.black.withOpacity(0.03),
              blurRadius: isSelected ? 20 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  icon,
                  style: const TextStyle(fontSize: 26),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? color : colors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedScale(
              scale: isSelected ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //  کارت کوچیک (روزها)
  // ==========================================================
  Widget _buildSmallOptionCard({
    required String number,
    required String label,
    required String sublabel,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.1)
              : colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : colors.border.withOpacity(0.6),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? color.withOpacity(0.2)
                  : Colors.black.withOpacity(0.03),
              blurRadius: isSelected ? 15 : 8,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              number,
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: isSelected ? color : colors.textPrimary,
                height: 1,
                letterSpacing: -2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected ? color : colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              sublabel,
              style: TextStyle(
                fontSize: 11,
                color: colors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //  نوار پایین (Next)
  // ==========================================================
  Widget _buildBottomBar() {
    final colors = context.colors;
    final isLast = _currentStep == _totalSteps - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SizedBox(
        width: double.infinity,
        height: 58,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: _canProceed
                ? LinearGradient(
                    colors: [
                      colors.gradientStart,
                      colors.gradientEnd,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: _canProceed ? null : colors.divider,
            boxShadow: _canProceed
                ? [
                    BoxShadow(
                      color: colors.gradientStart.withOpacity(0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: ElevatedButton(
            onPressed: _canProceed ? _nextStep : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isLast ? 'بساز برام!' : 'بعدی',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _canProceed
                        ? Colors.white
                        : colors.textTertiary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isLast
                      ? Icons.auto_awesome_rounded
                      : Icons.arrow_forward_rounded,
                  color: _canProceed
                      ? Colors.white
                      : colors.textTertiary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //  ابزار: تبدیل عدد به فارسی
  // ==========================================================
  String _toPersianNumber(int number) {
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return number
        .toString()
        .split('')
        .map((d) => persianDigits[int.parse(d)])
        .join();
  }
}

// ==========================================================
//              Helper: اطلاعات گروه
// ==========================================================
class _GroupInfo {
  final LessonGroup group;
  final String icon;
  final String title;
  final String subtitle;
  final Color color;

  const _GroupInfo({
    required this.group,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
}

// ==========================================================
//              صفحه‌ی «در حال ساخت برنامه...»
// ==========================================================
class _BuildingScheduleScreen extends StatefulWidget {
  final UserAnswers answers;

  const _BuildingScheduleScreen({required this.answers});

  @override
  State<_BuildingScheduleScreen> createState() =>
      _BuildingScheduleScreenState();
}

class _BuildingScheduleScreenState extends State<_BuildingScheduleScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    Future.delayed(const Duration(seconds: 3), () async {
      if (!mounted) return;

      ScheduleNotifier.hasSchedule.value = true;

      final prefs = await SharedPreferences.getInstance();
      final seen = prefs.getBool('hasSeenIntro') ?? false;

      if (!mounted) return;

      if (seen) {
        Navigator.popUntil(context, (route) => route.isFirst);
      } else {
        await prefs.setBool('hasSeenIntro', true);
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => IntroScreen(
              onContinue: () {
                Navigator.popUntil(context, (route) => route.isFirst);
              },
            ),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: CircularProgressIndicator(
                        strokeWidth: 6,
                        backgroundColor: colors.divider,
                        valueColor: AlwaysStoppedAnimation(
                          colors.gradientStart,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 48,
                      color: colors.gradientStart,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'در حال ساخت برنامه‌ت...',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'چند لحظه صبر کن',
                style: TextStyle(
                  fontSize: 14,
                  color: colors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}