import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app_colors.dart';
import '../../../app_theme.dart';
import '../../../quiz/utils/smart_text.dart';
import '../services/flashcard_progress_db.dart';
import '../services/flashcard_service.dart';
import '../widgets/flip_card.dart';
import 'flashcard_result_screen.dart';

class FlashcardSessionScreen extends StatefulWidget {
  final List<String> categories;
  const FlashcardSessionScreen({super.key, required this.categories});

  @override
  State<FlashcardSessionScreen> createState() =>
      _FlashcardSessionScreenState();
}

class _FlashcardSessionScreenState extends State<FlashcardSessionScreen> {
  List<Flashcard> _cards = [];
  int _index = 0;
  bool _loading = true;
  bool _flipped = false;
  final List<Flashcard> _known = [];
  final List<Flashcard> _unknown = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cards = await FlashcardService.fetchSession(
      categories: widget.categories,
      total: 10,
      reviewLimit: 5,
    );
    if (!mounted) return;
    setState(() {
      _cards = cards;
      _loading = false;
    });
  }

  void _flip() {
    HapticFeedback.selectionClick();
    setState(() => _flipped = !_flipped);
  }

  Future<void> _rate(bool known) async {
    HapticFeedback.lightImpact();
    final card = _cards[_index];

    debugPrint('📝 Rate #${_index + 1}: ${card.category}|${card.id} → ${known ? "KNOWN" : "UNKNOWN"}');

    if (known) {
      _known.add(card);
      await FlashcardProgressDb.instance
          .markMastered(card.id, card.category);
    } else {
      _unknown.add(card);
      await FlashcardProgressDb.instance
          .markUnknown(card.id, card.category);
    }

    if (_index + 1 >= _cards.length) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => FlashcardResultScreen(
            known: _known,
            unknown: _unknown,
            categories: widget.categories,
          ),
        ),
      );
    } else {
      setState(() {
        _index++;
        _flipped = false;
      });
    }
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
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.close_rounded, color: colors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: _loading
              ? null
              : Text(
                  '${_toFa(_index + 1)} / ${_toFa(_cards.length)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.textTertiary,
                    letterSpacing: 0.5,
                  ),
                ),
          centerTitle: true,
        ),
        body: _loading
            ? Center(
                child: CircularProgressIndicator(
                    color: colors.gradientStart))
            : _cards.isEmpty
                ? _buildEmpty(colors)
                : _buildSession(colors),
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
            const Text('🎉', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 16),
            Text(
              'همه‌ی کارت‌ها رو تموم کردی!',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSession(AppColors colors) {
    final card = _cards[_index];
    final progress = (_index + 1) / _cards.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: colors.border.withOpacity(0.25),
              valueColor:
                  AlwaysStoppedAnimation(colors.gradientStart),
            ),
          ),
        ),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Center(
              child: AspectRatio(
                aspectRatio: 1.05,
                child: FlipCard(
                  key: ValueKey(_index),
                  showBack: _flipped,
                  onTap: _flip,
                  front: _buildCardFace(
                    colors: colors,
                    content: card.question,
                    category: card.category,
                    lesson: card.lessonTitle,
                    isReview: card.isReview,
                    isAnswer: false,
                  ),
                  back: _buildCardFace(
                    colors: colors,
                    content: card.answer,
                    category: card.category,
                    lesson: card.lessonTitle,
                    isReview: card.isReview,
                    isAnswer: true,
                  ),
                ),
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _flipped ? 1 : 0,
            child: IgnorePointer(
              ignoring: !_flipped,
              child: Row(
                children: [
                  Expanded(
                    child: _rateButton(
                      colors: colors,
                      icon: Icons.close_rounded,
                      label: 'بلد نبودم',
                      color: const Color(0xFFEF4444),
                      onTap: () => _rate(false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _rateButton(
                      colors: colors,
                      icon: Icons.check_rounded,
                      label: 'بلد بودم',
                      color: const Color(0xFF10B981),
                      onTap: () => _rate(true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════
  //  🎴 کارت (طراحی شیک و مینیمال)
  // ═══════════════════════════════════════════
  Widget _buildCardFace({
    required AppColors colors,
    required String content,
    required String category,
    required String lesson,
    required bool isReview,
    required bool isAnswer,
  }) {
    const green = Color(0xFF10B981);

    // رنگ اصلی کارت
    final accent = isAnswer ? green : colors.gradientStart;

    // رنگ بردر ملایم
    final borderColor = isAnswer
        ? green.withOpacity(0.35)
        : colors.gradientStart.withOpacity(0.18);

    // رنگ پس‌زمینه (پاسخ: تینت سبز خیلی ملایم)
    final bgColor = isAnswer
        ? Color.alphaBlend(
            green.withOpacity(0.05),
            colors.cardBackground,
          )
        : colors.cardBackground;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        // ✅ بردر ملایم
        border: Border.all(
          color: borderColor,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.08),
            blurRadius: 22,
            offset: const Offset(0, 8),
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            // لکه‌ی تزئینی گوشه
            Positioned(
              top: -30,
              left: -30,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withOpacity(isAnswer ? 0.07 : 0.05),
                ),
              ),
            ),
            Positioned(
              bottom: -35,
              right: -35,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withOpacity(isAnswer ? 0.05 : 0.03),
                ),
              ),
            ),

            // محتوا
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ─── ردیف بالا: برچسب + دسته ───
                  Row(
                    children: [
                      // ✅ برچسب — برای پاسخ سالید سبز، برای سوال شفاف
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: isAnswer
                              ? green
                              : accent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isAnswer
                                  ? Icons.check_circle_rounded
                                  : (isReview
                                      ? Icons.refresh_rounded
                                      : Icons.auto_awesome_rounded),
                              size: 11,
                              color: isAnswer ? Colors.white : accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isAnswer
                                  ? 'پاسخ'
                                  : (isReview ? 'مرور' : 'جدید'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color:
                                    isAnswer ? Colors.white : accent,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          FlashcardService.categoryLabel(category),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: colors.textTertiary,
                            letterSpacing: 0.3,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  // ─── محتوا ───
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: SizedBox(
                          width: double.infinity,
                          child: SmartText(
                            text: content,
                            baseStyle: TextStyle(
                              fontSize: isAnswer ? 15.5 : 16.5,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                              height: 1.9,
                              letterSpacing: -0.2,
                            ),
                            mathFontSize: isAnswer ? 15.5 : 16.5,
                            scrollable: true,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ─── ردیف پایین ───
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          lesson,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                            color: colors.textTertiary,
                            letterSpacing: 0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.touch_app_outlined,
                        size: 11,
                        color: colors.textTertiary.withOpacity(0.7),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        isAnswer ? 'بلد بودی؟' : 'بزن',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: colors.textTertiary.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rateButton({
    required AppColors colors,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.3),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}