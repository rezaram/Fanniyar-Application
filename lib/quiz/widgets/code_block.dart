import 'package:flutter/material.dart';

/// 🎨 CodeBlock — نمایش کد برنامه‌نویسی تمیز
class CodeBlock extends StatelessWidget {
  final String code;
  final double fontSize;

  const CodeBlock({
    super.key,
    required this.code,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: Color(0xFF3B82F6), width: 3),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: double.infinity,
              child: Text(
                code,
                textAlign: TextAlign.left,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: const [
                    'Courier New',
                    'Consolas',
                    'Menlo',
                  ],
                  fontSize: fontSize,
                  height: 1.7,
                  color: const Color(0xFFE5E7EB),
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}