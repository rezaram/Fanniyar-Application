import 'package:flutter/material.dart';
import '../../../app_theme.dart';
import '../models/notebook.dart';

class CreateNotebookSheet extends StatefulWidget {
  const CreateNotebookSheet({super.key});

  @override
  State<CreateNotebookSheet> createState() => _CreateNotebookSheetState();
}

class _CreateNotebookSheetState extends State<CreateNotebookSheet> {
  final _ctrl = TextEditingController();
  String _emoji = '📓';
  int _color = 0xFF3B82F6;

  static const _emojis = ['📓', '📚', '📝', '❌', '💡', '🎯', '⭐', '🔥', '🧪', '🎨'];
  static const _colors = [
    0xFF3B82F6, // آبی
    0xFF8B5CF6, // بنفش
    0xFFEC4899, // صورتی
    0xFFF59E0B, // نارنجی
    0xFF10B981, // سبز
    0xFFEF4444, // قرمز
    0xFF06B6D4, // فیروزه
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsets),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'ساخت دفترچه‌ی جدید',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              // پیش‌نمایش
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Color(_color).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: Text(_emoji, style: const TextStyle(fontSize: 32)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // اسم
              TextField(
                controller: _ctrl,
                textAlign: TextAlign.right,
                style: TextStyle(color: colors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'اسم دفترچه...',
                  hintStyle: TextStyle(color: colors.textTertiary),
                  filled: true,
                  fillColor: colors.cardBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(height: 16),
              // ایموجی‌ها
              Text(
                'ایموجی',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _emojis.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final e = _emojis[i];
                    final sel = e == _emoji;
                    return GestureDetector(
                      onTap: () => setState(() => _emoji = e),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: sel
                              ? Color(_color).withOpacity(0.15)
                              : colors.cardBackground,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: sel ? Color(_color) : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(e, style: const TextStyle(fontSize: 22)),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              // رنگ‌ها
              Text(
                'رنگ',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _colors.map((c) {
                  final sel = c == _color;
                  return GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: sel
                            ? Border.all(
                                color: colors.textPrimary, width: 2.5)
                            : null,
                      ),
                      child: sel
                          ? const Icon(Icons.check_rounded,
                              color: Colors.white, size: 18)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              // دکمه
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _ctrl.text.trim().isEmpty
                      ? null
                      : () {
                          final nb = Notebook(
                            name: _ctrl.text.trim(),
                            emoji: _emoji,
                            colorValue: _color,
                          );
                          Navigator.pop(context, nb);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.gradientStart,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'ساخت دفترچه',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}