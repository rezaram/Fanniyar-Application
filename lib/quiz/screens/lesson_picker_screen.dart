import 'package:flutter/material.dart';

import '../../app_colors.dart';
import '../../app_theme.dart';
import '../services/quiz_db_service.dart';
import 'topic_picker_screen.dart';

class LessonPickerScreen extends StatefulWidget {
  final String categoryKey;
  final String table;
  final String categoryTitle;

  const LessonPickerScreen({
    super.key,
    required this.categoryKey,
    required this.table,
    required this.categoryTitle,
  });

  @override
  State<LessonPickerScreen> createState() => _LessonPickerScreenState();
}

class _LessonPickerScreenState extends State<LessonPickerScreen> {
  bool _loading = true;
  List<QuizLesson> _lessons = [];
  final Map<String, int> _lessonCounts = {};

  // رنگ spine کتاب‌ها — چرخشی
  static const List<Color> _spineColors = [
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
    Color(0xFF8B5CF6),
    Color(0xFFEF4444),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final db = QuizDbService.instance;
      final lessons = await db.getLessonsByCategory(widget.categoryKey);

      for (final lesson in lessons) {
        try {
          _lessonCounts[lesson.lessonKey] = await db.countByLesson(
            widget.table,
            lesson.lessonKey,
          );
        } catch (_) {
          _lessonCounts[lesson.lessonKey] = 0;
        }
      }

      if (!mounted) return;
      setState(() {
        _lessons = lessons;
        _loading = false;
      });
    } catch (e) {
      debugPrint('❌ Lessons load error: $e');
      if (!mounted) return;
      setState(() => _loading = false);
    }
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
              _buildAppBar(colors),
              Expanded(
                child: _loading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: colors.gradientStart,
                        ),
                      )
                    : _lessons.isEmpty
                        ? _buildEmpty(colors)
                        : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              8,
                              20,
                              80,
                            ),
                            itemCount: _lessons.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) => _buildLessonCard(
                              _lessons[i],
                              i,
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(AppColors colors) {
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
                  widget.categoryTitle,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 20,
                      height: 2,
                      decoration: BoxDecoration(
                        color: colors.gradientStart,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'کتاب رو انتخاب کن',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(AppColors colors) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_rounded,
            size: 60,
            color: colors.iconInactive,
          ),
          const SizedBox(height: 12),
          Text(
            'کتابی موجود نیست',
            style: TextStyle(fontSize: 14, color: colors.textTertiary),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //             کارت کتاب — با spine رنگی کنار
  // ==========================================================
  Widget _buildLessonCard(QuizLesson lesson, int index) {
    final colors = context.colors;
    final count = _lessonCounts[lesson.lessonKey] ?? 0;
    final spineColor = _spineColors[index % _spineColors.length];

    return GestureDetector(
      onTap: () {
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => TopicPickerScreen(
      lessonKey: lesson.lessonKey,
      table: widget.table,
      lessonTitle: lesson.titleFa,
      topicLabel: lesson.topicLabel,   // 🆕
    ),
  ),
);
      },
      child: Container(
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.border.withOpacity(0.4),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: IntrinsicHeight(
            child: Row(
              children: [
                // spine رنگی (عطف کتاب)
                Container(
                  width: 5,
                  color: spineColor,
                ),
                const SizedBox(width: 14),

                // آیکون
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: spineColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      size: 22,
                      color: spineColor,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // متن
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          lesson.titleFa,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                            height: 1.35,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
Text(
  '${lesson.totalTopics} ${lesson.topicLabel}',
  style: TextStyle(
    fontSize: 11.5,
    color: colors.textTertiary,
    fontWeight: FontWeight.w600,
  ),
),
                            const SizedBox(width: 8),
                            Container(
                              width: 3,
                              height: 3,
                              decoration: BoxDecoration(
                                color: colors.textTertiary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$count سوال',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.textTertiary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // فلش
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 14,
                    color: colors.iconInactive,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}