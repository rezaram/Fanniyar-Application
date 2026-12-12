import 'package:flutter/material.dart';

import '../../app_colors.dart';
import '../../app_theme.dart';
import '../models/quiz_question_lite.dart';
import '../models/quiz_result.dart';
import '../services/quiz_db_service.dart';
import '../services/quiz_history_service.dart';
import 'category_picker_screen.dart';
import 'quiz_history_screen.dart';
import 'quiz_result_screen.dart';
import 'quiz_taking_screen.dart';

class QuizHomeScreen extends StatefulWidget {
  final String userField;
  const QuizHomeScreen({super.key, required this.userField});

  @override
  State<QuizHomeScreen> createState() => _QuizHomeScreenState();
}

class _QuizHomeScreenState extends State<QuizHomeScreen> {
  bool _loading = true;
  int _totalQuizzes = 0;
  int _totalQuestions = 0;
  double _avgPercent = 0;
  int _totalDbQuestions = 0;
  QuizResult? _lastResult;
  bool _startingQuick = false;
  bool _startingCode = false;

  // ⚡ متادیتا برای نمایش نام درس/پودمان
  Map<String, LessonMetaLite> _lessonMeta = {};
  Map<String, String> _topicTitles = {};

  // رنگ ثابت
  static const Color _dark = Color(0xFF0F172A);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _green = Color(0xFF10B981);
  static const Color _red = Color(0xFFEF4444);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stats = await QuizHistoryService.getStats();
      final history = await QuizHistoryService.load();
      final db = QuizDbService.instance;

      int totalDb = 0;
      for (final t in [
        QuizDbService.tableTechnical,
        QuizDbService.tableFoundation,
        QuizDbService.tableNonTechnical,
        QuizDbService.tableGeneral,
      ]) {
        totalDb += await db.countByCategory(t);
      }

      // ⚡ لود متادیتا
      final meta = await db.getAllLessonMeta();
      final topics = await db.getAllTopicTitles();

      if (!mounted) return;
      setState(() {
        _totalQuizzes = stats['totalQuizzes'] as int? ?? 0;
        _totalQuestions = stats['totalQuestions'] as int? ?? 0;
        _avgPercent =
            (stats['averagePercent'] as num?)?.toDouble() ?? 0;
        _totalDbQuestions = totalDb;
        _lastResult = history.isNotEmpty ? history.first : null;
        _lessonMeta = meta;
        _topicTitles = topics;
        _loading = false;
      });
    } catch (e) {
      debugPrint('❌ QuizHome load error: $e');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  // ==========================================================
  //     helpers: نام درس + نام پودمان
  // ==========================================================
  String _lessonName(QuizResult r) {
    if (r.lessonKey == null) return 'آزمون سریع';
    return _lessonMeta[r.lessonKey]?.title ?? r.lessonKey!;
  }

  String _topicName(QuizResult r) {
    if (r.lessonKey == null) return 'از همه‌ی درس‌ها';
    if (r.topicNumber == null) return 'از کل کتاب';

    final meta = _lessonMeta[r.lessonKey];
    final type = meta?.topicType ?? 'پودمان';
    final key = '${r.lessonKey}|${r.topicNumber}';
    final title = _topicTitles[key] ?? '';

    if (title.isEmpty) return '$type ${r.topicNumber}';

    // ⚡ اگه title خودش با prefix شروع می‌شه، دوباره اضافه نکن
    final prefix = '$type ${r.topicNumber}';
    if (title.startsWith(prefix)) return title;
    return '$prefix: $title';
  }

  // ==========================================================
  //     باز کردن کارنامه‌ی آخرین آزمون
  // ==========================================================
  Future<void> _openLastResult(QuizResult r) async {
    // اگه سوالات ذخیره نشدن → فقط کارنامه بدون جزئیات
    if (r.questionIds.isEmpty || r.tableName == null) {
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizResultScreen(result: r),
        ),
      );
      _load();
      return;
    }

    try {
      final db = QuizDbService.instance;
      final questions = await db.getQuestionsByIds(
        r.tableName!,
        r.questionIds,
      );
      final byId = <int, QuizQuestionLite>{
        for (var q in questions) q.id: q,
      };
      final ordered = <QuizQuestionLite>[];
      for (final id in r.questionIds) {
        final q = byId[id];
        if (q != null) ordered.add(q);
      }

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizResultScreen(
            result: r,
            questions: ordered,
            userAnswers: r.userAnswers,
          ),
        ),
      );
      _load();
    } catch (e) {
      debugPrint('❌ Open last result error: $e');
    }
  }

  Future<void> _startQuickQuiz() async {
    if (_startingQuick) return;
    setState(() => _startingQuick = true);
    try {
      final questions =
          await QuizDbService.instance.getRandomFromAll(count: 10);
      if (!mounted) return;

      if (questions.isEmpty) {
        setState(() => _startingQuick = false);
        _showSnack('سوالی پیدا نشد');
        return;
      }

      setState(() => _startingQuick = false);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizTakingScreen(
            questions: questions,
            mode: 'quick',
          ),
        ),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => _startingQuick = false);
      _showSnack('خطا در شروع آزمون');
    }
  }

  /// 🎯 Long-press روی greeting → ذخیره‌ی سوالات کد در تاریخچه
  

  void _showSnack(String msg) {
    final colors = context.colors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Directionality(
          textDirection: TextDirection.rtl,
          child: Text(msg,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        backgroundColor: colors.gradientStart,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: _loading
              ? Center(
                  child: CircularProgressIndicator(
                    color: colors.gradientStart,
                  ),
                )
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGreeting(colors),
                      const SizedBox(height: 26),
                      _buildHeroCard(colors),
                      const SizedBox(height: 12),
                      _buildMiniCards(colors),
                      const SizedBox(height: 28),
                      _buildStatsStrip(colors),
                      if (_lastResult != null) ...[
                        const SizedBox(height: 28),
                        _buildLastResult(colors, _lastResult!),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  // ==========================================================
  //     گرتینگ
  // ==========================================================
  Widget _buildGreeting(AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
                Row(
          children: [
            Expanded(
              child: Text(
                'خودت رو نشون بده',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                  height: 1.35,
                  letterSpacing: -0.7,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              width: 28,
              height: 3,
              decoration: BoxDecoration(
                color: _amber,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '11015 سوال منتظرته',
              style: TextStyle(
                fontSize: 13,
                color: colors.textTertiary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================================
  //           Hero Card: آزمون سریع
  // ==========================================================
    Widget _buildHeroCard(AppColors colors) {
    // 🆕 تشخیص دارک مود
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 🎨 رنگ‌های کارت بر اساس تم
    final cardBg = isDark ? Colors.white : _dark;
    final titleColor = isDark ? Colors.black : Colors.white;
    final subtitleColor =
        isDark ? Colors.black.withOpacity(0.65) : Colors.white.withOpacity(0.7);
    final arrowBg = isDark ? _dark : Colors.white;
    final arrowColor = isDark ? Colors.white : _dark;
    final decorCircle =
        isDark ? _amber.withOpacity(0.15) : _amber.withOpacity(0.08);

    return GestureDetector(
      onTap: _startingQuick ? null : _startQuickQuiz,
      child: Container(
        height: 118,
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withOpacity(0.3)
                  : Colors.black.withOpacity(0.2),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: decorCircle,
                  ),
                ),
              ),
              Row(
                children: [
                  // آیکون کهربایی (توی هر دو تم کهربایی می‌مونه)
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _amber,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: _amber.withOpacity(0.5),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: _startingQuick
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.bolt_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'آزمون سریع',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: titleColor,
                            letterSpacing: -0.5,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: _amber,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '10 سوال تصادفی از همه‌ی درس‌ها',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: subtitleColor,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // دکمه‌ی فلش
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: arrowBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: arrowColor,
                      size: 20,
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

  // ==========================================================
  //          دو کارت رنگی
  // ==========================================================
  Widget _buildMiniCards(AppColors colors) {
    return Row(
      children: [
        Expanded(
          child: _miniCard(
            icon: Icons.menu_book_rounded,
            title: 'آزمون درسی',
            subtitle: 'از کتاب دلخواه',
            color: colors.gradientStart,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CategoryPickerScreen(
                    userField: widget.userField,
                  ),
                ),
              );
              _load();
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _miniCard(
            icon: Icons.bar_chart_rounded,
            title: 'تاریخچه',
            subtitle: 'آمار آزمون‌ها',
            color: _green,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const QuizHistoryScreen(),
                ),
              );
              _load();
            },
          ),
        ),
      ],
    );
  }

  Widget _miniCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 150,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.22),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withOpacity(0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //        آمار
  // ==========================================================
  Widget _buildStatsStrip(AppColors colors) {
    final Color avgColor = _totalQuizzes == 0
        ? colors.textTertiary
        : _avgPercent >= 70
            ? _green
            : _avgPercent >= 40
                ? _amber
                : _red;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.border.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            Expanded(
              child: _statItem(
                colors: colors,
                icon: Icons.quiz_rounded,
                iconColor: colors.gradientStart,
                value: '$_totalQuizzes',
                label: 'آزمون',
              ),
            ),
            _thinDivider(colors),
            Expanded(
              child: _statItem(
                colors: colors,
                icon: Icons.trending_up_rounded,
                iconColor: avgColor,
                value: _totalQuizzes == 0
                    ? '—'
                    : '${_avgPercent.round()}%',
                label: 'میانگین',
              ),
            ),
            _thinDivider(colors),
            Expanded(
              child: _statItem(
                colors: colors,
                icon: Icons.help_outline_rounded,
                iconColor: _green,
                value: '$_totalQuestions',
                label: 'سوال',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem({
    required AppColors colors,
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 17),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: colors.textPrimary,
              letterSpacing: -1,
              height: 1,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            color: colors.textTertiary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _thinDivider(AppColors colors) {
    return Container(
      width: 1,
      height: 40,
      color: colors.divider,
    );
  }

  // ==========================================================
  //      🆕 آخرین آزمون — با نام درس + کلیک به کارنامه
  // ==========================================================
  Widget _buildLastResult(AppColors colors, QuizResult r) {
    final int pct = r.percentageInt;
    final Color pctColor = pct >= 70
        ? _green
        : pct >= 40
            ? _amber
            : _red;

    final lessonName = _lessonName(r);
    final topicName = _topicName(r);
    final isQuick = r.lessonKey == null;
    final lessonColor = isQuick ? _amber : colors.gradientStart;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // هدر بخش
        Padding(
          padding: const EdgeInsets.only(right: 4, bottom: 12),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 14,
                decoration: BoxDecoration(
                  color: pctColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'آخرین آزمون',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              const Spacer(),
              Text(
                _timeAgo(r.date),
                style: TextStyle(
                  fontSize: 11,
                  color: colors.textTertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        // کارت اصلی — کلیک → کارنامه
        GestureDetector(
          onTap: () => _openLastResult(r),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colors.border.withOpacity(0.4),
                width: 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // حلقه‌ی درصد
                SizedBox(
                  width: 56,
                  height: 56,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        tween: Tween(begin: 0, end: pct / 100),
                        builder: (context, value, _) {
                          return SizedBox(
                            width: 56,
                            height: 56,
                            child: CircularProgressIndicator(
                              value: value,
                              strokeWidth: 4.5,
                              strokeCap: StrokeCap.round,
                              backgroundColor:
                                  colors.divider.withOpacity(0.4),
                              valueColor:
                                  AlwaysStoppedAnimation(pctColor),
                            ),
                          );
                        },
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '$pct',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: pctColor,
                            letterSpacing: -0.5,
                            height: 1,
                            fontFamily: 'Roboto',
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),

                // محتوا
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ردیف ۱: آیکون + نام درس
                      Row(
                        children: [
                          Icon(
                            isQuick
                                ? Icons.bolt_rounded
                                : Icons.menu_book_rounded,
                            size: 14,
                            color: lessonColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              lessonName,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: colors.textPrimary,
                                letterSpacing: -0.2,
                                height: 1.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),

                      // ردیف ۲: پودمان
                      Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Text(
                          topicName,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: colors.textTertiary,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 9),

                      // ردیف ۳: چیپ‌ها + دکمه‌ی مرور
                      Row(
                        children: [
                          _statChip(
                            icon: Icons.check_rounded,
                            value: '${r.correctCount}',
                            color: _green,
                          ),
                          const SizedBox(width: 5),
                          _statChip(
                            icon: Icons.close_rounded,
                            value: '${r.wrongCount}',
                            color: _red,
                          ),
                          const Spacer(),
                          // دکمه‌ی مرور
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: pctColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'مرور',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: pctColor,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Icon(
                                  Icons.arrow_back_rounded,
                                  size: 12,
                                  color: pctColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ⚡ چیپ کوچیک آماری (کپی از تاریخچه)
  Widget _statChip({
    required IconData icon,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: color,
                fontFamily: 'Roboto',
                fontFeatures: const [
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'همین الان';
    if (diff.inMinutes < 60) return '${diff.inMinutes}د';
    if (diff.inHours < 24) return '${diff.inHours}س';
    if (diff.inDays < 30) return '${diff.inDays}ر';
    return '${(diff.inDays / 30).floor()}م';
  }
}