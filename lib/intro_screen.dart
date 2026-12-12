import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_theme.dart';

class IntroScreen extends StatelessWidget {
  final VoidCallback onContinue;

  const IntroScreen({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============ لوگو ============
                Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.gradientStart, colors.gradientEnd],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: colors.gradientStart.withOpacity(0.35),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                          spreadRadius: -4,
                        ),
                        BoxShadow(
                          color: colors.gradientStart.withOpacity(0.15),
                          blurRadius: 40,
                          offset: const Offset(0, 20),
                          spreadRadius: -8,
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          top: -10,
                          right: -10,
                          child: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white.withOpacity(0.3),
                                  Colors.white.withOpacity(0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.auto_stories_rounded,
                          color: Colors.white,
                          size: 46,
                        ),
                        Positioned(
                          bottom: 10,
                          left: 12,
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white.withOpacity(0.85),
                            size: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ============ عنوان ============
                Center(
                  child: Column(
                    children: [
                      Text(
                        'برنامه‌ت آماده‌ست! 🎉',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: colors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'قبل از شروع، بذار یه چیزایی رو بهت توضیح بدم',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: colors.textTertiary,
                          fontWeight: FontWeight.w600,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // ==========================================================
                //              راهنمای سه نوع جلسه
                // ==========================================================
                _buildSectionTitle('🎯  سه نوع جلسه داری', colors),
                const SizedBox(height: 6),
                Text(
                  'توی برنامه، هر جلسه یکی از این سه نوعه:',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.textTertiary,
                    height: 1.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),

                // ============ کارت یادگیری ============
                _buildTypeCard(
                  colors: colors,
                  icon: '📘',
                  title: 'یادگیری',
                  subtitle: 'اولین بار که یه مطلب جدید رو می‌خونی',
                  description:
                      'هدفش اینه که مفاهیم رو بفهمی. سرعت مهم نیست، درک مهمه.',
                  color: const Color(0xFF8B5CF6),
                ),
                const SizedBox(height: 10),

                // ============ کارت تمرین ============
                _buildTypeCard(
                  colors: colors,
                  icon: '✏️',
                  title: 'تمرین',
                  subtitle: 'بعد از یادگیری، مسئله و تست حل می‌کنی',
                  description:
                      'هدفش اینه که مطلب توی ذهنت تثبیت بشه و بتونی ازش استفاده کنی.',
                  color: const Color(0xFF06B6D4),
                ),
                const SizedBox(height: 10),

                // ============ کارت مرور ============
                _buildTypeCard(
                  colors: colors,
                  icon: '🔄',
                  title: 'مرور',
                  subtitle: 'بعد از چند هفته، دوباره برمی‌گردی سراغش',
                  description:
                      'هدفش اینه که مطلب فراموش نشه. مرور کوتاه ولی منظم، معجزه می‌کنه.',
                  color: const Color(0xFF10B981),
                ),

                const SizedBox(height: 32),

                // ==========================================================
                //              چطور کار می‌کنه
                // ==========================================================
                _buildSectionTitle('📚  چطور کار می‌کنه', colors),
                const SizedBox(height: 14),
                _buildBullet(
                  'هر درس به چند بخش کوچیک تقسیم شده. هر روز یه بخش رو می‌خونی.',
                  colors,
                ),
                const SizedBox(height: 6),
                _buildBullet(
                  'ترتیب پیشنهادی: اول یادگیری، بعد تمرین، آخر مرور.',
                  colors,
                ),
                const SizedBox(height: 6),
                _buildBullet(
                  'هر جلسه رو که تموم کردی، تیک بزن تا پیشرفتت ثبت بشه.',
                  colors,
                ),

                const SizedBox(height: 32),

                // ==========================================================
                //              عقب افتادی
                // ==========================================================
                                  Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('🤝', style: TextStyle(fontSize: 20)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'اگه یه روز نتونستی بخونی؟',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildBullet(
                        'توی صفحه‌ی برنامه، کارت «جلسات عقب‌افتاده» ظاهر می‌شه.',
                        colors,
                        icon: '📌',
                      ),
                      const SizedBox(height: 6),
                      _buildBullet(
                        'با یه لمس، خودکار می‌ره توی نزدیک‌ترین روزی که جا داره.',
                        colors,
                        icon: '🔄',
                      ),
                      const SizedBox(height: 6),
                      _buildBullet(
                        'اگه همه‌جا پر بود، جلسه‌های «تمرین» و «مرور» رو می‌تونی حذف کنی — توی بایگانی ذخیره می‌شن.',
                        colors,
                        icon: '⚖️',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 36),

                // ============ دکمه ============
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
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
                      onPressed: onContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text(
                        'باشه، شروع کنم',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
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

  // ==========================================================
  //              کارت نوع جلسه
  // ==========================================================
  Widget _buildTypeCard({
    required AppColors colors,
    required String icon,
    required String title,
    required String subtitle,
    required String description,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // آیکون
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                icon,
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // متن
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textSecondary,
                    height: 1.6,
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

  Widget _buildSectionTitle(String text, AppColors colors) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w900,
        color: colors.textPrimary,
      ),
    );
  }
  
  Widget _buildBullet(String text, AppColors colors, {String icon = '✓'}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            icon,
            style: TextStyle(
              fontSize: 13,
              color: colors.gradientStart,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: colors.textSecondary,
              height: 1.7,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}