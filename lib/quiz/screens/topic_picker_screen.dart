import 'package:flutter/material.dart';

import '../../app_colors.dart';
import '../../app_theme.dart';
import '../models/quiz_question_lite.dart';
import '../services/quiz_db_service.dart';
import 'exam_list_screen.dart';
import 'quiz_taking_screen.dart';

class TopicPickerScreen extends StatefulWidget {
  final String lessonKey;
  final String table;
  final String lessonTitle;
  final String topicLabel;

  const TopicPickerScreen({
    super.key,
    required this.lessonKey,
    required this.table,
    required this.lessonTitle,
    this.topicLabel = 'پودمان',
  });

  @override
  State<TopicPickerScreen> createState() => _TopicPickerScreenState();
}

class _TopicPickerScreenState extends State<TopicPickerScreen> {
  bool _loading = true;
  List<QuizTopic> _topics = [];
  int _lessonTotal = 0;
  bool _startingAll = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final db = QuizDbService.instance;
      final topics = await db.getTopicsByLesson(widget.lessonKey);
      final total = await db.countByLesson(
        widget.table,
        widget.lessonKey,
      );
      if (!mounted) return;
      setState(() {
        _topics = topics;
        _lessonTotal = total;
        _loading = false;
      });
    } catch (e) {
      debugPrint('❌ Topics load error: $e');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  // ==========================================================
  //    🆕 باز کردن لیست آزمون‌های پودمان
  // ==========================================================
  Future<void> _openTopic(QuizTopic topic) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExamListScreen(
          lessonKey: widget.lessonKey,
          topicNumber: topic.topicNumber,
          topicTitle: topic.topicTitle,
          tableName: widget.table,
          totalQuestions: topic.totalTests,
        ),
      ),
    );
    _load();
  }

  // ==========================================================
  //                       آزمون کل کتاب
  // ==========================================================
  Future<void> _startQuiz({
    required int count,
    int? topicNumber,
  }) async {
    try {
      final db = QuizDbService.instance;
      List<QuizQuestionLite> questions;

      if (topicNumber == null) {
        questions = await db.getByLesson(
          widget.table,
          widget.lessonKey,
          count: count,
        );
      } else {
        questions = await db.getByTopic(
          widget.table,
          widget.lessonKey,
          topicNumber,
          count: count,
        );
      }

      if (!mounted) return;

      if (questions.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Directionality(
              textDirection: TextDirection.rtl,
              child: Text('سوالی برای این بخش پیدا نشد',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizTakingScreen(
            questions: questions,
            mode: topicNumber == null ? 'lesson' : 'topic',
            lessonKey: widget.lessonKey,
            topicNumber: topicNumber,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ Start quiz error: $e');
    }
  }

  Future<void> _startAll() async {
    if (_startingAll) return;
    setState(() => _startingAll = true);
    await _startQuiz(count: 20, topicNumber: null);
    if (mounted) setState(() => _startingAll = false);
  }

  // ==========================================================
  //                          Build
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
              : Column(
                  children: [
                    _buildHeader(colors),
                    if (_lessonTotal > 0) _buildAllButton(colors),
                    Expanded(
                      child: ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          8,
                          20,
                          80,
                        ),
                        itemCount: _topics.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.divider.withOpacity(0.6),
                          indent: 60,
                        ),
                        itemBuilder: (_, i) => _buildTopicRow(
                          _topics[i],
                          i + 1,
                        ),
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
                  widget.lessonTitle,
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
                  '$_lessonTotal سوال در ${_topics.length} ${widget.topicLabel}',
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

  Widget _buildAllButton(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: GestureDetector(
        onTap: _startingAll ? null : _startAll,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: colors.gradientStart.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colors.gradientStart.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.gradientStart,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _startingAll
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.all_inclusive_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'آزمون از کل کتاب',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: colors.gradientStart,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '۲۰ سوال تصادفی از همه‌ی پودمان‌ها',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 14,
                color: colors.gradientStart,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopicRow(QuizTopic topic, int number) {
    final colors = context.colors;
    final hasQuestions = topic.totalTests > 0;

    return GestureDetector(
      // 🆕 رفتن به ExamListScreen
      onTap: hasQuestions ? () => _openTopic(topic) : null,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: hasQuestions ? 1.0 : 0.45,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '$number',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: colors.gradientStart.withOpacity(0.35),
                      height: 1,
                      letterSpacing: -1.5,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 1,
                height: 32,
                color: colors.divider,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.topicTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                        height: 1.4,
                        letterSpacing: -0.1,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hasQuestions
                          ? '${topic.totalTests} سوال'
                          : 'هنوز سوالی نداره',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasQuestions)
                Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 14,
                  color: colors.iconInactive,
                ),
            ],
          ),
        ),
      ),
    );
  }
}