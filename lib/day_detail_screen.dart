  import 'package:flutter/material.dart';
  import 'app_theme.dart';
  import 'schedule/models/day_schedule.dart';
  import 'schedule/models/study_block.dart';
  import 'services/done_blocks_service.dart';
  import 'utils/persian_date.dart';
  import 'study_notifier.dart';
  import 'services/study_service.dart';
  import 'services/notification_service.dart';
import '../services/backup_service.dart';
  class DayDetailScreen extends StatefulWidget {
    final DaySchedule day;

    const DayDetailScreen({
      super.key,
      required this.day,
    });

    @override
    State<DayDetailScreen> createState() => _DayDetailScreenState();
  }

  class _DayDetailScreenState extends State<DayDetailScreen> {
    Set<String> _doneIds = {};
    bool _isLoading = true;

    @override
    void initState() {
      super.initState();
      _loadDone();
    }

    Future<void> _loadDone() async {
      final ids = await DoneBlocksService.load();
      if (!mounted) return;
      setState(() {
        _doneIds = ids;
        _isLoading = false;
      });
    }

    // ⚡ ID یکتا (با partNumber)
    String _idFor(StudyBlock block) {
      if (block.kind.startsWith('catchup_')) {
        return 'catchup:${block.unitId}';
      }
      return makeBlockId(
        date: widget.day.date,
        unitId: block.unitId,
        kind: block.kind,
        partNumber: block.partNumber,
      );
    }

    // ⚡ ساخت برچسب (با پسوند)
    String _buildLabel(StudyBlock block) {
      final base = block.unitName ?? '';
      final isCatchup = block.kind.startsWith('catchup_');
      final kind = block.kind.replaceFirst('catchup_', '');

      String label;
      if (kind == 'learning') {
        if (block.partNumber > 0) {
          final total = block.totalParts > 0
              ? ' از ${_toPersianNum(block.totalParts)}'
              : '';
          label = '$base (یادگیری ${_toPersianNum(block.partNumber)}$total)';
        } else {
          label = '$base (یادگیری)';
        }
      } else if (kind == 'practice') {
        label = '$base (تمرین)';
      } else if (kind == 'review') {
        label = '$base (مرور)';
      } else {
        label = base;
      }

      if (isCatchup) label = '$label — جبرانی';
      return label;
    }

    String _toPersianNum(int n) {
      const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
      return n.toString().split('').map((d) => digits[int.parse(d)]).join();
    }

    bool get _isToday {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final d = DateTime(
        widget.day.date.year,
        widget.day.date.month,
        widget.day.date.day,
      );
      return d == today;
    }

    Future<void> _toggle(StudyBlock block) async {
      if (!_isToday) return;
      final id = _idFor(block);
      final wasDone = _doneIds.contains(id);

      setState(() {
        if (wasDone) {
          _doneIds.remove(id);
        } else {
          _doneIds.add(id);
        }
      });

      await DoneBlocksService.toggle(id, !wasDone);

      // ⚡ ثبت/حذف خودکار ساعت مطالعه
      if (!wasDone) {
        await StudyService.logFromBlock(
          blockId: id,
          minutes: block.durationMinutes,
        );
      } else {
        await StudyService.removeFromBlock(id);
            // 🆕 به HomeScreen بگو تیک عوض شد
    StudyNotifier.bump();

    // 🆕 بک‌آپ خودکار (debounce شده)
    Future.delayed(const Duration(seconds: 5), () {
      BackupService.backupToServer();
    });

    // ⚡ چک یادآوری شبانه
    await NotificationService.checkAndScheduleMissedDayReminder();
      }

      // ⚡ به HomeScreen بگو تیک عوض شد
      StudyNotifier.bump();

      // ⚡ چک یادآوری شبانه (اگه تیک برداشته شد یا زده شد، دوباره تنظیم کن)
      await NotificationService.checkAndScheduleMissedDayReminder();
    }

    @override
    Widget build(BuildContext context) {
      final colors = context.colors;
      final persianDate = PersianDate.fromDateTime(widget.day.date);

      final studyBlocks =
          widget.day.blocks.where((b) => !b.isBreak).toList();
      final doneCount =
          studyBlocks.where((b) => _doneIds.contains(_idFor(b))).length;
      final totalCount = studyBlocks.length;
      final progress = totalCount == 0 ? 0.0 : doneCount / totalCount;

      if (_isLoading) {
        return Scaffold(
          backgroundColor: colors.background,
          body: Center(
            child: CircularProgressIndicator(color: colors.gradientStart),
          ),
        );
      }

      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.background,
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
                  widget.day.dayName,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  persianDate.formatted,
                  style: TextStyle(
                    color: colors.textTertiary,
                    fontWeight: FontWeight.normal,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            centerTitle: true,
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  children: [
                    _buildSummary(progress, doneCount, totalCount),
                    if (!_isToday) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFF59E0B).withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              color: Color(0xFFF59E0B),
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'فقط امروز رو می‌تونی تیک بزنی',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: const Color(0xFFF59E0B),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _sortedBlocks().map((block) {
                      if (block.isBreak) {
                        return _buildBreakDivider(
                            context, block.durationMinutes);
                      }
                      return _buildBlockCard(context, block);
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget _buildSummary(double progress, int done, int total) {
      final colors = context.colors;
      final percent = (progress * 100).toInt();

      String message;
      if (progress >= 1.0) {
        message = 'ایول! کامل تموم شد 🎉';
      } else if (progress >= 0.5) {
        message = 'عالی داری پیش می‌ری!';
      } else if (progress > 0) {
        message = 'شروع خوبیه، ادامه بده';
      } else {
        message = 'آماده‌ای شروع کنی؟';
      }

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.gradientStart.withOpacity(0.1),
              colors.gradientEnd.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.gradientStart.withOpacity(0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.gradientStart.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: colors.gradientStart,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$done از $total جلسه',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        message,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$percent٪',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: colors.gradientStart,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                tween: Tween(begin: 0, end: progress),
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 10,
                    backgroundColor: colors.border,
                    valueColor: AlwaysStoppedAnimation(colors.gradientStart),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    Widget _buildBlockCard(BuildContext context, StudyBlock block) {
      final colors = context.colors;
      final isDone = _doneIds.contains(_idFor(block));
      final canTap = _isToday;

      return GestureDetector(
        onTap: canTap ? () => _toggle(block) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDone
                ? block.color.withOpacity(0.05)
                : colors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDone
                  ? block.color.withOpacity(0.5)
                  : block.color.withOpacity(0.3),
              width: isDone ? 1.8 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: block.color.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone
                      ? block.color
                      : canTap
                          ? Colors.transparent
                          : colors.divider,
                  border: Border.all(
                    color: isDone
                        ? block.color
                        : canTap
                            ? colors.border
                            : colors.border.withOpacity(0.4),
                    width: 2,
                  ),
                ),
                child: isDone
                    ? const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 18,
                      )
                    : !canTap
                        ? Icon(
                            Icons.lock_outline_rounded,
                            color: colors.textTertiary,
                            size: 14,
                          )
                        : null,
              ),
              const SizedBox(width: 14),
              Container(
                width: 4,
                height: 60,
                decoration: BoxDecoration(
                  color: canTap || isDone
                      ? block.color
                      : block.color.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: colors.textTertiary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${block.timeStart} - ${block.timeEnd}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textTertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: block.color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${toPersianNumber(block.durationMinutes)} دقیقه',
                            style: TextStyle(
                              fontSize: 10,
                              color: block.color,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      block.lessonName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDone
                            ? colors.textTertiary
                            : colors.textPrimary,
                        decoration:
                            isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (block.unitName != null &&
                        block.unitName!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        _buildLabel(block),
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textTertiary,
                          decoration:
                              isDone ? TextDecoration.lineThrough : null,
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

    Widget _buildBreakDivider(BuildContext context, int minutes) {
      final colors = context.colors;

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(child: Container(height: 1, color: colors.divider)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.coffee_rounded,
                    size: 14,
                    color: colors.textTertiary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'استراحت ${toPersianNumber(minutes)} دقیقه',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: Container(height: 1, color: colors.divider)),
          ],
        ),
      );
    }

    List<StudyBlock> _sortedBlocks() {
      final sorted = List<StudyBlock>.from(widget.day.blocks);
      sorted.sort((a, b) {
        int toMin(String t) {
          if (t.isEmpty) return 0;
          final p = t.split(':');
          if (p.length < 2) return 0;
          int h = int.parse(p[0]);
          final m = int.parse(p[1]);
          if (h < 5) h += 24;
          return h * 60 + m;
        }
        return toMin(a.timeStart).compareTo(toMin(b.timeStart));
      });
      return sorted;
    }
  }