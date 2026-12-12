import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app_colors.dart';
import '../../../app_theme.dart';
import '../services/flashcard_progress_db.dart';
import '../services/flashcard_service.dart';
import 'flashcard_session_screen.dart';

class FlashcardHomeScreen extends StatefulWidget {
  const FlashcardHomeScreen({super.key});

  @override
  State<FlashcardHomeScreen> createState() => _FlashcardHomeScreenState();
}

class _FlashcardHomeScreenState extends State<FlashcardHomeScreen> {
  final Set<String> _selected = {'technical'};
  int _mastered = 0;
  int _unknown = 0;

  static const _categories = [
    _Cat('technical', 'تخصصی', 'شبکه، نرم‌افزار، حسابداری',
        Icons.terminal_rounded, Color(0xFF3B82F6)),
    _Cat('foundation', 'پایه', 'ریاضی، فیزیک، شیمی',
        Icons.functions_rounded, Color(0xFFA855F7)),
    _Cat('general', 'عمومی', 'دینی، فارسی، عربی، زبان',
        Icons.menu_book_rounded, Color(0xFFF59E0B)),
    _Cat('non_technical', 'غیرفنی', 'اخلاق، کارآفرینی',
        Icons.handshake_rounded, Color(0xFF10B981)),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

     Future<void> _load() async {
    final mastered =
        await FlashcardProgressDb.instance.countByStatus('mastered');
    final review =
        await FlashcardProgressDb.instance.countReview();

    if (!mounted) return;
    setState(() {
      _mastered = mastered;
      _unknown = review;
    });
  }

  String _toFa(int n) {
    const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }

  bool get _allSelected => _selected.length == _categories.length;

  void _toggleAll() {
    HapticFeedback.lightImpact();
    setState(() {
      if (_allSelected) {
        _selected.clear();
      } else {
        _selected.addAll(_categories.map((c) => c.key));
      }
    });
  }

  Future<void> _start() async {
    if (_selected.isEmpty) return;
    HapticFeedback.mediumImpact();

    FlashcardService.clearResetFlag();

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardSessionScreen(
          categories: _selected.toList(),
        ),
      ),
    );

    if (!mounted) return;
    if (FlashcardService.didReset) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '🎉 همه‌ی کارت‌ها رو بلد شدی! از اول شروع کردیم',
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
      FlashcardService.clearResetFlag();
    }

    _load();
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
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    // ─── آمار کوتاه ───
                    if (_mastered > 0 || _unknown > 0) ...[
                      _buildStatsBar(colors),
                      const SizedBox(height: 18),
                    ],

                    // ─── header + انتخاب همه ───
                    Row(
                      children: [
                        Text(
                          'دسته‌بندی رو انتخاب کن',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textTertiary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: _toggleAll,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: colors.gradientStart
                                  .withOpacity(0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _allSelected
                                      ? Icons.remove_done_rounded
                                      : Icons.done_all_rounded,
                                  size: 12,
                                  color: colors.gradientStart,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _allSelected
                                      ? 'حذف همه'
                                      : 'انتخاب همه',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: colors.gradientStart,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ─── گرید دسته‌ها ───
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: 0.95,
                      ),
                      itemCount: _categories.length,
                      itemBuilder: (_, i) {
                        final c = _categories[i];
                        return _buildCategoryCard(c);
                      },
                    ),
                  ],
                ),
              ),
              _buildBottomCTA(colors),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  AppBar کاستوم
  // ═══════════════════════════════════════════
  Widget _buildAppBar(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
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
                  'فلش‌کارت',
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
                      'حفظیات رو مرور کن',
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

  // ═══════════════════════════════════════════
  //  نوار آمار کوتاه
  // ═══════════════════════════════════════════
  Widget _buildStatsBar(AppColors colors) {
    final total = _mastered + _unknown;
    final percent = total == 0 ? 0 : ((_mastered / total) * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.gradientStart.withOpacity(0.15),
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.gradientStart.withOpacity(0.1),
            ),
            child: Center(
              child: Text(
                '${_toFa(percent)}٪',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: colors.gradientStart,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _statInline(
                    colors: colors,
                    icon: Icons.check_circle_rounded,
                    label: 'بلد بودم',
                    value: _mastered,
                    color: const Color(0xFF10B981),
                  ),
                ),
                Container(
                  width: 1,
                  height: 22,
                  color: colors.border.withOpacity(0.4),
                ),
                Expanded(
                  child: _statInline(
                    colors: colors,
                    icon: Icons.schedule_rounded,
                    label: 'نوبت مرور',
                    value: _unknown,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statInline({
    required AppColors colors,
    required IconData icon,
    required String label,
    required int value,
    required Color color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(
          _toFa(value),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: colors.textTertiary,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════
  //  🎯 کارت دسته
  // ═══════════════════════════════════════════
  Widget _buildCategoryCard(_Cat cat) {
    final selected = _selected.contains(cat.key);
    final colors = context.colors;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          selected ? _selected.remove(cat.key) : _selected.add(cat.key);
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: cat.color,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: cat.color.withOpacity(selected ? 0.45 : 0.3),
              blurRadius: selected ? 22 : 16,
              offset: const Offset(0, 8),
            ),
          ],
          border: selected
              ? Border.all(color: Colors.white, width: 2.5)
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              // دایره‌ی تزئینی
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

              // محتوا
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── ردیف بالا ───
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            cat.icon,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const Spacer(),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.white
                                : Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.5),
                              width: 1.5,
                            ),
                          ),
                          child: selected
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: cat.color,
                                )
                              : null,
                        ),
                      ],
                    ),
                    const Spacer(),

                    // ─── عنوان ───
                    Text(
                      cat.title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // ─── زیرعنوان ───
                    Text(
                      cat.subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white.withOpacity(0.85),
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // ─── درپوش محو ───
              if (!selected)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.background.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  🚀 CTA پایین
  // ═══════════════════════════════════════════
  Widget _buildBottomCTA(AppColors colors) {
    final enabled = _selected.isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(
          top: BorderSide(
            color: colors.border.withOpacity(0.3),
            width: 1,
          ),
        ),
      ),
      child: GestureDetector(
        onTap: enabled ? _start : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: enabled
                ? colors.gradientStart
                : colors.gradientStart.withOpacity(0.25),
            borderRadius: BorderRadius.circular(16),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: colors.gradientStart.withOpacity(0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.play_arrow_rounded,
                size: 20,
                color: Colors.white.withOpacity(enabled ? 1 : 0.6),
              ),
              const SizedBox(width: 6),
              Text(
                enabled
                    ? 'شروع جلسه (۱۰ کارت)'
                    : 'حداقل یه دسته انتخاب کن',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white.withOpacity(enabled ? 1 : 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════
//  مدل داخلی دسته
// ═══════════════════════════════════════════
class _Cat {
  final String key;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _Cat(this.key, this.title, this.subtitle, this.icon, this.color);
}