import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_theme.dart';
import '../curriculum.dart';
import '../services/progress_service.dart';

class StudyProgressSection extends StatefulWidget {
  final List<GroupProgress> groups;

  const StudyProgressSection({
    super.key,
    required this.groups,
  });

  @override
  State<StudyProgressSection> createState() => _StudyProgressSectionState();
}

class _StudyProgressSectionState extends State<StudyProgressSection> {
  final Set<LessonGroup> _expanded = {};

  // ⚡ محاسبه‌ی پیشرفت کل
  double get _overallProgress {
    int total = 0;
    int done = 0;
    for (final g in widget.groups) {
      total += g.totalLearnings;
      done += g.doneLearnings;
    }
    if (total == 0) return 0;
    return done / total;
  }

  int get _overallDone =>
      widget.groups.fold(0, (s, g) => s + g.doneLearnings);

  int get _overallTotal =>
      widget.groups.fold(0, (s, g) => s + g.totalLearnings);

  @override
  Widget build(BuildContext context) {
    if (widget.groups.isEmpty) return const SizedBox.shrink();

    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colors.border.withOpacity(isDark ? 0.8 : 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.2)
                : Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============ هدر اصلی ============
          _buildMainHeader(colors, isDark),

          // ============ کارت خلاصه ============
          _buildSummaryCard(colors, isDark),

          // ============ گروه‌ها ============
          ...widget.groups.asMap().entries.map((entry) {
            final index = entry.key;
            final group = entry.value;
            final isLast = index == widget.groups.length - 1;
            return _buildGroupSection(
              group,
              colors,
              isDark,
              isLast: isLast,
            );
          }),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ==========================================================
  //              هدر اصلی
  // ==========================================================
  Widget _buildMainHeader(AppColors colors, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Row(
        children: [
          // آیکون
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colors.gradientStart.withOpacity(0.15),
                  colors.gradientEnd.withOpacity(0.15),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.insights_rounded,
              color: colors.gradientStart,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          // عنوان
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'پیشرفت من',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'مطالعه‌ی دروس بر اساس برنامه',
                  style: TextStyle(
                    fontSize: 11.5,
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
  //              کارت خلاصه (دایره پیشرفت)
  // ==========================================================
  Widget _buildSummaryCard(AppColors colors, bool isDark) {
    final percent = (_overallProgress * 100).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.gradientStart.withOpacity(isDark ? 0.12 : 0.08),
              colors.gradientEnd.withOpacity(isDark ? 0.12 : 0.08),
            ],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.gradientStart.withOpacity(0.15),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // دایره‌ی پیشرفت
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      tween: Tween(begin: 0, end: _overallProgress),
                      builder: (context, value, _) {
                        return CircularProgressIndicator(
                          value: value,
                          strokeWidth: 6,
                          backgroundColor:
                              colors.divider.withOpacity(0.5),
                          valueColor: AlwaysStoppedAnimation(
                            colors.gradientStart,
                          ),
                          strokeCap: StrokeCap.round,
                        );
                      },
                    ),
                  ),
                  Text(
                    '$percent٪',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: colors.gradientStart,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // اطلاعات
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'پیشرفت کل',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_overallDone از $_overallTotal جلسه‌ی یادگیری',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_overallDone > 0) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        tween: Tween(begin: 0, end: _overallProgress),
                        builder: (context, value, _) {
                          return LinearProgressIndicator(
                            value: value,
                            minHeight: 5,
                            backgroundColor:
                                colors.divider.withOpacity(0.5),
                            valueColor: AlwaysStoppedAnimation(
                              colors.gradientStart,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //              بخش گروه
  // ==========================================================
  Widget _buildGroupSection(
    GroupProgress group,
    AppColors colors,
    bool isDark, {
    required bool isLast,
  }) {
    final isExpanded = _expanded.contains(group.group);
    final groupColor = _groupColor(group.group);
    final percent = (group.progress * 100).round();

    return Column(
      children: [
        // ============ هدر گروه (کلیک‌پذیر) ============
        GestureDetector(
          onTap: () {
            setState(() {
              if (isExpanded) {
                _expanded.remove(group.group);
              } else {
                _expanded.add(group.group);
              }
            });
          },
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 14,
            ),
            child: Row(
              children: [
                // آیکون گروه
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: groupColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    _groupIcon(group.group),
                    color: groupColor,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                // نام گروه
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.group.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${group.books.length} کتاب',
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                // بج درصد
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: groupColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$percent٪',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: groupColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // فلش
                AnimatedRotation(
                  turns: isExpanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 250),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: colors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),

        // ============ محتوا (وقتی بازه) ============
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 250),
          crossFadeState: isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            child: Column(
              children: group.books
                  .map((b) => _buildBookRow(
                        b,
                        groupColor,
                        colors,
                        isDark,
                      ))
                  .toList(),
            ),
          ),
        ),

        // ============ جداکننده ============
        if (!isLast)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    colors.border.withOpacity(0.5),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          )
        else
          const SizedBox(height: 8),
      ],
    );
  }

  // ==========================================================
  //              ردیف کتاب
  // ==========================================================
Widget _buildBookRow(
  BookProgress book,
  Color groupColor,
  AppColors colors,
  bool isDark,
) {
  final percent = (book.progress * 100).round();

  return Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ============ اسم کتاب + درصد ============
        Row(
          children: [
            Expanded(
              child: Text(
                book.bookName,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$percent٪',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: percent > 0
                    ? groupColor
                    : colors.textTertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // ============ مربع‌های پودمان ============
        Row(
          children: book.units.asMap().entries.map((entry) {
            final index = entry.key;
            final unit = entry.value;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _buildUnitSquare(
                  unit,
                  index + 1,   // ⚡ شماره‌ی پودمان
                  groupColor,
                  colors,
                  isDark,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    ),
  );
}

Widget _buildUnitSquare(
  UnitProgress unit,
  int index,
  Color groupColor,
  AppColors colors,
  bool isDark,
) {
  final isDarkMode = Theme.of(context).brightness == Brightness.dark;
  final progress = unit.progress;
  final hasProgress = progress > 0;
  final isComplete = progress >= 1.0;

  // ⚡ مربع خارج از برنامه
  if (!unit.inPlan) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: colors.divider.withOpacity(isDarkMode ? 0.2 : 0.25),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: colors.border.withOpacity(isDarkMode ? 0.3 : 0.4),
          width: 1,
        ),
      ),
      child: Center(
        child: Text(
          _toPersian(index),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: colors.textTertiary.withOpacity(0.5),
          ),
        ),
      ),
    );
  }

  // ⚡ مربع داخل برنامه
  return Container(
    height: 38,
    decoration: BoxDecoration(
      color: colors.divider.withOpacity(isDarkMode ? 0.4 : 0.4),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(
        color: isComplete
            ? const Color(0xFF10B981).withOpacity(0.6)
            : colors.border.withOpacity(isDarkMode ? 0.5 : 0.5),
        width: 1,
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        children: [
          // پر شدن
          Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isComplete
                        ? [
                            const Color(0xFF10B981),
                            const Color(0xFF34D399),
                          ]
                        : [
                            groupColor,
                            groupColor.withOpacity(0.7),
                          ],
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                  ),
                ),
              ),
            ),
          ),
          // ⚡ شماره
          Center(
            child: Text(
              _toPersian(index),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: isComplete || hasProgress
                    ? Colors.white
                    : colors.textTertiary,
                shadows: hasProgress
                    ? [
                        Shadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

String _toPersian(int n) {
  const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return n.toString().split('').map((d) => digits[int.parse(d)]).join();
}

  // ==========================================================
  //              Helpers
  // ==========================================================
  Color _groupColor(LessonGroup group) {
    switch (group) {
      case LessonGroup.technical:
        return const Color(0xFF8B5CF6);
      case LessonGroup.basic:
        return const Color(0xFF06B6D4);
      case LessonGroup.general:
        return const Color(0xFF10B981);
      case LessonGroup.nonTechnical:
        return const Color(0xFFF59E0B);
    }
  }

  IconData _groupIcon(LessonGroup group) {
    switch (group) {
      case LessonGroup.technical:
        return Icons.build_rounded;
      case LessonGroup.basic:
        return Icons.menu_book_rounded;
      case LessonGroup.general:
        return Icons.language_rounded;
      case LessonGroup.nonTechnical:
        return Icons.brush_rounded;
    }
  }
}