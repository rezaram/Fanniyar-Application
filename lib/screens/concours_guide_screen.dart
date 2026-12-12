import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_theme.dart';
import '../curriculum.dart';

class ConcoursGuideScreen extends StatelessWidget {
  const ConcoursGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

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
            'راهنمای کنکور فنی',
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ============ هدر ============
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.gradientStart.withOpacity(0.1),
                      colors.gradientEnd.withOpacity(0.1),
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: colors.gradientStart.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: colors.gradientStart.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: colors.gradientStart,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'هر چیزی که باید بدونی',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'یه راهنمای ساده و کامل',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ============ سکشن‌ها ============
              _buildSection(
                context,
                icon: Icons.school_rounded,
                iconColor: const Color(0xFF8B5CF6),
                title: 'کنکور فنی چیه؟',
                content:
                    'یه آزمون سراسریه که برای ورود به مقطع کاردانی دانشگاه ملی مهارت (فنی و حرفه‌ای سابق) برگزار می‌شه.\n\nمخصوص دانش‌آموزای شاخه‌ی فنی و حرفه‌ای و کاردانش که می‌خوان ادامه تحصیل بدن.',
              ),
              const SizedBox(height: 12),

              _buildSection(
                context,
                icon: Icons.build_rounded,
                iconColor: const Color(0xFF10B981),
                title: 'کدوم رشته‌ها کنکور دارن؟',
                content:
                    'فقط ۵ رشته:\n\n• کامپیوتر (شبکه و نرم‌افزار)\n• حسابداری\n• الکتروتکنیک\n• مکانیک خودرو\n• تربیت بدنی\n\nبقیه‌ی رشته‌ها بدون کنکور و بر اساس معدل دیپلم پذیرش می‌شن.',
              ),
              const SizedBox(height: 12),

              // ═══ 🆕 درس‌ها و ضرایب (کامل) ═══
              const _SubjectsAndCoefficientsSection(),
              const SizedBox(height: 12),

              _buildSection(
                context,
                icon: Icons.timer_outlined,
                iconColor: const Color(0xFFF97316),
                title: 'شرایط آزمون',
                content:
                    '• ۱۵۵ سوال در ۱۸۰ دقیقه\n• نمره منفی داره — با شک نزنید\n• ثبت‌نام: اردیبهشت از سایت سنجش\n• زمان برگزاری: مرداد یا شهریور',
              ),
              const SizedBox(height: 12),

              _buildSection(
                context,
                icon: Icons.location_city_rounded,
                iconColor: const Color(0xFF6366F1),
                title: 'دانشگاه ملی مهارت',
                content:
                    'دانشگاه دولتی مخصوص فنی و حرفه‌ای‌ها\n\n• بیش از ۲۰۰ دانشکده در ۳۰ استان\n• مقطع کاردانی پیوسته (۲ سال)\n• شریعتی تهران، منتظری مشهد و...',
              ),
              const SizedBox(height: 12),
              _buildSection(
                context,
                icon: Icons.school_outlined,
                iconColor: const Color(0xFF6366F1),
                title: 'دانشگاه آزاد',
                content:
                    'بدون کنکور پذیرش می‌کنه.\n\n• پذیرش فقط با معدل دیپلم\n• شهریه‌ی پرداختی\n• کاردانی و کارشناسی',
              ),
              const SizedBox(height: 20),

              // ============ نکته‌ی پایانی ============
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.gradientStart.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colors.gradientStart.withOpacity(0.15),
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.gradientStart.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.tips_and_updates_rounded,
                        size: 16,
                        color: colors.gradientStart,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'اگه می‌خوای رتبه‌ی خوب بیاری، روی دروس تخصصی (ضریب ۱۲) تمرکز کن. مهم‌ترین بخش کنکوره.',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                          height: 1.7,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============ یه سکشن ============
  Widget _buildSection(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
    Widget? child,
  }) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.border.withOpacity(0.6),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          if (content.isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 46),
              child: Text(
                content,
                style: TextStyle(
                  fontSize: 12.5,
                  color: colors.textSecondary,
                  height: 1.8,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          if (child != null) ...[
            const SizedBox(height: 12),
            child,
          ],
        ],
      ),
    );
  }
}

// ==========================================================
//          🆕 بخش درس‌ها و ضرایب (کامل)
// ==========================================================
class _SubjectsAndCoefficientsSection extends StatefulWidget {
  const _SubjectsAndCoefficientsSection();

  @override
  State<_SubjectsAndCoefficientsSection> createState() =>
      _SubjectsAndCoefficientsSectionState();
}

class _SubjectsAndCoefficientsSectionState
    extends State<_SubjectsAndCoefficientsSection> {
  String _field = 'شبکه و نرم‌افزار';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadField();
  }

  Future<void> _loadField() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _field = prefs.getString('field') ?? 'شبکه و نرم‌افزار';
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const SizedBox.shrink();
    }

    final allLessons = getLessonsForField(_field);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.colors.border.withOpacity(0.6),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============ هدر ============
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF06B6D4).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.list_alt_rounded,
                  color: Color(0xFF06B6D4),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'درس‌ها و ضرایب',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: context.colors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'رشته: $_field',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: context.colors.textTertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ============ دسته‌ی تخصصی ============
          _buildGroupBlock(
            context,
            icon: '🔧',
            title: 'تخصصی',
            subtitle: 'مهم‌ترین بخش کنکور',
            coefficient: 12,
            color: const Color(0xFFEF4444),
            lessons: allLessons
                .where((l) => l.group == LessonGroup.technical)
                .map((l) => l.bookName)
                .toList(),
          ),
          const SizedBox(height: 10),

          // ============ دسته‌ی پایه ============
          _buildGroupBlock(
            context,
            icon: '📖',
            title: 'پایه',
            subtitle: 'ریاضی، فیزیک، شیمی',
            coefficient: 6,
            color: const Color(0xFF10B981),
            lessons: allLessons
                .where((l) => l.group == LessonGroup.basic)
                .map((l) => l.bookName)
                .toList(),
          ),
          const SizedBox(height: 10),

          // ============ دسته‌ی عمومی ============
          _buildGroupBlock(
            context,
            icon: '📚',
            title: 'عمومی',
            subtitle: 'فارسی، عربی، دینی، زبان',
            coefficient: 3,
            color: const Color(0xFF06B6D4),
            lessons: allLessons
                .where((l) => l.group == LessonGroup.general)
                .map((l) => l.bookName)
                .toList(),
          ),
          const SizedBox(height: 10),

          // ============ دسته‌ی غیرفنی ============
          _buildGroupBlock(
            context,
            icon: '🎨',
            title: 'غیرفنی',
            subtitle: 'اخلاق، کارآفرینی',
            coefficient: 3,
            color: const Color(0xFFF59E0B),
            lessons: allLessons
                .where((l) => l.group == LessonGroup.nonTechnical)
                .map((l) => l.bookName)
                .toList(),
          ),
        ],
      ),
    );
  }

  // ============ بلوک یک گروه ============
  Widget _buildGroupBlock(
    BuildContext context, {
    required String icon,
    required String title,
    required String subtitle,
    required int coefficient,
    required Color color,
    required List<String> lessons,
  }) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withOpacity(0.25),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============ هدر گروه ============
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: color,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              // بج ضریب
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: color.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'ضریب',
                      style: TextStyle(
                        fontSize: 9,
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$coefficient',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: color,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ============ لیست درس‌ها ============
          if (lessons.isEmpty)
            Text(
              'بدون درس',
              style: TextStyle(
                fontSize: 11,
                color: colors.textTertiary,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            ...lessons.map((name) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 5, left: 6),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}