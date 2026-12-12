import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app_colors.dart';
import '../../app_theme.dart';
import '../models/quiz_exam.dart';
import '../models/exam_attempt.dart';
import '../models/exam_progress.dart';
import '../services/quiz_exam_db.dart';
import '../services/quiz_db_service.dart';
import 'quiz_taking_screen.dart';

class ExamListScreen extends StatefulWidget {
  final String lessonKey;
  final int topicNumber;
  final String topicTitle;
  final String tableName;
  final int totalQuestions;

  const ExamListScreen({
    super.key,
    required this.lessonKey,
    required this.topicNumber,
    required this.topicTitle,
    required this.tableName,
    required this.totalQuestions,
  });

  @override
  State<ExamListScreen> createState() => _ExamListScreenState();
}

class _ExamListScreenState extends State<ExamListScreen> {
  bool _loading = true;
  List<QuizExam> _exams = [];
  Map<int, ExamAttempt?> _lastAttempts = {};
  Map<int, ExamProgress?> _progress = {};
  Map<String, int> _stats = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = QuizExamDb.instance;

    // ۱. لود سوالات پودمان
    final questions = await QuizDbService.instance.getTopicQuestions(
      table: widget.tableName,
      lessonKey: widget.lessonKey,
      topicNumber: widget.topicNumber,
    );

    // ۲. ساخت آزمون‌های عادی (فقط بار اول)
    await db.ensureExamsCreated(
      lessonKey: widget.lessonKey,
      topicNumber: widget.topicNumber,
      tableName: widget.tableName,
      allQuestions: questions,
    );

    // ۳. ساخت/بروزرسانی آزمون مرور
    await db.rebuildReviewExamIfNeeded(
      lessonKey: widget.lessonKey,
      topicNumber: widget.topicNumber,
      tableName: widget.tableName,
    );

    // ۴. لود آزمون‌ها
    final exams = await db.getExams(
      lessonKey: widget.lessonKey,
      topicNumber: widget.topicNumber,
    );

    // ۵. آخرین تلاش‌ها
    final attempts = <int, ExamAttempt?>{};
    final progresses = <int, ExamProgress?>{};
    for (final exam in exams) {
      attempts[exam.id] = await db.getLastAttempt(exam.id);
      progresses[exam.id] = await db.getProgress(exam.id);
    }

    // ۶. آمار
    final stats = await db.getStats(
      lessonKey: widget.lessonKey,
      topicNumber: widget.topicNumber,
      totalQuestions: widget.totalQuestions,
    );

    if (!mounted) return;
    setState(() {
      _exams = exams;
      _lastAttempts = attempts;
      _progress = progresses;
      _stats = stats;
      _loading = false;
    });
  }

  Future<void> _startExam(QuizExam exam, {bool restart = false}) async {
    HapticFeedback.mediumImpact();

    if (restart) {
      final ok = await _confirmRestart();
      if (ok != true) return;
      await QuizExamDb.instance.clearProgress(exam.id);
    }

    final ids = await QuizExamDb.instance.getExamQuestionIds(exam.id);
    final tableName =
        await QuizExamDb.instance.getExamTableName(exam.id);

    final questions = await QuizDbService.instance.getQuestionsByIds(
      tableName,
      ids,
    );

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizTakingScreen(
          questions: questions,
          mode: 'exam',
          lessonKey: widget.lessonKey,
          topicNumber: widget.topicNumber,
          examId: exam.id,
          examTableName: tableName,
          examTitle: exam.displayName,
        ),
      ),
    );
    _load();
  }

  Future<bool?> _confirmRestart() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'شروع مجدد؟',
            style: TextStyle(color: context.colors.textPrimary),
          ),
          content: Text(
            'پیشرفت این آزمون پاک می‌شه و از اول شروع می‌شه.',
            style: TextStyle(color: context.colors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('لغو',
                  style: TextStyle(color: context.colors.textTertiary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('شروع مجدد',
                  style: TextStyle(color: Color(0xFFEF4444))),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(colors),
              if (_loading)
                Expanded(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: colors.gradientStart,
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                    children: [
                      _buildStatsCard(colors),
                      const SizedBox(height: 24),
                      ..._exams
                          .where((e) => !e.isReview)
                          .map(
                            (e) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 12),
                              child: _buildExamCard(colors, e),
                            ),
                          ),
                      if (_exams.any((e) => e.isReview)) ...[
                        const SizedBox(height: 12),
                                                _buildSectionTitle(
                            colors, 'آزمون از غلط‌ها و نزده‌ها'),
                        const SizedBox(height: 8),
                        ..._exams
                            .where((e) => e.isReview)
                            .map(
                              (e) => Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 12),
                                child: _buildExamCard(colors, e),
                              ),
                            ),
                      ],
                      const SizedBox(height: 20),
                      _buildResetButton(colors),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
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
                  widget.topicTitle,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                    letterSpacing: -0.3,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${widget.totalQuestions} سوال • ${_exams.where((e) => !e.isReview).length} آزمون',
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

  Widget _buildSectionTitle(AppColors colors, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: colors.textPrimary,
      ),
    );
  }

  Widget _buildStatsCard(AppColors colors) {
    final total = _stats['total'] ?? 0;
    final seen = _stats['seen'] ?? 0;
    final correct = _stats['correct'] ?? 0;
    final review = _stats['review'] ?? 0;
    final progress = total > 0 ? seen / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.gradientStart.withOpacity(0.2),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded,
                  size: 16, color: colors.gradientStart),
              const SizedBox(width: 6),
              Text(
                'پیشرفت',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}٪',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: colors.gradientStart,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: colors.divider,
              valueColor: AlwaysStoppedAnimation(colors.gradientStart),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _miniStat(
                colors: colors,
                icon: Icons.check_circle_rounded,
                color: const Color(0xFF10B981),
                value: '$correct',
                label: 'درست',
              ),
              const SizedBox(width: 16),
              _miniStat(
                colors: colors,
                icon: Icons.error_rounded,
                color: const Color(0xFFF59E0B),
                value: '$review',
                label: 'در مرور',
              ),
              const Spacer(),
              Text(
                '$seen / $total',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat({
    required AppColors colors,
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          '$value $label',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }

     Widget _buildExamCard(AppColors colors, QuizExam exam) {
    final attempt = _lastAttempts[exam.id];
    final progress = _progress[exam.id];

    Color accent;
    Color buttonColor;
    String statusText;
    String actionText;
    bool showRestart = false;

    if (progress != null) {
      accent = const Color(0xFFF59E0B);
      buttonColor = const Color(0xFFF59E0B);
      statusText =
          'در حال انجام — سوال ${progress.currentIndex + 1} از ${exam.totalQuestions}';
      actionText = 'ادامه';
      showRestart = true;
    } else if (attempt != null) {
      final pct = attempt.percentageInt;
      // 🟢 همه چیز سبز
      accent = const Color(0xFF10B981);
      buttonColor = const Color(0xFF10B981);
      statusText = '$pct٪';                    // فقط درصد
      actionText = 'تکرار آزمون';              // 🟢 متن دکمه
    } else {
      accent = colors.gradientStart;
      buttonColor = colors.gradientStart;
      statusText = 'آماده';
      actionText = 'شروع';
    }

      return GestureDetector(
        onTap: () => _startExam(
          exam,
          restart: showRestart && attempt != null,
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: accent.withOpacity(0.3),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
                        Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: exam.isReview
                    ? Icon(
                        Icons.refresh_rounded,
                        size: 24,
                        color: accent,
                      )
                    : const Text(
                        '📝',
                        style: TextStyle(fontSize: 22),
                      ),
              ),
            ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam.displayName,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${exam.totalQuestions} سوال',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: colors.textTertiary,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: buttonColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                actionText,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResetButton(AppColors colors) {
    return Center(
      child: TextButton.icon(
        onPressed: () => _confirmReset(colors),
        icon: Icon(Icons.refresh_rounded,
            size: 16, color: colors.textTertiary),
        label: Text(
          'ریست کامل این پودمان',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: colors.textTertiary,
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(AppColors colors) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'ریست پودمان؟',
            style: TextStyle(color: colors.textPrimary),
          ),
          content: Text(
            'همه‌ی پیشرفت این پودمان پاک می‌شه.',
            style: TextStyle(color: colors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('لغو',
                  style: TextStyle(color: colors.textTertiary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ریست',
                  style: TextStyle(color: Color(0xFFEF4444))),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    await QuizExamDb.instance.resetTopic(
      lessonKey: widget.lessonKey,
      topicNumber: widget.topicNumber,
    );
    _load();
  }
}