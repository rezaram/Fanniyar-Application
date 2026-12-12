import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_theme.dart';
import 'schedule/models/catchup_analysis.dart';
import 'utils/persian_date.dart';

class SmartCatchupScreen extends StatelessWidget {
  final CatchupAnalysis analysis;

  const SmartCatchupScreen({
    super.key,
    required this.analysis,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final restoreHours = analysis.totalRestoreMinutes / 60;
    final dropHours = analysis.totalDropMinutes / 60;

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
          title: Text(
            'جبران هوشمند',
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCard(
                context,
                restoreHours: restoreHours,
                dropHours: dropHours,
                colors: colors,
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('✅ حفظ + بازگردانی',
                  const Color(0xFF10B981), colors),
              const SizedBox(height: 10),
              ...analysis.restores.map(
                (r) => _buildRestoreCard(r, colors),
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('🗑️ قربانی میشه',
                  const Color(0xFFF59E0B), colors),
              const SizedBox(height: 10),
              ...analysis.drops.map(
                (d) => _buildDropCard(d, colors),
              ),
              if (analysis.pending.isNotEmpty) ...[
                const SizedBox(height: 20),
                _buildSectionTitle('⏰ نیاز به تصمیم دستی',
                    colors.textTertiary, colors),
                const SizedBox(height: 10),
                ...analysis.pending.map(
                  (p) => _buildPendingCard(p, colors),
                ),
              ],
              const SizedBox(height: 24),
              _buildApplyButton(context, colors),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required double restoreHours,
    required double dropHours,
    required AppColors colors,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.gradientStart.withOpacity(0.1),
            colors.gradientEnd.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.gradientStart.withOpacity(0.25),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🧠', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Text(
                'تحلیل هوشمند',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildStatRow('✅ بازگردانی', '${restoreHours.toStringAsFixed(1)} ساعت',
              const Color(0xFF10B981), colors),
          const SizedBox(height: 8),
          _buildStatRow('🗑️ قربانی', '${dropHours.toStringAsFixed(1)} ساعت',
              const Color(0xFFF59E0B), colors),
          const SizedBox(height: 8),
          _buildStatRow('📊 تعداد واحد', '${analysis.affectedUnits.length} واحد',
              colors.gradientStart, colors),
        ],
      ),
    );
  }

  Widget _buildStatRow(
    String label,
    String value,
    Color color,
    AppColors colors,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String text, Color color, AppColors colors) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildRestoreCard(CatchupDecision r, AppColors colors) {
    final from = PersianDate.fromDateTime(r.missedOriginalDate!);
    final to = PersianDate.fromDateTime(r.targetDate!);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF10B981).withOpacity(0.3),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.unitName,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'از ${from.shortFormatted} → به ${to.shortFormatted}',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'یادگیری ${_persian(r.partNumber)}',
            style: TextStyle(
              fontSize: 10,
              color: const Color(0xFF10B981),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropCard(CatchupDecision d, AppColors colors) {
    final date = PersianDate.fromDateTime(d.droppedOriginalDate!);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFF59E0B).withOpacity(0.3),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.unitName,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date.shortFormatted,
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'یادگیری ${_persian(d.partNumber)}',
            style: TextStyle(
              fontSize: 10,
              color: const Color(0xFFF59E0B),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingCard(CatchupDecision p, AppColors colors) {
    final date = PersianDate.fromDateTime(p.missedOriginalDate!);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.border,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.access_time_rounded,
              size: 16, color: colors.textTertiary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${p.unitName} — ${date.shortFormatted}',
              style: TextStyle(
                fontSize: 12,
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplyButton(BuildContext context, AppColors colors) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [colors.gradientStart, colors.gradientEnd],
          ),
          boxShadow: [
            BoxShadow(
              color: colors.gradientStart.withOpacity(0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: const Text(
            'اعمال جبران هوشمند',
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

  String _persian(int n) {
    const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }
}