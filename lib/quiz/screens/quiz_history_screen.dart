import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:fuzzy/fuzzy.dart';

import '../../app_colors.dart';
import '../../app_theme.dart';
import '../models/quiz_question_lite.dart';
import '../models/quiz_result.dart';
import '../services/quiz_db_service.dart';
import '../services/quiz_history_service.dart';
import 'quiz_result_screen.dart';

class QuizHistoryScreen extends StatefulWidget {
  const QuizHistoryScreen({super.key});

  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  static const Color _correct = Color(0xFF10B981);
  static const Color _wrong = Color(0xFFEF4444);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _dark = Color(0xFF0F172A);

  bool _loading = true;
  List<QuizResult> _results = [];
  Map<String, dynamic> _stats = {};

  Map<String, LessonMetaLite> _lessonMeta = {};
  Map<String, String> _topicTitles = {};
  Map<String, String> _lessonCategories = {};
  String? _filterCategory; // null = همه
  int _chartRange = 20;    // 20 / 50 / 0=همه

  // ⚡ search
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await QuizHistoryService.load();
      final stats = await QuizHistoryService.getStats();
      final db = QuizDbService.instance;
      final meta = await db.getAllLessonMeta();
      final topics = await db.getAllTopicTitles();
      final categories = await db.getLessonCategories();

      if (!mounted) return;
      setState(() {
        _results = results;
        _stats = stats;
        _lessonMeta = meta;
        _topicTitles = topics;
        _lessonCategories = categories;
        _loading = false;
      });
    } catch (e) {
      debugPrint('❌ History load error: $e');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _clearAll() async {
    final colors = context.colors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'پاک کردن تاریخچه؟',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          content: Text(
            'همه‌ی ${_results.length} آزمون پاک می‌شن. مطمئنی؟',
            style: TextStyle(color: colors.textSecondary, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'لغو',
                style: TextStyle(
                  color: colors.textTertiary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _wrong,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'بله، پاک کن',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    await QuizHistoryService.clear();
    if (!mounted) return;
    await _load();
  }

  // ⚡ حذف تکی با امکان بازگردانی
  Future<void> _deleteOne(QuizResult r) async {
    final current = await QuizHistoryService.load();
    final updated = current.where((e) => e.id != r.id).toList();
    await QuizHistoryService.replaceAll(updated);

    if (!mounted) return;
    setState(() {
      _results = updated;
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'آزمون حذف شد',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'بازگردانی',
          onPressed: () async {
            await QuizHistoryService.replaceAll(current);
            if (!mounted) return;
            setState(() => _results = current);
          },
        ),
      ),
    );
  }

  Future<void> _openResult(QuizResult r) async {
    if (r.questionIds.isEmpty || r.tableName == null) {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizResultScreen(result: r),
        ),
      );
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
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizResultScreen(
            result: r,
            questions: ordered,
            userAnswers: r.userAnswers,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ Open result error: $e');
    }
  }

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

    // 🆕 اگه title خودش با «درس X» یا «پودمان X» شروع می‌شه، دوباره اضافه نکن
    final prefix = '$type ${r.topicNumber}';
    if (title.startsWith(prefix)) {
      return title;
    }
    return '$prefix: $title';
  } 

  // ⚡ لیست فیلترشده بر اساس دسته (برای نمودار + لیست)
  List<QuizResult> get _filteredByCategory {
    if (_filterCategory == null) return _results;
    return _results.where((r) {
      if (r.lessonKey == null) {
        return _filterCategory == 'quick';
      }
      return _lessonCategories[r.lessonKey] == _filterCategory;
    }).toList();
  }

  // ⚡ لیست بعد از جستجو
  List<QuizResult> get _filteredBySearch {
    final base = _filteredByCategory;
    if (_searchQuery.trim().isEmpty) return base;

    final query = _searchQuery.trim();
    final results = <QuizResult>[];

    for (final r in base) {
      final lesson = _lessonName(r);
      final topic = _topicName(r);

      final f = Fuzzy(
        [lesson, topic],
        options: FuzzyOptions(
          threshold: 0.4,
          tokenize: true,
        ),
      );
      if (f.search(query).isNotEmpty) {
        results.add(r);
      }
    }
    return results;
  }

  // ==========================================================
  //                       Build
  // ==========================================================
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: _loading
              ? Center(
                  child: CircularProgressIndicator(
                    color: colors.gradientStart,
                  ),
                )
              : _results.isEmpty
                  ? _buildEmpty(colors)
                  : CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        // هدر
                        SliverToBoxAdapter(child: _buildHeader(colors)),

                        // تفکیک دسته‌بندی
                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            child: _buildCategoryBreakdown(colors),
                          ),
                        ),

                        // نمودار روند
                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            child: _buildProgressChart(colors),
                          ),
                        ),

                        // 🆕 کادر جستجو
                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.fromLTRB(20, 0, 20, 14),
                            child: _buildSearchBox(colors),
                          ),
                        ),

                        // گروه‌ها
                        SliverPadding(
                          padding:
                              const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate(
                              _buildGroupedList(colors),
                            ),
                          ),
                        ),

                        // دکمه‌ی پاک کردن
                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.fromLTRB(20, 8, 20, 40),
                            child: _buildClearButton(),
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  // ==========================================================
  //                هدر ساده
  // ==========================================================
  Widget _buildHeader(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_forward_rounded,
              color: colors.textPrimary,
            ),
          ),
          Expanded(
            child: Text(
              'تاریخچه‌ی آزمون‌ها',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: colors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //          🆕 کادر جستجو
  // ==========================================================
  Widget _buildSearchBox(AppColors colors) {
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.border.withOpacity(0.4),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 14, left: 8),
            child: Icon(
              Icons.search_rounded,
              size: 20,
              color: colors.textTertiary,
            ),
          ),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'جستجو در درس یا پودمان...',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: colors.textTertiary,
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colors.textTertiary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================================
  //       نمودار روند پیشرفت
  // ==========================================================
  Widget _buildProgressChart(AppColors colors) {
    final filtered = _filteredByCategory;

    final List<QuizResult> ranged;
    if (_chartRange == 0) {
      ranged = filtered;
    } else {
      ranged = filtered.take(_chartRange).toList();
    }

    final recent = ranged.reversed.toList();

    if (recent.length < 2) {
      return _buildChartWithPills(
        colors,
        child: _buildChartPlaceholder(colors, recent),
      );
    }

    final spots = <FlSpot>[];
    for (int i = 0; i < recent.length; i++) {
      spots.add(FlSpot(i.toDouble(), recent[i].percentage));
    }

    final avg =
        recent.map((r) => r.percentage).reduce((a, b) => a + b) /
            recent.length;

    final last = recent.last.percentage;
    final change = last - avg;

    final best = recent.map((r) => r.percentage).reduce(
          (a, b) => a > b ? a : b,
        );
    final worst = recent.map((r) => r.percentage).reduce(
          (a, b) => a < b ? a : b,
        );

    final Color lineColor = change >= 5
        ? _correct
        : change <= -5
            ? _wrong
            : colors.gradientStart;

    final bool needsScroll = recent.length > 12;

    return _buildChartWithPills(
      colors,
      change: change,
      lineColor: lineColor,
      count: recent.length,
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: needsScroll
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(
                      width: recent.length * 42.0 + 40,
                      child: _buildLineChart(
                        colors,
                        recent,
                        spots,
                        avg,
                        lineColor,
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _buildLineChart(
                      colors,
                      recent,
                      spots,
                      avg,
                      lineColor,
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                Expanded(
                  child: _chartStat(
                    colors,
                    label: 'میانگین',
                    value: '${avg.round()}%',
                    color: colors.textSecondary,
                  ),
                ),
                _chartVDivider(colors),
                Expanded(
                  child: _chartStat(
                    colors,
                    label: 'بهترین',
                    value: '${best.toInt()}%',
                    color: _correct,
                  ),
                ),
                _chartVDivider(colors),
                Expanded(
                  child: _chartStat(
                    colors,
                    label: 'ضعیف‌ترین',
                    value: '${worst.toInt()}%',
                    color: _wrong,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartWithPills(
    AppColors colors, {
    required Widget child,
    double? change,
    Color? lineColor,
    int? count,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.border.withOpacity(0.4),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'روند پیشرفت',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: colors.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (_filterCategory != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _filterColor().withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _filterLabel(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: _filterColor(),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      count != null
                          ? '$count آزمون'
                          : 'داده‌ی کافی نداری',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _buildRangeDropdown(colors),
              const SizedBox(width: 8),
              if (change != null && lineColor != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: lineColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        change >= 0
                            ? Icons.trending_up_rounded
                            : Icons.trending_down_rounded,
                        size: 15,
                        color: lineColor,
                      ),
                      const SizedBox(width: 5),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${change >= 0 ? "+" : ""}${change.round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: lineColor,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildRangeDropdown(AppColors colors) {
    final label = _chartRange == 0
        ? 'همه'
        : '${_chartRange == 20 ? "۲۰" : "۵۰"}';

    return GestureDetector(
      onTap: () => _openRangePicker(),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: colors.border.withOpacity(0.5),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: colors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRangePicker() async {
    final colors = context.colors;

    final result = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.only(right: 4, bottom: 14),
                child: Row(
                  children: [
                    Text(
                      'بازه‌ی نمایش',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              _rangeOption(ctx, colors, '۲۰ آزمون آخر', 20),
              const SizedBox(height: 6),
              _rangeOption(ctx, colors, '۵۰ آزمون آخر', 50),
              const SizedBox(height: 6),
              _rangeOption(ctx, colors, 'همه', 0),
            ],
          ),
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() => _chartRange = result);
    }
  }

  Widget _rangeOption(
    BuildContext ctx,
    AppColors colors,
    String label,
    int value,
  ) {
    final isActive = _chartRange == value;
    return GestureDetector(
      onTap: () => Navigator.pop(ctx, value),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: isActive
              ? colors.gradientStart.withOpacity(0.08)
              : colors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive
                ? colors.gradientStart.withOpacity(0.4)
                : colors.border.withOpacity(0.4),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isActive
                      ? colors.gradientStart
                      : colors.textPrimary,
                ),
              ),
            ),
            if (isActive)
              Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: colors.gradientStart,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLineChart(
    AppColors colors,
    List<QuizResult> recent,
    List<FlSpot> spots,
    double avg,
    Color lineColor,
  ) {
    return LineChart(
      LineChartData(
        minY: -20,
        maxY: 110,
        minX: -0.4,
        maxX: (recent.length - 1).toDouble() + 0.4,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 20,
          getDrawingHorizontalLine: (value) => FlLine(
            color: colors.divider.withOpacity(0.4),
            strokeWidth: 1,
            dashArray: [3, 3],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 20,
              reservedSize: 38,
              getTitlesWidget: (value, meta) {
                if (value < -20 || value > 100) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '${value.toInt()}%',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 26,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= recent.length) {
                  return const SizedBox.shrink();
                }
                final step = recent.length > 30
                    ? 5
                    : recent.length > 15
                        ? 3
                        : recent.length > 8
                            ? 2
                            : 1;
                if (i % step != 0) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _shortDate(recent[i].date),
                    style: TextStyle(
                      fontSize: 9,
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => _dark,
            tooltipBorderRadius: BorderRadius.circular(10),
            tooltipPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            getTooltipItems: (spots) => spots.map((s) {
              if (s.barIndex != 0) return null;
              final idx = s.x.toInt();
              if (idx < 0 || idx >= recent.length) {
                return null;
              }
              return LineTooltipItem(
                '${s.y.toInt()}%',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
                children: [
                  TextSpan(
                    text: '  ${_shortDate(recent[idx].date)}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.22,
            color: lineColor,
            barWidth: 2.5,
            isStrokeCapRound: true,
            preventCurveOverShooting: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, __, ___) =>
                  FlDotCirclePainter(
                radius: recent.length > 30 ? 2 : 3.5,
                color: colors.cardBackground,
                strokeWidth: 2,
                strokeColor: lineColor,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  lineColor.withOpacity(0.22),
                  lineColor.withOpacity(0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          LineChartBarData(
            spots: [
              FlSpot(0, avg),
              FlSpot((recent.length - 1).toDouble(), avg),
            ],
            isCurved: false,
            color: colors.textTertiary.withOpacity(0.35),
            barWidth: 1.2,
            dashArray: [4, 4],
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildChartPlaceholder(
      AppColors colors, List<QuizResult> recent) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.border.withOpacity(0.4),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.gradientStart.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.show_chart_rounded,
              color: colors.gradientStart,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'هنوز نمودار نداریم',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'حداقل ۲ آزمون بده تا روند پیشرفتت رو ببینی',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: colors.textTertiary,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartStat(
    AppColors colors, {
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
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

  Widget _chartVDivider(AppColors colors) {
    return Container(
      width: 1,
      height: 28,
      color: colors.divider.withOpacity(0.6),
    );
  }

  // ⚡ تاریخ کوتاه شمسی (روز/ماه — مثلاً 20/7)
  String _shortDate(DateTime d) {
    final j = Jalali.fromDateTime(d);
    return '${j.day}/${j.month}';
  }

  // ==========================================================
  //       🆕 گروه‌بندی با میانگین + Swipe to delete
  // ==========================================================
  List<Widget> _buildGroupedList(AppColors colors) {
    final list = _filteredBySearch;

    if (list.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 40,
                  color: colors.textTertiary,
                ),
                const SizedBox(height: 12),
                Text(
                  'چیزی پیدا نشد',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final weekAgo = today.subtract(const Duration(days: 7));
    final monthAgo = today.subtract(const Duration(days: 30));

    final groups = <String, List<QuizResult>>{
      'امروز': [],
      'دیروز': [],
      'این هفته': [],
      'این ماه': [],
      'قدیمی‌تر': [],
    };

    for (final r in list) {
      final d = DateTime(r.date.year, r.date.month, r.date.day);
      if (d == today) {
        groups['امروز']!.add(r);
      } else if (d == yesterday) {
        groups['دیروز']!.add(r);
      } else if (d.isAfter(weekAgo)) {
        groups['این هفته']!.add(r);
      } else if (d.isAfter(monthAgo)) {
        groups['این ماه']!.add(r);
      } else {
        groups['قدیمی‌تر']!.add(r);
      }
    }

    final widgets = <Widget>[];

    groups.forEach((label, items) {
      if (items.isEmpty) return;

      // ⚡ میانگین گروه
      final avg = items
              .map((r) => r.percentage)
              .reduce((a, b) => a + b) /
          items.length;
      final avgInt = avg.round();

      widgets.add(Padding(
        padding: EdgeInsets.only(
          top: widgets.isEmpty ? 0 : 22,
          bottom: 12,
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: colors.textPrimary,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: colors.divider.withOpacity(0.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${items.length}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: colors.textSecondary,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 1,
                color: colors.divider.withOpacity(0.5),
              ),
            ),
            const SizedBox(width: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                'میانگین $avgInt%',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: colors.textTertiary,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ],
        ),
      ));

      for (final r in items) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Dismissible(
            key: ValueKey(r.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 20),
              decoration: BoxDecoration(
                color: _wrong.withOpacity(0.15),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: _wrong,
                size: 24,
              ),
            ),
            confirmDismiss: (_) async {
              return await showDialog<bool>(
                    context: context,
                    builder: (ctx) => Directionality(
                      textDirection: TextDirection.rtl,
                      child: AlertDialog(
                        backgroundColor: colors.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        title: Text(
                          'حذف این آزمون؟',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                          ),
                        ),
                        content: Text(
                          '${_lessonName(r)}\n${_topicName(r)}',
                          style: TextStyle(
                            color: colors.textSecondary,
                            height: 1.6,
                            fontSize: 13,
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(ctx, false),
                            child: Text(
                              'لغو',
                              style: TextStyle(
                                color: colors.textTertiary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () =>
                                Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _wrong,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'حذف',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ) ??
                  false;
            },
            onDismissed: (_) => _deleteOne(r),
            child: _buildExamCard(colors, r),
          ),
        ));
      }
    });

    return widgets;
  }

  // ==========================================================
  //       کارت آزمون
  // ==========================================================
    Widget _buildExamCard(AppColors colors, QuizResult r) {
    final pct = r.percentageInt;
    final Color pctColor = pct >= 70
        ? _correct
        : pct >= 40
            ? _amber
            : _wrong;

    final lessonName = _lessonName(r);
    final topicName = _topicName(r);
    final isQuick = r.lessonKey == null;
    final lessonColor = isQuick ? _amber : colors.gradientStart;

    return GestureDetector(
      onTap: () => _openResult(r),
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
            // ─── حلقه‌ی درصد ───
            SizedBox(
              width: 54,
              height: 54,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    tween: Tween(begin: 0, end: pct / 100),
                    builder: (context, value, _) {
                      return SizedBox(
                        width: 54,
                        height: 54,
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
            const SizedBox(width: 12),

            // ─── محتوا ───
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
                  const SizedBox(height: 6),

                  // ردیف ۲: پودمان (هم‌تراز با متن درس)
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
                  const SizedBox(height: 10),

                  // ردیف ۳: چیپ‌ها + زمان با آیکون ساعت
                  Row(
                    children: [
                      _statChip(
                        icon: Icons.check_rounded,
                        value: '${r.correctCount}',
                        color: _correct,
                      ),
                      const SizedBox(width: 5),
                      _statChip(
                        icon: Icons.close_rounded,
                        value: '${r.wrongCount}',
                        color: _wrong,
                      ),
                      if (r.unansweredCount > 0) ...[
                        const SizedBox(width: 5),
                        _statChip(
                          icon: Icons.remove_rounded,
                          value: '${r.unansweredCount}',
                          color: colors.textTertiary,
                        ),
                      ],
                      const Spacer(),
                      Icon(
                        Icons.access_time_rounded,
                        size: 11,
                        color: colors.textTertiary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        _timeAgo(r.date),
                        style: TextStyle(
                          fontSize: 10,
                          color: colors.textTertiary,
                          fontWeight: FontWeight.w600,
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
    );
  }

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

  // ==========================================================
  //                دکمه‌ی پاک کردن همه
  // ==========================================================
  Widget _buildClearButton() {
    return Center(
      child: GestureDetector(
        onTap: _clearAll,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: _wrong.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.delete_outline_rounded,
                size: 14,
                color: _wrong,
              ),
              const SizedBox(width: 6),
              Text(
                'پاک کردن همه‌ی تاریخچه',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _wrong,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //                    Empty
  // ==========================================================
  Widget _buildEmpty(AppColors colors) {
    return SafeArea(
      child: Column(
        children: [
          _buildHeader(colors),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _amber.withOpacity(0.08),
                      ),
                      child: const Icon(
                        Icons.bar_chart_rounded,
                        size: 48,
                        color: _amber,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'هنوز آزمونی ندادی',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'اولین آزمونت رو بده تا اینجا\nآمار و پیشرفتت رو ببینی',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.textTertiary,
                        height: 1.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}د پیش';
    if (diff.inHours < 24) return '${diff.inHours}س پیش';
    if (diff.inDays < 30) return '${diff.inDays}ر پیش';
    return '${(diff.inDays / 30).floor()}م پیش';
  }

  // ==========================================================
  //       تفکیک ۴ دسته
  // ==========================================================
  Widget _buildCategoryBreakdown(AppColors colors) {
    final categories = [
      _CatData('technical', 'تخصصی', Icons.terminal_rounded,
          const Color(0xFF3B82F6)),
      _CatData('foundation', 'پایه', Icons.functions_rounded,
          const Color(0xFFA855F7)),
      _CatData('general', 'عمومی', Icons.menu_book_rounded,
          const Color(0xFFF59E0B)),
      _CatData('non_technical', 'غیرفنی', Icons.handshake_rounded,
          const Color(0xFF10B981)),
    ];

    for (final cat in categories) {
      final list = _results.where((r) {
        if (r.lessonKey == null) return false;
        return _lessonCategories[r.lessonKey] == cat.key;
      }).toList();

      cat.count = list.length;
      if (list.isNotEmpty) {
        cat.avg = list
                .map((r) => r.percentage)
                .reduce((a, b) => a + b) /
            list.length;
      }
    }

    final isAll = _filterCategory == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 4, bottom: 10),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 12,
                decoration: BoxDecoration(
                  color: colors.gradientStart,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'تفکیک دسته‌بندی',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _filterCategory = null),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isAll
                        ? colors.gradientStart
                        : colors.cardBackground,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: isAll
                          ? colors.gradientStart
                          : colors.border.withOpacity(0.5),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'همه',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isAll
                          ? Colors.white
                          : colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: categories.asMap().entries.map((e) {
              final isLast = e.key == categories.length - 1;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: isLast ? 0 : 8),
                  child: _categoryMiniCard(colors, e.value),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _categoryMiniCard(AppColors colors, _CatData cat) {
    final hasData = cat.count > 0;
    final avg = cat.avg;
    final isSelected = _filterCategory == cat.key;

    final pctColor = !hasData
        ? colors.textTertiary
        : avg >= 70
            ? _correct
            : avg >= 40
                ? _amber
                : _wrong;

    return GestureDetector(
      onTap: hasData
          ? () {
              setState(() {
                _filterCategory = isSelected ? null : cat.key;
              });
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? cat.color.withOpacity(0.08)
              : colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: !hasData
                ? colors.border.withOpacity(0.4)
                : isSelected
                    ? cat.color
                    : cat.color.withOpacity(0.3),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: hasData
                    ? cat.color.withOpacity(0.12)
                    : colors.divider.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                cat.icon,
                size: 17,
                color: hasData ? cat.color : colors.textTertiary,
              ),
            ),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                hasData ? '${avg.round()}%' : '—',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: pctColor,
                  letterSpacing: -0.6,
                  height: 1,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              cat.title,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? cat.color : colors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hasData ? '${cat.count} آزمون' : 'بدون آزمون',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: colors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _filterLabel() {
    switch (_filterCategory) {
      case 'technical':
        return 'تخصصی';
      case 'foundation':
        return 'پایه';
      case 'general':
        return 'عمومی';
      case 'non_technical':
        return 'غیرفنی';
      default:
        return 'همه';
    }
  }

  Color _filterColor() {
    switch (_filterCategory) {
      case 'technical':
        return const Color(0xFF3B82F6);
      case 'foundation':
        return const Color(0xFFA855F7);
      case 'general':
        return const Color(0xFFF59E0B);
      case 'non_technical':
        return const Color(0xFF10B981);
      default:
        return const Color(0xFF0F172A);
    }
  }
}

class _CatData {
  final String key;
  final String title;
  final IconData icon;
  final Color color;

  int count = 0;
  double avg = 0;

  _CatData(this.key, this.title, this.icon, this.color);
}