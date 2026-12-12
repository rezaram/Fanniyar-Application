import 'package:flutter/material.dart';

import '../../app_colors.dart';
import '../../app_theme.dart';
import '../services/quiz_db_service.dart';
import 'lesson_picker_screen.dart';

class CategoryPickerScreen extends StatefulWidget {
  final String userField;
  const CategoryPickerScreen({super.key, required this.userField});

  @override
  State<CategoryPickerScreen> createState() => _CategoryPickerScreenState();
}

class _CategoryItem {
  final String key;
  final String title;
  final String subtitle;
  final String table;
  final int coefficient;
  final IconData icon;
  final Color color;
  int count;

  _CategoryItem({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.table,
    required this.coefficient,
    required this.icon,
    required this.color,
    this.count = 0,
  });

  /// 🆕 آیا برای این رشته، این دسته در دسترسه؟
  bool isAvailableFor(String userField) {
    // حسابداری: دسته‌ی تخصصی در دسترس نیست
    if (userField == 'حسابداری' && key == 'technical') {
      return false;
    }
    return true;
  }
}

class _CategoryPickerScreenState extends State<CategoryPickerScreen> {
  bool _loading = true;
  final List<_CategoryItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = [
      _CategoryItem(
        key: 'technical',
        title: 'تخصصی',
        subtitle: 'شبکه و نرم‌افزار',
        table: QuizDbService.tableTechnical,
        coefficient: 12,
        icon: Icons.terminal_rounded,
        color: const Color(0xFF3B82F6),
      ),
      _CategoryItem(
        key: 'foundation',
        title: 'پایه',
        subtitle: 'ریاضی، فیزیک، شیمی',
        table: QuizDbService.tableFoundation,
        coefficient: 6,
        icon: Icons.functions_rounded,
        color: const Color(0xFFA855F7),
      ),
      _CategoryItem(
        key: 'general',
        title: 'عمومی',
        subtitle: 'دینی، فارسی، عربی',
        table: QuizDbService.tableGeneral,
        coefficient: 3,
        icon: Icons.menu_book_rounded,
        color: const Color(0xFFF59E0B),
      ),
      _CategoryItem(
        key: 'non_technical',
        title: 'غیرفنی',
        subtitle: 'اخلاق، کارآفرینی',
        table: QuizDbService.tableNonTechnical,
        coefficient: 3,
        icon: Icons.handshake_rounded,
        color: const Color(0xFF10B981),
      ),
    ];

    final db = QuizDbService.instance;
    for (final item in all) {
      try {
        item.count = await db.countByCategory(item.table);
      } catch (_) {
        item.count = 0;
      }
    }

    if (!mounted) return;
    setState(() {
      _items
        ..clear()
        ..addAll(all);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(colors),
              Expanded(
                child: _loading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: colors.gradientStart,
                        ),
                      )
                    : _items.isEmpty
                        ? _buildEmpty(colors)
                        : GridView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              12,
                              20,
                              40,
                            ),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.95,
                            ),
                            itemCount: _items.length,
                            itemBuilder: (_, i) =>
                                _buildCategoryCard(_items[i], i),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  //                        AppBar
  // ==========================================================
  Widget _buildAppBar(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_forward_rounded,
              color: colors.textPrimary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'آزمون درسی',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 20,
                      height: 2,
                      decoration: BoxDecoration(
                        color: colors.gradientStart,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'دسته‌بندی رو انتخاب کن',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //                        Empty
  // ==========================================================
  Widget _buildEmpty(AppColors colors) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_rounded,
            size: 60,
            color: colors.iconInactive,
          ),
          const SizedBox(height: 12),
          Text(
            'هنوز سوالی موجود نیست',
            style: TextStyle(fontSize: 14, color: colors.textTertiary),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //                  کارت دسته‌بندی (grid)
  // ==========================================================
  Widget _buildCategoryCard(_CategoryItem item, int index) {
    final isAvailable = item.isAvailableFor(widget.userField);

    return GestureDetector(
      onTap: () {
        if (!isAvailable) {
          _showNotAvailableDialog(item);
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LessonPickerScreen(
              categoryKey: item.key,
              table: item.table,
              categoryTitle: item.title,
            ),
          ),
        );
      },
      child: Opacity(
        opacity: isAvailable ? 1.0 : 0.55,
        child: Container(
          decoration: BoxDecoration(
            color: item.color,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: item.color.withOpacity(isAvailable ? 0.35 : 0.15),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                // دایره‌ی تزئینی گوشه
                Positioned(
                  right: -30,
                  top: -30,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.08),
                    ),
                  ),
                ),
                Positioned(
                  left: -20,
                  bottom: -20,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.06),
                    ),
                  ),
                ),

                // 🆕 بج «به‌زودی» برای دسته‌های غیرفعال
                if (!isAvailable)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.lock_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'به‌زودی',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // محتوا
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // آیکون بالا
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          item.icon,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const Spacer(),

                      // عنوان
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.6,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // زیرعنوان
                      Text(
                        item.subtitle,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Colors.white.withOpacity(0.85),
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),

                      // بج‌ها
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          children: [
                            // تعداد سوال
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.22),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${item.count} سوال',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // ضریب
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'ضریب ${item.coefficient}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: item.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
  //          🆕 دیالوگ «به‌زودی» برای دسته‌های غیرفعال
  // ==========================================================
  void _showNotAvailableDialog(_CategoryItem item) {
    final colors = context.colors;

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.construction_rounded,
                  color: item.color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'به‌زودی!',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'بخش تخصصی برای رشته‌ی حسابداری',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'با عرض پوزش، سوالات تخصصی حسابداری هنوز آماده نشده. '
                'به‌زودی این بخش اضافه می‌شه و می‌تونی ازش استفاده کنی. 🚀',
                style: TextStyle(
                  fontSize: 12.5,
                  color: colors.textSecondary,
                  height: 1.7,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: TextButton.styleFrom(
                backgroundColor: colors.gradientStart.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
              ),
              child: Text(
                'باشه',
                style: TextStyle(
                  color: colors.gradientStart,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}