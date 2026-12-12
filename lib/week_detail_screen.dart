import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'app_colors.dart';
import 'schedule/models/week_schedule.dart';
import 'schedule/models/day_schedule.dart';
import 'schedule/models/study_block.dart';
import 'utils/persian_date.dart';
import 'services/catchup_service.dart';
import 'day_detail_screen.dart';
import 'services/done_blocks_service.dart';
import 'services/catchup_service.dart';
import 'schedule/models/catchup_block.dart';

class WeekDetailScreen extends StatefulWidget {
  final WeekSchedule week;

  const WeekDetailScreen({
    super.key,
    required this.week,
  });

  @override
  State<WeekDetailScreen> createState() => _WeekDetailScreenState();
}

class _WeekDetailScreenState extends State<WeekDetailScreen> {
  Set<String> _doneIds = {};
  Map<String, List<CatchupBlock>> _catchupsByDate = {};   // ← این خط جدید

  @override
  void initState() {
    super.initState();
    _loadDone();
      _loadCatchups();   // ← این خط جدید
  }

  Future<void> _loadDone() async {
    final ids = await DoneBlocksService.load();
    if (!mounted) return;
    setState(() => _doneIds = ids);
  }
Future<void> _loadCatchups() async {
  final data = await CatchupService.load();
  if (!mounted) return;
  setState(() => _catchupsByDate = data);
}
  String _blockId(DaySchedule day, StudyBlock block) => makeBlockId(
        date: day.date,
        unitId: block.unitId,
        kind: block.kind,
        partNumber: block.partNumber,
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final week = widget.week;
    final startP = PersianDate.fromDateTime(week.startDate);
    final endP = PersianDate.fromDateTime(week.endDate);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: colors.textPrimary,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Column(
            children: [
              Text(
                week.isReview
                    ? 'جمع‌بندی'
                    : 'هفته ${toPersianNumber(week.weekNumber)}',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                '${startP.shortFormatted} تا ${endP.shortFormatted}',
                style: TextStyle(
                  color: colors.textTertiary,
                  fontWeight: FontWeight.normal,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoBanner(colors),
              const SizedBox(height: 16),
              ...week.days.map((d) => _buildDayCard(d, colors)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBanner(AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(14),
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
          Icon(
            Icons.visibility_rounded,
            color: colors.gradientStart,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'این هفته فقط برای مشاهده‌ست. تیک زدن فقط توی هفته‌ی جاری ممکنه',
              style: TextStyle(
                fontSize: 11.5,
                color: colors.gradientStart,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCard(DaySchedule day, AppColors colors) {
  final persianDate = PersianDate.fromDateTime(day.date);
  final isRest = day.isRestDay;
  final studyBlocks = day.blocks.where((b) => !b.isBreak).toList();

  // ⚡ جبرانی‌های این روز
  final dateKey = '${day.date.year}-${day.date.month.toString().padLeft(2, '0')}-${day.date.day.toString().padLeft(2, '0')}';
  final catchups = _catchupsByDate[dateKey] ?? [];
  final catchupCount = catchups.length;
  final catchupMinutes = catchups.fold<int>(0, (s, c) => s + c.durationMinutes);

  // ⚡ جمع کل (اصلی + جبرانی)
  final totalCount = studyBlocks.length + catchupCount;
  final totalMin = studyBlocks.fold<int>(0, (s, b) => s + b.durationMinutes) + catchupMinutes;
  final totalHours = (totalMin / 60).toStringAsFixed(1);
  final hasCatchup = catchupCount > 0;

  return GestureDetector(
    onTap: isRest ? null : () => _openDay(day),
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          // ⚡ اگه جبرانی داره، بوردر سبز
          color: hasCatchup
              ? const Color(0xFF10B981).withOpacity(0.5)
              : colors.border,
          width: hasCatchup ? 1.5 : 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isRest
                  ? colors.divider.withOpacity(0.5)
                  : colors.gradientStart.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${persianDate.day}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: isRest
                        ? colors.textTertiary
                        : colors.gradientStart,
                    height: 1,
                  ),
                ),
                Text(
                  persianDate.monthName,
                  style: TextStyle(
                    fontSize: 9,
                    color: isRest
                        ? colors.textTertiary
                        : colors.gradientStart,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      day.dayName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    // ⚡ بج «جبرانی»
                    if (hasCatchup) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.add_circle_outline_rounded,
                              size: 10,
                              color: Color(0xFF10B981),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'جبرانی',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isRest
                      ? 'تعطیل'
                      : '$totalCount جلسه • $totalHours ساعت',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: hasCatchup
                        ? const Color(0xFF10B981)
                        : colors.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isRest
                ? Icons.weekend_rounded
                : Icons.arrow_back_ios_new_rounded,
            size: 16,
            color: colors.iconInactive,
          ),
        ],
      ),
    ),
  );
}

Future<void> _openDay(DaySchedule day) async {
  final mergedDay = await CatchupService.mergeDayWithCatchups(day);

  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => DayDetailScreen(day: mergedDay),
    ),
  );
  await _loadDone();
}
}