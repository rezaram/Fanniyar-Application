import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../data/study_techniques_data.dart';
import '../models/study_technique.dart';
import 'technique_detail_screen.dart';

/// 📚 صفحه‌ی لیست تکنیک‌های مطالعه
class StudyTechniquesScreen extends StatelessWidget {
  const StudyTechniquesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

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
          title: Text(
            '📚 تکنیک‌های مطالعه',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ═══ دسته: پایه ═══
            _buildCategoryHeader(context, '🟢', 'پایه', 'برای همه'),
            const SizedBox(height: 10),
            ...StudyTechniquesData.byCategory('base')
                .map((t) => _buildCard(context, t)),

            const SizedBox(height: 24),

            // ═══ دسته: کنکور ═══
            _buildCategoryHeader(
                context, '🟡', 'مخصوص کنکور', 'سرعت + دقت'),
            const SizedBox(height: 10),
            ...StudyTechniquesData.byCategory('konkur')
                .map((t) => _buildCard(context, t)),

            const SizedBox(height: 24),

            // ═══ دسته: فنی ═══
            _buildCategoryHeader(
                context, '🟠', 'مخصوص فنی‌وحرفه‌ای', 'برای درس تخصصی'),
            const SizedBox(height: 10),
            ...StudyTechniquesData.byCategory('technical')
                .map((t) => _buildCard(context, t)),

            const SizedBox(height: 24),

            // ═══ دسته: پیشرفته ═══
            _buildCategoryHeader(
                context, '🔴', 'پیشرفته', 'برای تسلط کامل'),
            const SizedBox(height: 10),
            ...StudyTechniquesData.byCategory('advanced')
                .map((t) => _buildCard(context, t)),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryHeader(
    BuildContext context,
    String emoji,
    String title,
    String subtitle,
  ) {
    final colors = context.colors;
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '• $subtitle',
          style: TextStyle(
            fontSize: 11,
            color: colors.textTertiary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, StudyTechnique t) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TechniqueDetailScreen(technique: t),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.gradientStart.withOpacity(0.2),
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              // ═══ آیکون ═══
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colors.gradientStart.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    t.emoji,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // ═══ متن ═══
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // ═══ فلش ═══
              Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 14,
                color: colors.iconInactive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}