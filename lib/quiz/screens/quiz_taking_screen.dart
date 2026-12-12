import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../app_colors.dart';
import '../../app_theme.dart';
import '../models/quiz_question_lite.dart';
import '../models/quiz_session.dart';
import '../services/quiz_history_service.dart';
import 'quiz_result_screen.dart';
import '../services/quiz_db_service.dart';
import '../services/quiz_exam_db.dart';
import '../widgets/code_aware_text.dart';

// ⚡ اطلاعات Fikaro
const String _fikaroSlug = 'fanni-yar';
const String _fikaroKey = 'key';

class QuizTakingScreen extends StatefulWidget {
  final List<QuizQuestionLite> questions;
  final String mode;
  final String? lessonKey;
  final int? topicNumber;
  final int? examId;
  final String? examTableName;
  final String? examTitle;

  const QuizTakingScreen({
    super.key,
    required this.questions,
    required this.mode,
    this.lessonKey,
    this.topicNumber,
    this.examId,
    this.examTableName,
    this.examTitle,
  });

  @override
  State<QuizTakingScreen> createState() => _QuizTakingScreenState();
}

class _QuizTakingScreenState extends State<QuizTakingScreen> {
  late QuizSession _session;
  bool _finishing = false;

  Timer? _timer;
  int _elapsedSeconds = 0;

  static const Color _correct = Color(0xFF10B981);
  static const Color _wrong = Color(0xFFEF4444);
  static const Color _warn = Color(0xFFF59E0B);

  static const List<String> _letters = ['A', 'B', 'C', 'D'];

  @override
  void initState() {
    super.initState();
    _session = QuizSession(
      questions: widget.questions,
      mode: widget.mode,
      lessonKey: widget.lessonKey,
      topicNumber: widget.topicNumber,
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
    _restoreProgress();
  }

  /// 🆕 بازیابی پیشرفت ذخیره‌شده
  Future<void> _restoreProgress() async {
    if (widget.examId == null) return;
    final progress =
        await QuizExamDb.instance.getProgress(widget.examId!);
    if (progress == null || !mounted) return;
    setState(() {
      _session.goTo(progress.currentIndex);
      progress.userAnswers.forEach((idx, ans) {
        _session.answerAt(idx, ans);
      });
      _elapsedSeconds = progress.elapsedSeconds;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ==========================================================
  //                      جواب دادن
  // ==========================================================
  void _select(int index) {
    HapticFeedback.selectionClick();
    setState(() => _session.answer(index));
    _saveProgress();
  }

  /// 🆕 ذخیره‌ی پیشرفت (فقط برای آزمون‌های ExamDb)
  void _saveProgress() {
    if (widget.examId == null) return;
    QuizExamDb.instance.saveProgress(
      examId: widget.examId!,
      currentIndex: _session.currentIndex,
      userAnswers: _session.answers,
      elapsedSeconds: _elapsedSeconds,
    );
  }

  Future<void> _next() async {
    if (_finishing) return;
    if (_session.isLast) {
      await _finish();
    } else {
      setState(() => _session.next());
      _saveProgress();
    }
  }

  Future<void> _finish() async {
    setState(() => _finishing = true);
    _timer?.cancel();
    try {
      // 🆕 اگه Exam است، در ExamDb ثبت کن
      if (widget.examId != null &&
          widget.lessonKey != null &&
          widget.topicNumber != null &&
          widget.examTableName != null) {
        await QuizExamDb.instance.completeExam(
          examId: widget.examId!,
          lessonKey: widget.lessonKey!,
          topicNumber: widget.topicNumber!,
          tableName: widget.examTableName!,
          questions: widget.questions,
          userAnswers: _session.answers,
          durationSeconds: _elapsedSeconds,
        );
      }

      String? tableName;
      if (widget.lessonKey != null) {
        tableName = await QuizDbService.instance
            .getTableForLesson(widget.lessonKey!);
      }

      var result = _session.buildResult(tableName: tableName);

      // 🆕 اضافه کردن examTitle به نتیجه
      if (widget.examTitle != null) {
        result = result.copyWith(examTitle: widget.examTitle);
      }

      await QuizHistoryService.save(result);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => QuizResultScreen(
            result: result,
            questions: widget.questions,
            userAnswers: _session.answers,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ Finish error: $e');
      if (!mounted) return;
      setState(() => _finishing = false);
    }
  }

  Future<bool> _confirmExit() async {
    if (_session.answeredCount == 0) return true;
    final colors = context.colors;
    final isExam = widget.examId != null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'خروج از آزمون؟',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          content: Text(
            isExam
                ? 'پیشرفت این آزمون ذخیره می‌شه و می‌تونی بعداً ادامه بدی.'
                : 'پیشرفت این آزمون ذخیره نمی‌شه.',
            style: TextStyle(color: colors.textSecondary, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'ادامه بدم',
                style: TextStyle(
                  color: colors.gradientStart,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'خروج',
                style: TextStyle(
                  color: _wrong,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (ok == true && isExam) {
      _saveProgress();
    }

    return ok ?? false;
  }

  // ==========================================================
  //                    گزارش سوال (Fikaro)
  // ==========================================================
  Future<void> _openReportSheet() async {
    final colors = context.colors;

    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _wrong.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.flag_rounded,
                      color: _wrong,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'گزارش مشکل',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'مشکل این سوال چیه؟',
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
              const SizedBox(height: 20),
              _reportTile(ctx, 'پاسخ صحیح اشتباه است',
                  Icons.cancel_rounded, _wrong),
              _reportTile(ctx, 'توضیح اشتباه یا ناقص است',
                  Icons.lightbulb_rounded, _warn),
              _reportTile(ctx, 'صورت سوال نامفهوم است',
                  Icons.help_rounded, colors.gradientStart),
              _reportTile(ctx, 'گزینه‌ها اشتباه هستند',
                  Icons.list_rounded, _correct),
              _reportTile(ctx, 'خارج از کتاب است',
                  Icons.book_outlined, const Color(0xFF8B5CF6)),
              _reportTile(ctx, 'سوال تکراری است',
                  Icons.copy_rounded, colors.textSecondary),
              _reportTile(ctx, 'مشکل دیگر',
                  Icons.more_horiz_rounded, colors.textTertiary),
            ],
          ),
        ),
      ),
    );

    if (reason == null) return;
    await _sendReport(reason);
  }

  Widget _reportTile(
    BuildContext ctx,
    String label,
    IconData icon,
    Color color,
  ) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => Navigator.pop(ctx, label),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colors.border.withOpacity(0.5),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 13,
                color: colors.iconInactive,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendReport(String reason) async {
    final q = _session.currentQuestion;

    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('quiz_reports') ?? [];
      list.add(jsonEncode({
        'question_id': q.id,
        'reason': reason,
        'date': DateTime.now().toIso8601String(),
      }));
      await prefs.setStringList('quiz_reports', list);
    } catch (e) {
      debugPrint('❌ Local save error: $e');
    }

    try {
      final response = await http.post(
        Uri.parse('https://api.fikaro.ir/$_fikaroSlug/v1/reports'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_fikaroKey',
        },
        body: jsonEncode({
          'question_id': q.id,
          'lesson_title': q.lessonTitle,
          'lesson_key': q.lessonKey,
          'topic_number': q.topicNumber,
          'question_text': q.question,
          'option_1': q.option1,
          'option_2': q.option2,
          'option_3': q.option3,
          'option_4': q.option4,
          'correct_index': q.correctIndex,
          'user_answer': _session.currentAnswer ?? -1,
          'report_reason': reason,
          'report_date': DateTime.now().toIso8601String(),
        }),
      ).timeout(const Duration(seconds: 15));

      // 🆕 لاگ جدید
      debugPrint('📡 Status: ${response.statusCode}');
      debugPrint('📡 Body: ${response.body}');
      debugPrint('📡 URL: https://api.fikaro.ir/$_fikaroSlug/v1/reports');
      debugPrint('📡 Key prefix: ${_fikaroKey.substring(0, 10)}...');

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        _showSnack('گزارش ارسال شد. ممنون! 🙏', isSuccess: true);
      } else {
        throw Exception('Fikaro: ${response.statusCode}');
      }
    } catch (e, st) {
      debugPrint('❌ Fikaro send error: $e');
      debugPrint('❌ Error type: ${e.runtimeType}');
      debugPrint('❌ Stack trace: $st');
      if (!mounted) return;
      final msg = e.toString();
      _showSnack(
        'خطا: ${msg.length > 80 ? msg.substring(0, 80) : msg}',
        isError: true,
      );
    }
  }

  void _showSnack(String msg, {bool isError = false, bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            msg,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        backgroundColor: isError
            ? _wrong
            : isSuccess
                ? _correct
                : context.colors.gradientStart,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ==========================================================
  //                        Build
  // ==========================================================
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final q = _session.currentQuestion;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final ok = await _confirmExit();
          if (ok && mounted) Navigator.pop(context);
        },
        child: Scaffold(
          backgroundColor: colors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildTopBar(colors),
                _buildProgressSegments(colors),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildQuestionCard(colors, q),
                        const SizedBox(height: 22),
                        ...List.generate(
                          q.options.length,
                          (i) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _buildAnswerButton(colors, q, i),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildReportButton(colors),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomSheet: _buildBottomButton(colors),
        ),
      ),
    );
  }

  // ==========================================================
  //          Top Bar: خروج + تایمر + عنوان آزمون
  // ==========================================================
  Widget _buildTopBar(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              final ok = await _confirmExit();
              if (ok && mounted) Navigator.pop(context);
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.cardBackground,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.border.withOpacity(0.7),
                  width: 1,
                ),
              ),
              child: Icon(
                Icons.close_rounded,
                size: 20,
                color: colors.textPrimary,
              ),
            ),
          ),

          const SizedBox(width: 10),

          // 🆕 شمارنده سوال
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colors.border.withOpacity(0.7),
                width: 1,
              ),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_session.currentIndex + 1}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: colors.gradientStart,
                      fontFamily: 'Roboto',
                      fontFeatures: const [
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  Text(
                    ' / ',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${_session.total}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors.textSecondary,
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

          if (widget.examTitle != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: colors.gradientStart.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.examTitle!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: colors.gradientStart,
                ),
              ),
            ),

          if (widget.examTitle != null) const Spacer(),

          // تایمر
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colors.border.withOpacity(0.7),
                width: 1,
              ),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_rounded,
                    size: 15,
                    color: colors.gradientStart,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatTime(_elapsedSeconds),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: colors.textPrimary,
                      letterSpacing: -0.3,
                      fontFeatures: const [
                        FontFeature.tabularFigures(),
                      ],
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

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ==========================================================
  //          نوارهای پیشرفت
  // ==========================================================
  Widget _buildProgressSegments(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: List.generate(_session.total, (i) {
          final isCurrent = i == _session.currentIndex;
          final ans = _session.getAnswerAt(i);

          // 🆕 رنگ‌دهی خنثی — تا پایان آزمون سبز/قرمز نشه
          Color barColor;
          if (isCurrent) {
            barColor = colors.gradientStart;
          } else if (ans != null) {
            // جواب داده شده (ولی کاربر ممکنه برگرده عوض کنه)
            barColor = colors.gradientStart.withOpacity(0.35);
          } else if (i < _session.currentIndex) {
            // بدون جواب رد شده
            barColor = colors.textTertiary.withOpacity(0.35);
          } else {
            // دیده نشده
            barColor = colors.divider;
          }

          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: barColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ==========================================================
  //                       کارت سوال
  // ==========================================================
  Widget _buildQuestionCard(AppColors colors, QuizQuestionLite q) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.border.withOpacity(0.5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: colors.gradientStart.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.menu_book_rounded,
                  size: 11,
                  color: colors.gradientStart,
                ),
                const SizedBox(width: 5),
                Text(
                  q.lessonTitle,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: colors.gradientStart,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CodeAwareText(
            raw: q.question,
            lessonKey: q.lessonKey,
            baseStyle: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
              height: 1.85,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //          دکمه‌ی پاسخ
  // ==========================================================
  Widget _buildAnswerButton(
    AppColors colors,
    QuizQuestionLite q,
    int index,
  ) {
    final isSelected = _session.currentAnswer == index;

    Color bg = colors.cardBackground;
    Color border = colors.border.withOpacity(0.5);
    Color letterBg = colors.divider;
    Color letterFg = colors.textSecondary;
    Color textColor = colors.textPrimary;
    double borderWidth = 1;

    if (isSelected) {
      bg = colors.gradientStart.withOpacity(0.08);
      border = colors.gradientStart;
      letterBg = colors.gradientStart;
      letterFg = Colors.white;
      borderWidth = 1.6;
    }

    return GestureDetector(
      onTap: () => _select(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: borderWidth),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: letterBg,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  _letters[index],
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: letterFg,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: CodeAwareText(
                raw: q.options[index],
                lessonKey: q.lessonKey,
                baseStyle: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                  height: 1.5,
                ),
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.check_circle_rounded,
                color: colors.gradientStart,
                size: 24,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //          دکمه‌ی گزارش
  // ==========================================================
  Widget _buildReportButton(AppColors colors) {
    return Center(
      child: GestureDetector(
        onTap: _openReportSheet,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 9,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.flag_outlined,
                size: 15,
                color: colors.textTertiary,
              ),
              const SizedBox(width: 6),
              Text(
                'گزارش مشکل سوال',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //        دکمه‌ی پایین
  // ==========================================================
  Widget _buildBottomButton(AppColors colors) {
    final isLast = _session.isLast;
    final canGoBack = _session.currentIndex > 0;

    final String nextLabel = isLast ? 'کارنامه' : 'بعدی';
    final IconData nextIcon = isLast
        ? Icons.assignment_rounded
        : Icons.arrow_forward_rounded;    // 🆕 از back به forward

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        14 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.background.withOpacity(0),
            colors.background,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: canGoBack
                  ? () => setState(() => _session.previous())
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 52,
                decoration: BoxDecoration(
                  color: canGoBack
                      ? colors.cardBackground
                      : colors.divider.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: canGoBack
                        ? colors.border.withOpacity(0.7)
                        : colors.border.withOpacity(0.3),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_back_rounded,    // 🆕 از forward به back
                      size: 17,
                      color: canGoBack
                          ? colors.textPrimary
                          : colors.textTertiary.withOpacity(0.5),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'قبلی',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: canGoBack
                            ? colors.textPrimary
                            : colors.textTertiary.withOpacity(0.5),
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          Expanded(
            flex: 2,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  colors: [colors.gradientStart, colors.gradientEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.gradientStart.withOpacity(0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _finishing ? null : _next,
                  borderRadius: BorderRadius.circular(14),
                  child: Center(
                    child: _finishing
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                nextLabel,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                nextIcon,
                                color: Colors.white,
                                size: 18,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}