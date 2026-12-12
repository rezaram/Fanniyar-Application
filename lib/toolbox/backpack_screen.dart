import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../app_colors.dart';
import 'screens/study_techniques_screen.dart';
import 'screens/percentage_calculator_screen.dart';
import 'notebook/screens/notebooks_screen.dart';
import 'pomodoro/screens/pomodoro_screen.dart';
import 'flashcard/screens/flashcard_home_screen.dart';
import 'flashcard/screens/flashcard_error_log_screen.dart';

/// 🎒 صفحه‌ی کوله‌پشتی
class BackpackScreen extends StatelessWidget {
  const BackpackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final tools = <_Tool>[
      _Tool(
        icon: Icons.auto_stories_outlined,
        title: 'تکنیک‌های مطالعه',
        subtitle: '۹ تکنیک کاربردی',
        onTap: (ctx) => Navigator.push(
          ctx,
          MaterialPageRoute(builder: (_) => const StudyTechniquesScreen()),
        ),
      ),
      _Tool(
        icon: Icons.style_outlined,
        title: 'فلش‌کارت',
        subtitle: 'حفظیات رو مرور کن',
        onTap: (ctx) => Navigator.push(
          ctx,
          MaterialPageRoute(
              builder: (_) => const FlashcardHomeScreen()),
        ),
      ),
      _Tool(
        icon: Icons.timer_outlined,
        title: 'تایمر پومودورو',
        subtitle: 'تمرکز + استراحت',
        onTap: (ctx) => Navigator.push(
          ctx,
          MaterialPageRoute(builder: (_) => const PomodoroScreen()),
        ),
      ),
      _Tool(
        icon: Icons.error_outline_rounded,
        title: 'دفترچه غلط‌ها',
        subtitle: 'اشتباهاتت رو مرور کن',
        onTap: (ctx) => Navigator.push(
          ctx,
          MaterialPageRoute(
              builder: (_) => const FlashcardErrorLogScreen()),
        ),
      ),
      _Tool(
        icon: Icons.percent_rounded,
        title: 'محاسبه‌گر درصد',
        subtitle: 'با نمره منفی',
        onTap: (ctx) => Navigator.push(
          ctx,
          MaterialPageRoute(
              builder: (_) => const PercentageCalculatorScreen()),
        ),
      ),
      _Tool(
        icon: Icons.edit_note_outlined,
        title: 'دفترچه یادداشت',
        subtitle: 'یادداشت شخصی',
        onTap: (ctx) => Navigator.push(
          ctx,
          MaterialPageRoute(builder: (_) => const NotebooksScreen()),
        ),
      ),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_forward_rounded,
              color: colors.textPrimary,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            '🎒 کوله‌پشتی',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
          centerTitle: true,
        ),
        body: GridView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.65,
          ),
          itemCount: tools.length,
          itemBuilder: (context, i) {
            final t = tools[i];
            return _toolCard(
              colors: colors,
              tool: t,
              onTap: () => t.onTap(context),
            );
          },
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  کارت ابزار (مینیمال)
  // ═══════════════════════════════════════════
  Widget _toolCard({
    required AppColors colors,
    required _Tool tool,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.gradientStart.withOpacity(0.15),
            width: 1.1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              tool.icon,
              size: 26,
              color: colors.gradientStart,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tool.title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tool.subtitle,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: colors.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════
//  مدل داخلی ابزار
// ═══════════════════════════════════════════
class _Tool {
  final IconData icon;
  final String title;
  final String subtitle;
  final void Function(BuildContext ctx) onTap;

  _Tool({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}