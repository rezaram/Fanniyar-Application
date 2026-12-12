import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../models/study_technique.dart';
import '../pomodoro/screens/pomodoro_screen.dart';
import '../notebook/screens/notebooks_screen.dart';
import '../flashcard/screens/flashcard_home_screen.dart';
import '../flashcard/screens/flashcard_error_log_screen.dart';
/// 📚 صفحه‌ی جزئیات تکنیک
class TechniqueDetailScreen extends StatelessWidget {
  final StudyTechnique technique;

  const TechniqueDetailScreen({super.key, required this.technique});

  @override
   Widget build(BuildContext context) {
    final colors = context.colors;
    final isPomodoro = technique.id == 'pomodoro';
    final isCornell = technique.id == 'cornell';
    final isActiveRecall = technique.id == 'active_recall';
    final isSpacedRepetition = technique.id == 'spaced_repetition';
    final isErrorAnalysis = technique.id == 'error_analysis';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_forward_rounded,
              color: colors.textPrimary,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ═══ Hero ═══
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            colors.gradientStart.withOpacity(0.15),
                            colors.gradientEnd.withOpacity(0.15),
                          ],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: colors.gradientStart.withOpacity(0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          technique.emoji,
                          style: const TextStyle(fontSize: 40),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      technique.title,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: colors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      technique.subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildBadge(context, Icons.timer_outlined,
                            technique.duration),
                        const SizedBox(width: 8),
                        _buildBadge(context,
                            Icons.signal_cellular_alt_rounded,
                            technique.level),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ═══ هدف ═══
              _buildSection(
                context,
                emoji: '🎯',
                title: 'هدف',
                child: Text(
                  technique.goal,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textSecondary,
                    height: 1.7,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // ═══ توضیح ═══
              _buildSection(
                context,
                emoji: '📖',
                title: 'توضیح',
                child: Text(
                  technique.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textSecondary,
                    height: 1.8,
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // ═══ چرا مفیده ═══
              _buildSection(
                context,
                emoji: '✨',
                title: 'چرا مفیده؟',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: technique.benefits
                      .map((b) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(
                                      top: 6, left: 8),
                                  child: Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: colors.gradientStart,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    b,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: colors.textSecondary,
                                      height: 1.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 22),

              // ═══ مراحل ═══
              _buildSection(
                context,
                emoji: '📋',
                title: 'مراحل',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < technique.steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: colors.gradientStart
                                    .withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: colors.gradientStart,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  technique.steps[i],
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.textSecondary,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // ═══ نکته ═══
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.gradientStart.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colors.gradientStart.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('💡', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        technique.tip,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.textPrimary,
                          height: 1.7,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ═══════════════════════════════════════════
              //  🎯 بنر ابزار — آخر صفحه
              // ═══════════════════════════════════════════
              if (isPomodoro) ...[
                const SizedBox(height: 22),
                _buildToolBanner(
                  context: context,
                  emoji: '⏱',
                  title: 'تایمر پومودورو',
                  subtitle: 'همین الان با تایمر شروع کن',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PomodoroScreen(),
                      ),
                    );
                  },
                ),
              ] else if (isCornell) ...[
                const SizedBox(height: 22),
                _buildToolBanner(
                  context: context,
                  emoji: '📓',
                  title: 'دفترچه یادداشت',
                  subtitle: 'اولین یادداشت کورنل رو بساز',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotebooksScreen(),
                      ),
                    );
                  },
                ),
              ] else if (isActiveRecall) ...[
                const SizedBox(height: 22),
                _buildToolBanner(
                  context: context,
                  emoji: '🎴',
                  title: 'با فلش‌کارت تمرین کن',
                  subtitle: 'سوال بپرس، از ذهنت جواب بده',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FlashcardHomeScreen(),
                      ),
                    );
                  },
                ),
              ] else if (isSpacedRepetition) ...[
                const SizedBox(height: 22),
                _buildToolBanner(
                  context: context,
                  emoji: '🎴',
                  title: 'مرور فاصله‌دار',
                  subtitle: 'کارت‌های سخت رو دوباره مرور کن',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FlashcardHomeScreen(),
                      ),
                    );
                  },
                ),
              ] else if (isErrorAnalysis) ...[
                const SizedBox(height: 22),
                _buildToolBanner(
                  context: context,
                  emoji: '❌',
                  title: 'دفترچه غلط‌ها',
                  subtitle: 'اشتباهاتت رو یه جا ببین و حل کن',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const FlashcardErrorLogScreen(),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
  // ═══════════════════════════════════════════
  //  🎯 بنر ابزار (استایل مشترک)
  // ═══════════════════════════════════════════
  Widget _buildToolBanner({
    required BuildContext context,
    required String emoji,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.gradientStart.withOpacity(0.25),
            width: 1.1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: colors.gradientStart.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.textTertiary,
                      height: 1.5,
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
    );
  }

  Widget _buildBadge(BuildContext context, IconData icon, String text) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colors.border.withOpacity(0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colors.gradientStart),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String emoji,
    required String title,
    required Widget child,
  }) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}