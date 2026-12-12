import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'app_theme.dart';
import 'study_notifier.dart';
import 'app_theme.dart';
import 'schedule/models/user_answers.dart';
import 'services/study_service.dart';   // ← اضافه کن
import 'dart:async';

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _pulseController;

  // ⚡ تایمر پایدار
  Timer? _ticker;
  bool _timerRunning = false;
  int _runningSeconds = 0;

  Map<String, double> _studyData = {};
  Map<String, int> _blockData = {}; 
  double _dailyGoalHours = 6;

  // هفته انتخاب‌شده (۰ = هفته جاری، ۱ = هفته قبل، ...)
  int _selectedWeek = 0;

@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addObserver(this);
  _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);
  _loadStudyData();
  _restoreTimer();

  StudyNotifier.revision.addListener(_onStudyChanged);
}

void _onStudyChanged() {
  _loadStudyData();
}

@override
void dispose() {
  WidgetsBinding.instance.removeObserver(this);
  _ticker?.cancel();
  StudyNotifier.revision.removeListener(_onStudyChanged);
  _pulseController.dispose();
  super.dispose();
}

// ⚡ وقتی کاربر برگشت به اپ → زمان رو دوباره حساب کن
@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  if (state == AppLifecycleState.resumed) {
    _syncRunningTimer();
  }
}

// ⚡ بازیابی وضعیت تایمر از SharedPreferences
Future<void> _restoreTimer() async {
  final prefs = await SharedPreferences.getInstance();
  final start = prefs.getInt('timerStartTime');
  if (start != null && mounted) {
    setState(() => _timerRunning = true);
    _startTicker();
  }
}

// ⚡ هر ثانیه از روی startTime حساب می‌کنیم (نه شمارش دستی)
void _startTicker() {
  _ticker?.cancel();
  _syncRunningTimer();
  _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
    _syncRunningTimer();
  });
}

Future<void> _syncRunningTimer() async {
  final prefs = await SharedPreferences.getInstance();
  final start = prefs.getInt('timerStartTime');
  if (start == null) {
    if (_timerRunning && mounted) {
      setState(() {
        _timerRunning = false;
        _runningSeconds = 0;
      });
    }
    return;
  }
  final elapsed =
      (DateTime.now().millisecondsSinceEpoch - start) ~/ 1000;
  if (!mounted) return;
  setState(() {
    _timerRunning = true;
    _runningSeconds = elapsed;
  });
}

// ⚡ شروع تایمر (از دکمه‌ی اصلی)
Future<void> _startTimer() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(
    'timerStartTime',
    DateTime.now().millisecondsSinceEpoch,
  );
  await _syncRunningTimer();
  _startTicker();
}

// ⚡ توقف و ثبت خودکار
Future<void> _stopAndSave() async {
  final prefs = await SharedPreferences.getInstance();
  final start = prefs.getInt('timerStartTime');
  if (start == null) return;
  final elapsed =
      (DateTime.now().millisecondsSinceEpoch - start) ~/ 1000;
  await prefs.remove('timerStartTime');
  _ticker?.cancel();

  final mins = elapsed ~/ 60;
  final hours = mins ~/ 60;
  final remaining = mins % 60;

  if (mins >= 1) {
    _addStudyTime(hours, remaining);
  }

  if (!mounted) return;
  setState(() {
    _timerRunning = false;
    _runningSeconds = 0;
  });
}

  // ============ توابع کار با تاریخ ============
  String _getDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _getTodayKey() {
    return _getDateKey(DateTime.now());
  }

   Future<void> _loadStudyData() async {
  final prefs = await SharedPreferences.getInstance();
  final dataStr = prefs.getString('studyData') ?? '{}';
  final Map<String, dynamic> data = jsonDecode(dataStr);
  final blockData = await StudyService.loadBlockData();

  // ⚡ هدف روزانه از پرسشنامه
  double goal = 6;
  final answersStr = prefs.getString('userAnswers');
  if (answersStr != null) {
    try {
      final answers = UserAnswers.fromJson(
        jsonDecode(answersStr) as Map<String, dynamic>,
      );
      goal = answers.hoursPerDay;
    } catch (_) {}
  }

  setState(() {
    _studyData = data.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    );
    _blockData = blockData;
    _dailyGoalHours = goal;
    _selectedWeek = _getTotalWeeks() - 1;
  });
}

  Future<void> _saveStudyData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('studyData', jsonEncode(_studyData));
  }

  // ============ ساعت مطالعه (کل + تفکیک) ============

  /// کل ساعت‌های یه تاریخ (دستی + خودکار)
  double _getHoursForDate(DateTime date) {
    return _getManualHoursForDate(date) + _getBlockHoursForDate(date);
  }

  /// فقط ساعت‌های دستی
  double _getManualHoursForDate(DateTime date) {
    return _studyData[_getDateKey(date)] ?? 0;
  }

  /// فقط ساعت‌های خودکار (از بلوک‌های تیک‌خورده)
  double _getBlockHoursForDate(DateTime date) {
    final dateKey = _getDateKey(date);
    int totalMinutes = 0;
    for (final entry in _blockData.entries) {
      // blockId format: 'YYYY-MM-DD|...'
      if (entry.key.startsWith('$dateKey|')) {
        totalMinutes += entry.value;
      }
    }
    return totalMinutes / 60;
  }

  // ============ هفته‌ها ============

  /// گرفتن ۷ روز یه هفته از اولین روز نصب
  List<MapEntry<DateTime, double>> _getWeekDays(int weekOffset) {
    final firstDate = _getFirstDate();
    final startDate = firstDate.add(Duration(days: weekOffset * 7));
    final result = <MapEntry<DateTime, double>>[];

    for (int i = 0; i < 7; i++) {
      final date = startDate.add(Duration(days: i));
      result.add(MapEntry(date, _getHoursForDate(date)));
    }
    return result;
  }

  DateTime _parseDateKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// اولین روزی که کاربر (دستی یا خودکار) مطالعه داشته
  DateTime _getFirstDate() {
    final allDates = <DateTime>[];

    for (final key in _studyData.keys) {
      allDates.add(_parseDateKey(key));
    }
    for (final blockId in _blockData.keys) {
      final datePart = blockId.split('|').first;
      allDates.add(_parseDateKey(datePart));
    }

    if (allDates.isEmpty) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day);
    }

    allDates.sort();
    return allDates.first;
  }

  /// تعداد هفته‌های سپری‌شده
  int _getTotalWeeks() {
    final firstDate = _getFirstDate();
    final now = DateTime.now();
    final diff = now.difference(firstDate).inDays;
    return (diff ~/ 7) + 1;
  }

  String _getWeekLabel(int weekIndex, int totalWeeks) {
    if (weekIndex == totalWeeks - 1) return 'هفته جاری';
    if (weekIndex == totalWeeks - 2) return 'هفته گذشته';
    if (weekIndex == totalWeeks - 3) return '۲ هفته پیش';
    final weeksAgo = totalWeeks - 1 - weekIndex;
    return '$weeksAgo هفته پیش';
  }

  // ============ توابع ثبت مطالعه ============
  void _addStudyTime(int hours, int minutes) {
    final todayKey = _getTodayKey();
    setState(() {
      _studyData[todayKey] =
          (_studyData[todayKey] ?? 0) + hours + (minutes / 60);
    });
    _saveStudyData();
  }

void _resetTodayHours() {
  final colors = context.colors;

  showDialog(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFFEE2E2),
              ),
              child: const Icon(
                Icons.refresh_rounded,
                color: Color(0xFFEF4444),
                size: 36,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'مطمئنی؟',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'همه ساعت‌های مطالعه امروز صفر می‌شه',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: colors.textTertiary,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: colors.divider,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(                     // ← const برداشته شد
                        child: Text(
                          'انصراف',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      final todayKey = _getTodayKey();
                      setState(() {
                        _studyData[todayKey] = 0;
                      });
                      _saveStudyData();
                      Navigator.pop(context);
                    },
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEF4444).withOpacity(0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(                     // ← const برداشته شد
                        child: Text(
                          'بله، صفر کن',
                          style: TextStyle(
                            color: Colors.white,         // ← ثابت بمونه
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

    @override
  Widget build(BuildContext context) {
    final colors = context.colors;      // ← این خط اضافه شد

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
const SizedBox(height: 8),
Align(
  alignment: Alignment.centerRight,
  child: Text(
    'ثبت مطالعه',
    style: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.bold,
      color: colors.textPrimary,
    ),
  ),
),
const SizedBox(height: 4),
Align(
  alignment: Alignment.centerRight,
  child: Text(
    'پیشرفتت رو ثبت کن و ببین',
    style: TextStyle(
      fontSize: 13,
      color: colors.textTertiary,
    ),
  ),
),
              const SizedBox(height: 24),

              _buildTodayCard(),
              const SizedBox(height: 20),
              _buildStartButton(),
              const SizedBox(height: 12),
              _buildManualButton(),
              const SizedBox(height: 12),
              _buildResetButton(),
              const SizedBox(height: 24),
              _buildWeeklyChart(),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

    Widget _buildTodayCard() {
    final todayHours = _getHoursForDate(DateTime.now());
    final colors = context.colors;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final glow = 0.3 + (_pulseController.value * 0.3);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(
              colors: [
                colors.gradientStart,
                const Color(0xFF8B5CF6),
                colors.gradientEnd,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.gradientStart.withOpacity(glow),
                blurRadius: 35,
                offset: const Offset(0, 15),
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'امروز',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ⚡ زمان (چپ‌چین)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      todayHours.floor().toString(),
                      style: const TextStyle(
                        fontSize: 72,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        ':${((todayHours % 1) * 60).round().toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 4),
              const Text(
                'ساعت مطالعه امروز',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
              Builder(builder: (context) {
                final auto = _getBlockHoursForDate(DateTime.now());
                final manual = _getManualHoursForDate(DateTime.now());
                if (auto <= 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildBreakdownChip(
                        icon: Icons.calendar_today_rounded,
                        label: 'از برنامه',
                        hours: auto,
                      ),
                      const SizedBox(width: 8),
                      if (manual > 0)
                        _buildBreakdownChip(
                          icon: Icons.edit_rounded,
                          label: 'دستی',
                          hours: manual,
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: (todayHours / _dailyGoalHours).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  valueColor: const AlwaysStoppedAnimation(
                    Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'هدفت ${_dailyGoalHours.toStringAsFixed(0)} ساعته — ${((todayHours / _dailyGoalHours) * 100).clamp(0, 100).toStringAsFixed(0)}٪ پیش رفتی',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
Widget _buildBreakdownChip({
  required IconData icon,
  required String label,
  required double hours,
}) {
  final h = hours.floor();
  final m = ((hours % 1) * 60).round();
  final timeStr = m == 0 ? '$h ساعت' : '$h:${m.toString().padLeft(2, '0')}';
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.18),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.white),
        const SizedBox(width: 4),
        Text(
          '$label: $timeStr',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

Widget _buildStartButton() {
  final colors = context.colors;

  // ⚡ اگه تایمر داره می‌شمره → نمایش زمان + دکمه توقف
  if (_timerRunning) {
    final mins = _runningSeconds ~/ 60;
    final secs = _runningSeconds % 60;
    final timeStr =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [colors.gradientStart, colors.gradientEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.gradientStart.withOpacity(0.4),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          // ⚡ بخش زمان (کلیک → باز شدن شیت)
          Expanded(
            child: GestureDetector(
              onTap: () => _showTimerSheet(context),
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.centerRight,
                child: Row(
                  children: [
                    // نقطه پالس
                    Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      timeStr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'در حال مطالعه',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // ⚡ دکمه توقف و ثبت
          GestureDetector(
            onTap: _stopAndSave,
            child: Container(
              margin: const EdgeInsets.all(6),
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.stop_rounded,
                      color: Colors.white, size: 22),
                  SizedBox(width: 6),
                  Text(
                    'پایان و ثبت',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ⚡ حالت عادی (قبل از شروع)
  return GestureDetector(
    onTap: () => _showTimerSheet(context),
    child: Container(
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: colors.textPrimary,
        boxShadow: [
          BoxShadow(
            color: colors.textPrimary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.play_arrow_rounded,
            color: colors.background,
            size: 28,
          ),
          const SizedBox(width: 8),
          Text(
            'شروع تایمر مطالعه',
            style: TextStyle(
              color: colors.background,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildManualButton() {
  final colors = context.colors;

  return GestureDetector(
    onTap: () => _showManualSheet(context),
    child: Container(
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: colors.cardBackground,
        border: Border.all(color: colors.border, width: 1.5),   // ← const برداشته شد
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [                                              // ← const برداشته شد
          Icon(
            Icons.access_time_rounded,
            color: colors.gradientStart,                         // ← داینامیک
            size: 22,
          ),
          const SizedBox(width: 8),
          Text(
            'افزودن دستی',
            style: TextStyle(
              color: colors.gradientStart,                       // ← داینامیک
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildResetButton() {
    final colors = context.colors;
    return GestureDetector(
      onTap: _resetTodayHours,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: colors.cardBackground,
          border: Border.all(
            color: const Color(0xFFEF4444).withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.refresh_rounded,
                color: Color(0xFFEF4444), size: 22),
            SizedBox(width: 8),
            Text(
              'صفر کردن مطالعه امروز',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChart() {
    final weekDays = _getWeekDays(_selectedWeek);
    final maxHours =
    weekDays.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final chartMax = maxHours < 4 ? 4.0 : maxHours;
    final totalWeeks = _getTotalWeeks();
    final colors = context.colors;

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
child: Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
          // عنوان راست، جمع ساعت چپ
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${weekDays.map((e) => e.value).reduce((a, b) => a + b).toStringAsFixed(1)} ساعت',
                style: TextStyle(
                  fontSize: 13,
                  color: colors.gradientStart,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _getWeekLabel(_selectedWeek, totalWeeks),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_selectedWeek),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (context, animValue, child) {
                return BarChart(
BarChartData(
  alignment: BarChartAlignment.spaceAround,
  maxY: chartMax,
  barTouchData: BarTouchData(
    enabled: true,
    touchTooltipData: BarTouchTooltipData(
      getTooltipColor: (group) => colors.cardBackground,
      tooltipBorderRadius: BorderRadius.circular(12),
      tooltipPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      getTooltipItem: (group, groupIndex, rod, rodIndex) {
        final hours = rod.toY;
        return BarTooltipItem(
          '${hours.toStringAsFixed(1)} ساعت',
          TextStyle(
            color: colors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        );
      },
    ),
  ),
  titlesData: FlTitlesData(
    show: true,
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        getTitlesWidget: (value, meta) {
          final index = value.toInt();
          if (index < 0 || index >= weekDays.length) {
            return const SizedBox();
          }
          final date = weekDays[index].key;
          final daysDiff = date.difference(todayDate).inDays;

          // متن زیر ستون
          String dayLabel;
          if (daysDiff == 0) {
            dayLabel = 'امروز';
          } else if (daysDiff == -1) {
            dayLabel = 'دیروز';
          } else if (daysDiff == -2) {
            dayLabel = '۲ روز پیش';
          } else if (daysDiff == -3) {
            dayLabel = '۳ روز پیش';
          } else {
            final weekdays = ['د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'];
            dayLabel = weekdays[date.weekday % 7];
          }

          final isToday = daysDiff == 0;
          final isFuture = daysDiff > 0;

          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              isFuture ? '' : dayLabel,
              style: TextStyle(
                color: isToday
                    ? colors.gradientStart
                    : colors.textTertiary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        },
      ),
    ),
    leftTitles: const AxisTitles(
      sideTitles: SideTitles(showTitles: false),
    ),
    topTitles: const AxisTitles(
      sideTitles: SideTitles(showTitles: false),
    ),
    rightTitles: const AxisTitles(
      sideTitles: SideTitles(showTitles: false),
    ),
  ),
gridData: FlGridData(show: false),

  borderData: FlBorderData(show: false),
  barGroups: List.generate(weekDays.length, (index) {
    final date = weekDays[index].key;
    final daysDiff = date.difference(todayDate).inDays;
    final isToday = daysDiff == 0;
    final isFuture = daysDiff > 0;
    final hours = weekDays[index].value;

    // ستون‌های آینده → کاملاً خالی
    if (isFuture) {
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: 0,
            width: 22,
            borderRadius: BorderRadius.circular(10),
          ),
        ],
      );
    }

    return BarChartGroupData(
      x: index,
      barRods: [
        BarChartRodData(
          toY: hours * animValue,
          width: isToday ? 28 : 22,
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            colors: isToday
                ? [
                    colors.gradientStart,
                    colors.gradientEnd,
                  ]
                : [
                    const Color(0xFF93C5FD),
                    const Color(0xFF93C5FD),
                  ],
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
          ),

        ),
      ],
    );
  }),
),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // جداکننده
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  colors.border,
                  Colors.transparent,
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // دکمه‌های هفته‌ها
          _buildWeekSelector(totalWeeks),
        ],
      ),
    );
  }

Widget _buildWeekSelector(int totalWeeks) {
    final colors = context.colors;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.divider,
        borderRadius: BorderRadius.circular(22),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        reverse: false,                              // ← عوض شد
        itemCount: totalWeeks,
        itemBuilder: (context, index) {
          final isSelected = index == _selectedWeek;
          return GestureDetector(
            onTap: () => setState(() => _selectedWeek = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.gradientStart
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: colors.gradientStart.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  _getWeekLabel(index, totalWeeks),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? Colors.white
                        : colors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
void _showTimerSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => TimerSheet(
      onChanged: () {
        _restoreTimer();
      },
    ),
  );
}

  void _showManualSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ManualTimeSheet(
        onSave: _addStudyTime,
      ),
    );
  }
}

// ============ تایمر زنده ============


// ============ تایمر زنده (پایدار) ============
class TimerSheet extends StatefulWidget {
  final VoidCallback onChanged;

  const TimerSheet({super.key, required this.onChanged});

  @override
  State<TimerSheet> createState() => _TimerSheetState();
}

class _TimerSheetState extends State<TimerSheet>
    with WidgetsBindingObserver {
  Timer? _ticker;
  int _seconds = 0;
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restore();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final start = prefs.getInt('timerStartTime');
    if (start != null) {
      if (!mounted) return;
      setState(() => _isRunning = true);
      _startTicker();
    }
  }

  Future<void> _sync() async {
    final prefs = await SharedPreferences.getInstance();
    final start = prefs.getInt('timerStartTime');
    if (start == null) return;
    final elapsed =
        (DateTime.now().millisecondsSinceEpoch - start) ~/ 1000;
    if (!mounted) return;
    setState(() => _seconds = elapsed);
  }

  void _startTicker() {
    _ticker?.cancel();
    _sync();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _sync());
  }

  Future<void> _toggle() async {
    final prefs = await SharedPreferences.getInstance();
    if (_isRunning) {
      // توقف
      await prefs.remove('timerStartTime');
      _ticker?.cancel();
      if (!mounted) return;
      setState(() => _isRunning = false);
      widget.onChanged();
    } else {
      // شروع
      await prefs.setInt(
        'timerStartTime',
        DateTime.now().millisecondsSinceEpoch,
      );
      if (!mounted) return;
      setState(() {
        _isRunning = true;
        _seconds = 0;
      });
      _startTicker();
      widget.onChanged();
    }
  }

  Future<void> _reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('timerStartTime');
    _ticker?.cancel();
    if (!mounted) return;
    setState(() {
      _seconds = 0;
      _isRunning = false;
    });
    widget.onChanged();
  }

  Future<void> _saveAndClose() async {
    final prefs = await SharedPreferences.getInstance();
    final start = prefs.getInt('timerStartTime');
    if (start != null) {
      // اگه در حال شمارشه، متوقف نکن، فقط مقدار رو بگیر و برو
      // (تایمر پشت صحنه ادامه پیدا می‌کنه)
      Navigator.of(context).pop();
      widget.onChanged();
      return;
    }
    // اگه متوقفه، ثبت کن
    final mins = _seconds ~/ 60;
    final hours = mins ~/ 60;
    final remaining = mins % 60;
    if (mins >= 1) {
      // ⚡ از طریق callback قدیمی ذخیره می‌کنیم
      // این callback توی StudyScreen اضافه می‌شه
    }
    Navigator.of(context).pop();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final minutes = _seconds ~/ 60;
    final secs = _seconds % 60;
    final timeStr =
        '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(32),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'تایمر مطالعه',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 220,
                  height: 220,
                  child: CircularProgressIndicator(
                    value: (_seconds % 60) / 60,
                    strokeWidth: 12,
                    backgroundColor: colors.border,
                    valueColor: AlwaysStoppedAnimation(
                      colors.gradientStart,
                    ),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isRunning
                ? 'حتی اگه از اپ بری بیرون، تایمر ادامه پیدا می‌کنه'
                : 'برای شروع، دکمه پلی رو بزن',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: colors.textTertiary,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _toggle,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [colors.gradientStart, colors.gradientEnd],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            colors.gradientStart.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: _reset,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.cardBackground,
                    border: Border.all(
                      color: colors.border,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.refresh_rounded,
                    color: colors.textTertiary,
                    size: 26,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  colors: [colors.gradientStart, colors.gradientEnd],
                ),
              ),
              child: ElevatedButton(
                onPressed: _saveAndClose,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Text(
                  _isRunning ? 'بستن (تایمر ادامه داره)' : 'بستن',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ============ ساعت چرخشی ============
class ManualTimeSheet extends StatefulWidget {
  final Function(int hours, int minutes) onSave;

  const ManualTimeSheet({super.key, required this.onSave});

  @override
  State<ManualTimeSheet> createState() => _ManualTimeSheetState();
}

class _ManualTimeSheetState extends State<ManualTimeSheet> {
  int _hours = 2;
  int _minutes = 30;

    @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(                              // ← const برداشته شد
        color: colors.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(32),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colors.border,                            // ← const برداشته شد
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(                                                // ← const برداشته شد
            'چند ساعت مطالعه کردی؟',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(                                                // ← const برداشته شد
            'با کشیدن هر ستون، عدد رو تغییر بده',
            style: TextStyle(
              fontSize: 13,
              color: colors.textTertiary,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 56,
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 15,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(
                      color: colors.gradientStart.withOpacity(0.3),   // ← const برداشته شد
                      width: 1.5,
                    ),
                  ),
                ),
                                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildWheel(
                        value: _hours,
                        max: 16,
                        onChanged: (val) => setState(() => _hours = val),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          ':',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      _buildWheel(
                        value: _minutes,
                        max: 59,
                        onChanged: (val) => setState(() => _minutes = val),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: colors.gradientStart.withOpacity(0.1),      // ← const برداشته شد
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(                                            // ← const برداشته شد
                  Icons.access_time_rounded,
                  color: colors.gradientStart,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  '$_hours ساعت و $_minutes دقیقه',
                  style: TextStyle(                              // ← const برداشته شد
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: colors.gradientStart,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(                       // ← const برداشته شد
                  colors: [colors.gradientStart, colors.gradientEnd],
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.gradientStart.withOpacity(0.4),   // ← const برداشته شد
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  widget.onSave(_hours, _minutes);
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Text(                                     // ← const برداشته شد
                  'ثبت کن',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,                         // ← ثابت (روی گرادیانت)
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

    Widget _buildWheel({
    required int value,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    final colors = context.colors;

    return SizedBox(
      width: 90,
      height: 240,
      child: ListWheelScrollView.useDelegate(
        itemExtent: 56,
        perspective: 0.005,
        diameterRatio: 1.6,
        physics: const FixedExtentScrollPhysics(),
        controller: FixedExtentScrollController(initialItem: value),
        onSelectedItemChanged: onChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: max + 1,
          builder: (context, index) {
            final isSelected = index == value;
            return Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: isSelected ? 32 : 22,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected
                      ? colors.textPrimary
                      : colors.textTertiary.withOpacity(0.4),
                ),
                child: Text(
                  index.toString().padLeft(2, '0'),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}