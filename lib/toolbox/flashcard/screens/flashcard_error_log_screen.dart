import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app_colors.dart';
import '../../../app_theme.dart';
import '../../../quiz/utils/smart_text.dart';
import '../services/flashcard_progress_db.dart';
import '../services/flashcard_service.dart';

class FlashcardErrorLogScreen extends StatefulWidget {
  const FlashcardErrorLogScreen({super.key});

  @override
  State<FlashcardErrorLogScreen> createState() =>
      _FlashcardErrorLogScreenState();
}

class _FlashcardErrorLogScreenState
    extends State<FlashcardErrorLogScreen> {
  List<Flashcard> _cards = [];
  bool _loading = true;
  final Set<int> _expanded = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

   Future<void> _load() async {
    final pairs = await FlashcardProgressDb.instance
        .getUnknownPairs(limit: 200);
    debugPrint('📋 DB has ${pairs.length} unknown pairs:');
    for (final p in pairs) {
      debugPrint('   → ${p.category}|${p.cardId}');
    }

    final cards = await FlashcardService.fetchUnknownCards();
    debugPrint('🎴 After fetch: ${cards.length} cards');

    if (!mounted) return;
    setState(() {
      _cards = cards;
      _loading = false;
    });
  }

   Future<void> _resolve(Flashcard card) async {
    HapticFeedback.mediumImpact();
    // فقط از دفترچه حذف می‌شه — توی فلش‌کارت می‌مونه
    await FlashcardProgressDb.instance
        .markReviewed(card.id, card.category);
    setState(() {
      _cards.removeWhere((c) => c.id == card.id);
      _expanded.remove(card.id);
    });
  }

  void _toggleExpand(int id) {
    HapticFeedback.selectionClick();
    setState(() {
      _expanded.contains(id)
          ? _expanded.remove(id)
          : _expanded.add(id);
    });
  }

  String _toFa(int n) {
    const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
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
                            color: colors.gradientStart))
                    : _cards.isEmpty
                        ? _buildEmpty(colors)
                        : _buildList(colors),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
                  'دفترچه غلط‌ها',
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
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_toFa(_cards.length)} کارت برای مرور',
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

  Widget _buildEmpty(AppColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('🎉', style: TextStyle(fontSize: 40)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'غلطی نداری!',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'همه‌ی کارت‌های سخت رو یاد گرفتی',
              style: TextStyle(
                fontSize: 12,
                color: colors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(AppColors colors) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      itemCount: _cards.length,
      itemBuilder: (_, i) {
        final card = _cards[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _buildErrorCard(colors, card),
        );
      },
    );
  }

  Widget _buildErrorCard(AppColors colors, Flashcard card) {
    final isExpanded = _expanded.contains(card.id);
    final cat = FlashcardService.categoryLabel(card.category);

    return GestureDetector(
      onTap: () => _toggleExpand(card.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isExpanded
                ? const Color(0xFFEF4444).withOpacity(0.35)
                : colors.border.withOpacity(0.35),
            width: isExpanded ? 1.5 : 1.1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444)
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.error_rounded,
                                size: 10,
                                color: Color(0xFFEF4444),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'حل‌نشده',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFEF4444),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          cat,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: colors.textTertiary,
                          ),
                        ),
                        const Spacer(),
                        AnimatedRotation(
                          duration: const Duration(milliseconds: 200),
                          turns: isExpanded ? 0.5 : 0,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: colors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SmartText(
                      text: card.question,
                      baseStyle: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                        height: 1.7,
                      ),
                      mathFontSize: 13.5,
                      scrollable: false,
                    ),
                  ],
                ),
              ),

              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                child: isExpanded
                    ? _buildExpanded(colors, card)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpanded(AppColors colors, Flashcard card) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withOpacity(0.05),
        border: Border(
          top: BorderSide(
            color: colors.border.withOpacity(0.3),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 10,
                      color: Colors.white,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'پاسخ',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  card.lessonTitle,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: colors.textTertiary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SmartText(
            text: card.answer,
            baseStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
              height: 1.8,
            ),
            mathFontSize: 13,
            scrollable: false,
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => _resolve(card),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10B981).withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.check_rounded,
                      size: 16, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'یاد گرفتم — حل شد',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}