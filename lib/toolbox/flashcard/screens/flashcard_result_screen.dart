import 'package:flutter/material.dart';
import '../../../app_colors.dart';
import '../../../app_theme.dart';
import '../services/flashcard_service.dart';
import 'flashcard_session_screen.dart';

class FlashcardResultScreen extends StatelessWidget {
  final List<Flashcard> known;
  final List<Flashcard> unknown;
  final List<String> categories;

  const FlashcardResultScreen({
    super.key,
    required this.known,
    required this.unknown,
    required this.categories,
  });

  String _toFa(int n) {
    const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = known.length + unknown.length;
    final percent =
        total == 0 ? 0 : ((known.length / total) * 100).round();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.close_rounded, color: colors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            '🎉 نتیجه',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colors.gradientStart.withOpacity(0.25),
                  width: 1.2,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    '${_toFa(percent)}٪',
                    style: TextStyle(
                      fontSize: 46,
                      fontWeight: FontWeight.w900,
                      color: colors.gradientStart,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'از ${_toFa(total)} کارت',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _stat(
                          colors: colors,
                          label: 'بلد بودم',
                          value: known.length,
                          color: const Color(0xFF10B981),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _stat(
                          colors: colors,
                          label: 'بلد نبودم',
                          value: unknown.length,
                          color: const Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            if (unknown.isNotEmpty) ...[
              Text(
                '📌 اینا رو مرور کن (جلسه‌ی بعد دوباره میان):',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ...unknown.map((c) => _unknownCard(colors, c)),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Text('🎉', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'همه رو درست زدی! ادامه بده 💪',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _actionButton(
                    colors: colors,
                    label: 'جلسه‌ی جدید',
                    primary: true,
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FlashcardSessionScreen(
                            categories: categories,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _actionButton(
                    colors: colors,
                    label: 'برگشت',
                    primary: false,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat({
    required AppColors colors,
    required String label,
    required int value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            _toFa(value),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: color,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _unknownCard(AppColors colors, Flashcard c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFF59E0B).withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            c.question,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            c.answer,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF10B981),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required AppColors colors,
    required String label,
    required bool primary,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: primary ? colors.gradientStart : colors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: primary
              ? null
              : Border.all(
                  color: colors.border.withOpacity(0.5), width: 1),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: primary ? Colors.white : colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}