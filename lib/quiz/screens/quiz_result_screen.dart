import 'package:flutter/material.dart';

import '../../app_colors.dart';
import '../../app_theme.dart';
import '../models/quiz_question_lite.dart';
import '../models/quiz_result.dart';
import '../services/quiz_db_service.dart';
import '../widgets/code_aware_text.dart';
import '../widgets/confetti_overlay.dart';

class QuizResultScreen extends StatefulWidget {
  final QuizResult result;
  final List<QuizQuestionLite>? questions;
  final Map<int, int>? userAnswers;

  const QuizResultScreen({
    super.key,
    required this.result,
    this.questions,
    this.userAnswers,
  });

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  static const Color _correct = Color(0xFF10B981);
  static const Color _wrong = Color(0xFFEF4444);
  static const Color _amber = Color(0xFFF59E0B);

  int _filter = 0;

  List<QuizQuestionLite>? _questions;
  Map<int, int>? _userAnswers;
  bool _loadingQuestions = false;

  @override
  void initState() {
    super.initState();
    _questions = widget.questions;
    _userAnswers = widget.userAnswers;
    _maybeLoadQuestionsFromDb();
  }

  Future<void> _maybeLoadQuestionsFromDb() async {
    if (_questions != null && _questions!.isNotEmpty) return;

    final ids = widget.result.questionIds;
    if (ids.isEmpty) return;

    setState(() => _loadingQuestions = true);

    try {
      final db = QuizDbService.instance;
      final all = <QuizQuestionLite>[];

      for (final table in [
        QuizDbService.tableTechnical,
        QuizDbService.tableFoundation,
        QuizDbService.tableGeneral,
        QuizDbService.tableNonTechnical,
      ]) {
        try {
          final qs = await db.getQuestionsByIds(table, ids);
          if (qs.isNotEmpty) all.addAll(qs);
        } catch (_) {}
      }

      final ordered = <QuizQuestionLite>[];
      for (final id in ids) {
        for (final q in all) {
          if (q.id == id) {
            ordered.add(q);
            break;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _questions = ordered;
        _userAnswers = const {};
        _loadingQuestions = false;
      });
    } catch (e) {
      debugPrint('❌ Load questions error: $e');
      if (!mounted) return;
      setState(() => _loadingQuestions = false);
    }
  }

  bool get _hasDetails =>
      _questions != null &&
      _questions!.isNotEmpty &&
      _userAnswers != null;

  // ═══════════════════════════════════════════════════════════
  //  محاسبات کمکی
  // ═══════════════════════════════════════════════════════════
  int get _pct => widget.result.percentageInt;

  bool get _showConfetti => _pct >= 85 && !_loadingQuestions;

  Color get _heroColor {
    if (_pct >= 70) return _correct;
    if (_pct >= 30) return _amber;
    return _wrong;
  }

  String get _heroMessage {
    if (_pct >= 80) return 'فوق‌العاده بود!';
    if (_pct >= 70) return 'نزدیک به عالی';
    if (_pct >= 50) return 'خوب بود، ادامه بده';
    if (_pct >= 30) return 'بد نبود، تلاش کن';
    if (_pct >= 0) return 'نیاز به تمرین بیشتر';
    return 'نمره‌ی منفی گرفتی';
  }
  String get _heroEmoji {
    if (_pct >= 80) return '🏆';
    if (_pct >= 70) return '🌟';
    if (_pct >= 50) return '👏';
    if (_pct >= 30) return '💪';
    if (_pct >= 0) return '📚';
    return '😬';
  }

  int get _correctPct {
    final t = widget.result.totalQuestions;
    return t == 0 ? 0 : ((widget.result.correctCount / t) * 100).round();
  }

  int get _wrongPct {
    final t = widget.result.totalQuestions;
    return t == 0 ? 0 : ((widget.result.wrongCount / t) * 100).round();
  }

  int get _unansweredPct {
    final t = widget.result.totalQuestions;
    return t == 0 ? 0 : ((widget.result.unansweredCount / t) * 100).round();
  }

  double get _avgSecondsPerQuestion {
    final t = widget.result.totalQuestions;
    if (t == 0) return 0;
    return widget.result.durationSeconds / t;
  }

  int get _accuracyPct {
    final answered = widget.result.correctCount + widget.result.wrongCount;
    if (answered == 0) return 0;
    return ((widget.result.correctCount / answered) * 100).round();
  }

  // ═══════════════════════════════════════════════════════════
  //  Build
  // ═══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ConfettiOverlay(
        show: _showConfetti,
        child: Scaffold(
          backgroundColor: colors.background,
          body: SafeArea(
            child: Column(
              children: [
                _buildAppBar(colors),
                Expanded(
                  child: _loadingQuestions
                      ? Center(
                          child: CircularProgressIndicator(
                            color: colors.gradientStart,
                          ),
                        )
                      : SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding:
                              const EdgeInsets.fromLTRB(20, 8, 20, 30),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeroCard(colors),
                              const SizedBox(height: 16),
                              _buildProgressBars(colors),
                              const SizedBox(height: 12),
                              _buildInfoGrid(colors),
                              if (_hasDetails) ...[
                                const SizedBox(height: 28),
                                _buildQuestionsSection(colors),
                              ] else ...[
                                const SizedBox(height: 24),
                                _buildWrongIdsFallback(colors),
                              ],
                              const SizedBox(height: 28),
                              _buildBackButton(context, colors),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  AppBar با Context
  // ═══════════════════════════════════════════════════════════
  Widget _buildAppBar(AppColors colors) {
    final title = widget.result.examTitle ?? 'کارنامه';

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _getLessonTitle(),
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getLessonTitle() {
    if (_questions != null && _questions!.isNotEmpty) {
      return _questions!.first.lessonTitle;
    }
    return 'کارنامه‌ی آزمون';
  }

  // ═══════════════════════════════════════════════════════════
  //  Hero Card
  // ═══════════════════════════════════════════════════════════
  Widget _buildHeroCard(AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _heroColor.withOpacity(0.08),
            _heroColor.withOpacity(0.02),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _heroColor.withOpacity(0.2),
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          // دایره‌ی درصد
          SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 140,
                  height: 140,
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(
                      begin: 0,
                      end: (_pct / 100).clamp(0.0, 1.0),
                    ),
                    builder: (context, value, _) {
                      return CustomPaint(
                        painter: _ProgressRingPainter(
                          progress: value,
                          color: _heroColor,
                          trackColor: colors.divider,
                          strokeWidth: 10,
                        ),
                      );
                    },
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$_pct%',
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        color: _heroColor,
                        letterSpacing: -2.5,
                        height: 1,
                        fontFamily: 'Roboto',
                        fontFeatures: const [
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'با نمره منفی',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_heroEmoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                _heroMessage,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),
          Text(
            '${widget.result.correctCount} از ${widget.result.totalQuestions} سوال رو درست زدی',
            style: TextStyle(
              fontSize: 12.5,
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
              fontFamily: 'Roboto',
            ),
          ),

          const SizedBox(height: 18),

          // متادیتا
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _metaItem(
                  colors: colors,
                  icon: Icons.timer_outlined,
                  value: widget.result.formattedDuration,
                ),
                _metaDivider(colors),
                _metaItem(
                  colors: colors,
                  icon: Icons.calendar_today_outlined,
                  value: _formatDate(widget.result.date),
                ),
                _metaDivider(colors),
                _metaItem(
                  colors: colors,
                  icon: Icons.help_outline_rounded,
                  value: '${widget.result.totalQuestions} سوال',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaItem({
    required AppColors colors,
    required IconData icon,
    required String value,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colors.textTertiary),
        const SizedBox(width: 5),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: colors.textSecondary,
            fontFamily: 'Roboto',
            letterSpacing: 0.2,
            fontFeatures: const [
              FontFeature.tabularFigures(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metaDivider(AppColors colors) {
    return Container(
      width: 1,
      height: 16,
      color: colors.divider,
    );
  }

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inDays == 0) return 'امروز';
    if (diff.inDays == 1) return 'دیروز';
    if (diff.inDays < 7) return '${diff.inDays} روز پیش';
    return '${d.year}/${d.month}/${d.day}';
  }

  // ═══════════════════════════════════════════════════════════
  //  Progress Bars
  // ═══════════════════════════════════════════════════════════
  Widget _buildProgressBars(AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.border.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'توزیع پاسخ‌ها',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _progressRow(
            colors: colors,
            icon: Icons.check_circle_rounded,
            label: 'درست',
            count: widget.result.correctCount,
            percent: _correctPct,
            color: _correct,
          ),
          const SizedBox(height: 10),
          _progressRow(
            colors: colors,
            icon: Icons.cancel_rounded,
            label: 'غلط',
            count: widget.result.wrongCount,
            percent: _wrongPct,
            color: _wrong,
          ),
          const SizedBox(height: 10),
          _progressRow(
            colors: colors,
            icon: Icons.remove_circle_outline_rounded,
            label: 'بی‌پاسخ',
            count: widget.result.unansweredCount,
            percent: _unansweredPct,
            color: colors.textTertiary,
          ),
        ],
      ),
    );
  }

  Widget _progressRow({
    required AppColors colors,
    required IconData icon,
    required String label,
    required int count,
    required int percent,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: color,
                fontFamily: 'Roboto',
                letterSpacing: -0.3,
                fontFeatures: const [
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
            const Spacer(),
            Text(
              '$percent%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: colors.textTertiary,
                fontFamily: 'Roboto',
                fontFeatures: const [
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0, end: percent / 100),
            builder: (context, value, _) {
              return LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: colors.divider.withOpacity(0.4),
                valueColor: AlwaysStoppedAnimation(color),
              );
            },
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  Info Grid
  // ═══════════════════════════════════════════════════════════
  Widget _buildInfoGrid(AppColors colors) {
    return Row(
      children: [
        Expanded(
          child: _infoCard(
            colors: colors,
            icon: Icons.calculate_rounded,
            iconColor: _amber,
            label: 'نمره خام',
            value: widget.result.formattedRawScore,
            subtitle: 'با نمره منفی',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _infoCard(
            colors: colors,
            icon: Icons.timer_outlined,
            iconColor: colors.gradientStart,
            label: 'میانگین هر سوال',
            value: '${_avgSecondsPerQuestion.toStringAsFixed(1)}s',
            subtitle: 'ثانیه',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _infoCard(
            colors: colors,
            icon: Icons.my_location_rounded,
            iconColor: _correct,
            label: 'دقت',
            value: '$_accuracyPct%',
            subtitle: 'از پاسخ‌داده‌ها',
          ),
        ),
      ],
    );
  }

  Widget _infoCard({
    required AppColors colors,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.border.withOpacity(0.4),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 14, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: colors.textTertiary,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: colors.textPrimary,
                letterSpacing: -0.5,
                fontFamily: 'Roboto',
                fontFeatures: const [
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              color: colors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  Questions Section
  // ═══════════════════════════════════════════════════════════
  Widget _buildQuestionsSection(AppColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 4, bottom: 12),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 14,
                decoration: BoxDecoration(
                  color: colors.gradientStart,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'مرور سوالات',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
        _buildFilterRow(colors),
        const SizedBox(height: 14),
        ..._buildQuestionList(colors),
      ],
    );
  }

  Widget _buildFilterRow(AppColors colors) {
    final labels = ['همه', 'درست', 'غلط', 'بی‌پاسخ'];
    final counts = [
      _questions!.length,
      widget.result.correctCount,
      widget.result.wrongCount,
      widget.result.unansweredCount,
    ];

    return Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: List.generate(4, (i) {
            final isActive = _filter == i;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _filter = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? colors.gradientStart
                        : colors.cardBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive
                          ? colors.gradientStart
                          : colors.border.withOpacity(0.6),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: isActive
                              ? Colors.white
                              : colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.white.withOpacity(0.25)
                              : colors.divider,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${counts[i]}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: isActive
                                ? Colors.white
                                : colors.textTertiary,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  List<Widget> _buildQuestionList(AppColors colors) {
    final questions = _questions!;
    final userAnswers = _userAnswers!;
    final widgets = <Widget>[];

    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      final userAns = userAnswers[i];
      final isCorrect = userAns != null && q.isCorrect(userAns);
      final isUnanswered = userAns == null;

      if (_filter == 1 && !isCorrect) continue;
      if (_filter == 2 && (isCorrect || isUnanswered)) continue;
      if (_filter == 3 && !isUnanswered) continue;

      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _buildQuestionReview(
          colors,
          q,
          i + 1,
          userAns,
          isCorrect,
          isUnanswered,
        ),
      ));
    }

    if (widgets.isEmpty) {
      widgets.add(Container(
        padding: const EdgeInsets.symmetric(vertical: 40),
        alignment: Alignment.center,
        child: Text(
          'سوالی توی این فیلتر نیست',
          style: TextStyle(
            fontSize: 13,
            color: colors.textTertiary,
          ),
        ),
      ));
    }

    return widgets;
  }

  Widget _buildQuestionReview(
    AppColors colors,
    QuizQuestionLite q,
    int number,
    int? userAns,
    bool isCorrect,
    bool isUnanswered,
  ) {
    final statusColor = isUnanswered
        ? colors.textTertiary
        : isCorrect
            ? _correct
            : _wrong;
    final statusIcon = isUnanswered
        ? Icons.remove_rounded
        : isCorrect
            ? Icons.check_rounded
            : Icons.close_rounded;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: statusColor.withOpacity(0.25),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 12, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          '$number',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: statusColor,
                            fontFamily: 'Roboto',
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  q.lessonTitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: CodeAwareText(
              raw: q.question,
              lessonKey: q.lessonKey,
              baseStyle: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
                height: 1.7,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              children: List.generate(q.options.length, (i) {
                final isUserChoice = userAns == i;
                final isRightAnswer = q.isCorrect(i);

                Color bg = Colors.transparent;
                Color border = colors.border.withOpacity(0.4);
                Color textColor = colors.textSecondary;
                double borderWidth = 1;
                IconData? trailing;

                if (isRightAnswer) {
                  bg = _correct.withOpacity(0.08);
                  border = _correct;
                  textColor = colors.textPrimary;
                  borderWidth = 1.4;
                  trailing = Icons.check_circle_rounded;
                } else if (isUserChoice && !isCorrect) {
                  bg = _wrong.withOpacity(0.08);
                  border = _wrong;
                  textColor = colors.textPrimary;
                  borderWidth = 1.4;
                  trailing = Icons.cancel_rounded;
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: border,
                        width: borderWidth,
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '${i + 1})',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isRightAnswer
                                  ? _correct
                                  : isUserChoice && !isCorrect
                                      ? _wrong
                                      : colors.textTertiary,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ),
                        Expanded(
                          child: CodeAwareText(
                            raw: q.options[i],
                            lessonKey: q.lessonKey,
                            baseStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                              height: 1.5,
                            ),
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: 6),
                          Icon(
                            trailing,
                            size: 18,
                            color: isRightAnswer ? _correct : _wrong,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          if (q.hasAnswer)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _amber.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _amber.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_rounded,
                        size: 13,
                        color: _amber,
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'توضیح',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: _amber,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: CodeAwareText(
                      raw: q.answerText!,
                      lessonKey: q.lessonKey,
                      baseStyle: TextStyle(
                        fontSize: 13.5,
                        color: colors.textSecondary,
                        height: 1.95,
                      ),
                      mathFontSize: 14,
                      scrollable: true,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  Fallback
  // ═══════════════════════════════════════════════════════════
  Widget _buildWrongIdsFallback(AppColors colors) {
    if (widget.result.wrongQuestionIds.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _correct.withOpacity(0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _correct.withOpacity(0.3), width: 1.2),
        ),
        child: Column(
          children: [
            const Icon(Icons.emoji_events_rounded,
                color: _correct, size: 36),
            const SizedBox(height: 8),
            Text(
              'همه رو درست زدی! 🎉',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.border.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.result.wrongQuestionIds.length} سوال غلط',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
              fontFamily: 'Roboto',
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  Back Button
  // ═══════════════════════════════════════════════════════════
  Widget _buildBackButton(BuildContext context, AppColors colors) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [colors.gradientStart, colors.gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.gradientStart.withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          child: const Text(
            'برگشت',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  Custom Painter — دایره‌ی پیشرفت با گرادیان
// ═══════════════════════════════════════════════════════════
class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  _ProgressRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width - strokeWidth) / 2;

    // حلقه‌ی پس‌زمینه
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor.withOpacity(0.3)
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    // حلقه‌ی پیشرفت با گرادیان
    final rect = Rect.fromCircle(center: center, radius: radius);
    final shader = SweepGradient(
      startAngle: -3.14159 / 2,
      endAngle: 3 * 3.14159 / 2,
      colors: [color.withOpacity(0.7), color],
    ).createShader(rect);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = shader;

    canvas.drawArc(
      rect,
      -3.14159 / 2,
      2 * 3.14159 * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}