import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_theme.dart';
import '../data/quotes.dart';

class MotivationalQuote extends StatelessWidget {
  const MotivationalQuote({super.key});

  /// ⚡ انتخاب نقل‌قول بر اساس روز سال
  Quote get _todayQuote {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    return allQuotes[dayOfYear % allQuotes.length];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quote = _todayQuote;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.gradientStart.withOpacity(isDark ? 0.08 : 0.05),
            colors.gradientEnd.withOpacity(isDark ? 0.08 : 0.05),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.gradientStart.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // علامت نقل‌قول
          Icon(
            Icons.format_quote_rounded,
            color: colors.gradientStart.withOpacity(0.4),
            size: 28,
          ),
          const SizedBox(height: 6),
          // متن
          Text(
            quote.text,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              color: colors.textPrimary,
              height: 1.8,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          // نویسنده
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '— ${quote.author}',
              style: TextStyle(
                fontSize: 11.5,
                color: colors.textTertiary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}