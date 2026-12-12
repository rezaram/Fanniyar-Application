import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'main.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Spacer(),

                // ============ لوگوی فنی‌یار ============
                // ============ لوگوی فنی‌یار ============
Container(
  width: 170,
  height: 170,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(40),
    color: colors.cardBackground,
    boxShadow: [
      BoxShadow(
        color: colors.gradientStart.withOpacity(0.25),
        blurRadius: 40,
        offset: const Offset(0, 15),
        spreadRadius: -5,
      ),
      BoxShadow(
        color: Colors.black.withOpacity(0.08),
        blurRadius: 25,
        offset: const Offset(0, 10),
        spreadRadius: -5,
      ),
    ],
  ),
  child: ClipRRect(
    borderRadius: BorderRadius.circular(40),
    child: Transform.scale(
      scale: 1.25,
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.cover,
      ),
    ),
  ),
),

                const SizedBox(height: 32),

                // ============ عنوان ============
                Text(
                  'به فنی‌یار خوش اومدی! 🎓',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                    height: 1.3,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'دستیار هوشمند دانش‌آموزان فنی و حرفه‌ای',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 24),

                // ============ کارت ویژگی‌ها ============
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: colors.border.withOpacity(0.6),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ۱. برنامه‌ی شخصی
                      _buildFeatureRow(
                        context,
                        icon: Icons.calendar_today_rounded,
                        color: const Color(0xFF3B82F6),
                        title: 'برنامه‌ی شخصی',
                        subtitle: 'یه برنامه‌ی درسی، دقیقاً متناسب با تو',
                      ),
                      const SizedBox(height: 14),

                      // ۲. ثبت مطالعه
                      _buildFeatureRow(
                        context,
                        icon: Icons.timer_rounded,
                        color: const Color(0xFF10B981),
                        title: 'ثبت مطالعه',
                        subtitle: 'ساعت مطالعه‌ت رو ثبت کن، پیشرفتت رو ببین',
                      ),
                      const SizedBox(height: 14),

                      // ۳. پیشرفت درسی
                      _buildFeatureRow(
                        context,
                        icon: Icons.insights_rounded,
                        color: const Color(0xFFF59E0B),
                        title: 'پیشرفت درسی',
                        subtitle: 'دقیقاً بدونی کجای برنامه‌ت هستی',
                      ),
                      const SizedBox(height: 14),

                      // ۴. دستیار هوشمند (آخر)
                      _buildFeatureRow(
                        context,
                        icon: Icons.smart_toy_rounded,
                        color: const Color(0xFF8B5CF6),
                        title: 'دستیار هوشمند',
                        subtitle: 'می‌تونی باهاش حرف بزنی، بدون محدودیت',
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // ============ دکمه ============
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: [colors.gradientStart, colors.gradientEnd],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colors.gradientStart.withOpacity(0.4),
                          blurRadius: 25,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'بزن بریم',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============ ردیف ویژگی ============
  Widget _buildFeatureRow(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    final colors = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // آیکون (سمت راست در RTL)
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 14),
        // متن
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.textTertiary,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}