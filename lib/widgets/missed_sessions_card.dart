import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_theme.dart';
import '../schedule/models/missed_session.dart';
import '../schedule/models/missed_action.dart';
import '../services/missed_sessions_service.dart';
import '../services/done_blocks_service.dart';
import '../utils/persian_date.dart';

class MissedSessionsCard extends StatelessWidget {
  final List<MissedSession> sessions;
  final Map<String, MissedAction> actions;
  final void Function(MissedSession session, MissedAction action) onAction;
  final Future<void> Function(MissedSession session, MissedAction action)
      onApplySingle;
  final Future<void> Function()? onCatchupAll;   // ⚡ جدید
  final VoidCallback? onShowAll;

  const MissedSessionsCard({
    super.key,
    required this.sessions,
    required this.actions,
    required this.onAction,
    required this.onApplySingle,
    this.onCatchupAll,   // ⚡ جدید
    this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) return const SizedBox.shrink();

    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final days = MissedSessionsService.countDays(sessions);
    final level = MissedSessionsService.severity(days);
    final accent = MissedSessionsService.color(level, isDark);

    // ⚡ اگه onShowAll پاس داده شده، فقط ۶ تا نشون بده
    final preview =
        onShowAll != null ? sessions.take(6).toList() : sessions;
    final remaining = sessions.length - preview.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withOpacity(0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(sessions.length, days, accent, colors),
const SizedBox(height: 14),

// ⚡ دکمه جبران همه (اگه ۲+ جلسه)
if (sessions.length >= 2 && onCatchupAll != null) ...[
  _buildCatchupAllBtn(colors),
  const SizedBox(height: 12),
],

...preview.map((s) => _buildRow(context, s, colors, accent)),
          if (remaining > 0 && onShowAll != null) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: onShowAll,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.expand_more_rounded,
                        size: 16, color: accent),
                    const SizedBox(width: 6),
                    Text(
                      'مشاهده‌ی ${_toPersian(remaining)} جلسه‌ی دیگه',
                      style: TextStyle(
                        fontSize: 12,
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(
    int totalCount,
    int daysBehind,
    Color accent,
    AppColors colors,
  ) {
    final level = MissedSessionsService.severity(daysBehind);
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: accent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              MissedSessionsService.emoji(level),
              style: const TextStyle(fontSize: 20),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                MissedSessionsService.title(level),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                MissedSessionsService.subtitle(level),
                style: TextStyle(
                  fontSize: 11.5,
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${_toPersian(totalCount)} جلسه',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
        ),
      ],
    );
  }
  Widget _buildCatchupAllBtn(AppColors colors) {
  return GestureDetector(
    onTap: () => onCatchupAll?.call(),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.gradientStart, colors.gradientEnd],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: colors.gradientStart.withOpacity(0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.autorenew_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            'جبران همه (${_toPersian(sessions.length)})',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildRow(
    BuildContext context,
    MissedSession s,
    AppColors colors,
    Color accent,
  ) {
final p = PersianDate.fromDateTime(s.date);
final id = _blockIdOf(s);
final action = actions[id] ?? MissedAction.pending;
final isLearning = s.block.kind == 'learning';
    Color rowColor;
    if (action == MissedAction.catchup) {
      rowColor = const Color(0xFF10B981);
    } else if (action == MissedAction.skipped) {
      rowColor = colors.textTertiary;
    } else {
      rowColor = accent;
    }

    final canApply = action != MissedAction.pending;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: action == MissedAction.pending
            ? Colors.transparent
            : rowColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: action == MissedAction.pending
              ? colors.border.withOpacity(0.5)
              : rowColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============ هدر جلسه ============
          Row(
            children: [
              Container(
                width: 3,
                height: 32,
                decoration: BoxDecoration(
                  color: rowColor.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p.shortFormatted} — ${s.block.lessonName}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: action == MissedAction.skipped
                            ? colors.textTertiary
                            : colors.textPrimary,
                        decoration: action == MissedAction.skipped
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (s.block.unitName != null &&
                        s.block.unitName!.isNotEmpty)
                      Text(
                        s.block.unitName!,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: colors.textTertiary,
                          fontWeight: FontWeight.w600,
                          decoration: action == MissedAction.skipped
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (s.kindLabel.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: colors.divider.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    s.kindLabel,
                    style: TextStyle(
                      fontSize: 9,
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // ============ دکمه‌ها ============
          Row(
            children: [
              Expanded(
                child: _buildCatchupBtn(
                  isActive: action == MissedAction.catchup,
                  onTap: () => onAction(s, MissedAction.catchup),
                  colors: colors,
                ),
              ),
              const SizedBox(width: 6),
Expanded(
  child: _buildDeleteBtn(
    isLearning: isLearning,
    isActive: action == MissedAction.skipped,
    onTap: () async {
      if (isLearning) {
        _showLearningLockDialog(context, colors);
        return;
      }

      // ⚡ اگه قبلاً انتخاب شده → deselect بدون دیالوگ
      if (action == MissedAction.skipped) {
        onAction(s, MissedAction.skipped);
        return;
      }

      // ⚡ تأیید حذف
      final confirmed = await _showSkipConfirmDialog(context, colors);
      if (confirmed == true) {
        onAction(s, MissedAction.skipped);
      }
    },
    colors: colors,
  ),
),
              const SizedBox(width: 6),
              Expanded(
                child: _buildApplyBtn(
                  isEnabled: canApply,
                  onTap: () => onApplySingle(s, action),
                  colors: colors,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCatchupBtn({
    required bool isActive,
    required VoidCallback onTap,
    required AppColors colors,
  }) {
    const color = Color(0xFF10B981);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? color.withOpacity(0.15)
              : colors.divider.withOpacity(0.4),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isActive ? color : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.autorenew_rounded,
              size: 13,
              color: isActive ? color : colors.textTertiary,
            ),
            const SizedBox(width: 4),
            Text(
              'جبران',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: isActive ? color : colors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

Widget _buildDeleteBtn({
  required bool isLearning,
  required bool isActive,
  required VoidCallback onTap,
  required AppColors colors,
}) {
  const redColor = Color(0xFFEF4444);
  final color = isLearning ? colors.textTertiary : redColor;

  return GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isActive
            ? color.withOpacity(0.15)
            : (isLearning
                ? colors.divider.withOpacity(0.15)
                : colors.divider.withOpacity(0.4)),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: isActive ? color : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.delete_outline_rounded,
          size: 16,
          color: color,
        ),
      ),
    ),
  );
}

  Widget _buildApplyBtn({
  required bool isEnabled,
  required VoidCallback onTap,
  required AppColors colors,
}) {
  return GestureDetector(
    onTap: isEnabled ? onTap : null,
    behavior: HitTestBehavior.opaque,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isEnabled
            ? colors.gradientStart.withOpacity(0.12)
            : colors.divider.withOpacity(0.15),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: isEnabled
              ? colors.gradientStart.withOpacity(0.5)
              : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.check_rounded,
          size: 16,
          color: isEnabled ? colors.gradientStart : colors.textTertiary,
        ),
      ),
    ),
  );
} 
void _showLearningLockDialog(BuildContext context, AppColors colors) {
  showDialog(
    context: context,
    builder: (context) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        backgroundColor: colors.cardBackground,
        title: Row(
          children: [
            const Text('🔒', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'یادگیری قابل رد نیست',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
content: SizedBox(
  width: 300,
  child: Text(
    'یادگیری سنگ‌بنای برنامه‌ست. بدون این جلسه، تمرین‌ها و مرورهای بعدی بی‌معنی میشن.',
    textAlign: TextAlign.right,
    style: TextStyle(
      color: colors.textSecondary,
      height: 1.7,
      fontSize: 13,
    ),
  ),
),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'باشه',
              style: TextStyle(
                color: colors.gradientStart,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
Future<bool?> _showSkipConfirmDialog(
  BuildContext context,
  AppColors colors,
) {
  return showDialog<bool>(
    context: context,
    builder: (context) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        backgroundColor: colors.cardBackground,
        title: Row(
          children: [
            const Text('🗑️', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'رد کردن این جلسه؟',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 320,
          child: Text(
            'این جلسه رد میشه و دیگه توی برنامه‌ت نمایش داده نمیشه.\n\n'
            'ولی می‌تونی توی «بایگانی» ببینیش.',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: colors.textSecondary,
              height: 1.7,
              fontSize: 13,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'لغو',
              style: TextStyle(color: colors.textTertiary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'بله، رد کن',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    ),
  );
}
 String _blockIdOf(MissedSession s) => makeBlockId(
      date: s.date,
      unitId: s.block.unitId,
      kind: s.originalKind,   // ⚡
      partNumber: s.block.partNumber,
    );

  String _toPersian(int n) {
    const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((d) => digits[int.parse(d)]).join();
  }
}