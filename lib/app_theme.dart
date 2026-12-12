import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  // ============ رنگ گرادیانت هر تم ============
  static List<Color> _gradientColors(String themeId) {
    switch (themeId) {
      case 'blue':
        return [const Color(0xFF3B82F6), const Color(0xFFA855F7)];
      case 'purple':
        return [const Color(0xFFA855F7), const Color(0xFFEC4899)];
      case 'green':
        return [const Color(0xFF10B981), const Color(0xFF06B6D4)];
      case 'orange':
        return [const Color(0xFFF59E0B), const Color(0xFFEF4444)];
      case 'pink':
        return [const Color(0xFFEC4899), const Color(0xFF8B5CF6)];
      default:
        return [const Color(0xFF3B82F6), const Color(0xFFA855F7)];
    }
  }

  // ============ رنگ اصلی هر تم ============
  static Color _primaryColor(String themeId) {
    return _gradientColors(themeId)[0];
  }

  // ============ تم روشن ============
  static ThemeData light(String themeId) {
    final gradient = _gradientColors(themeId);
    final primary = _primaryColor(themeId);

    final appColors = AppColors(
      gradientStart: gradient[0],
      gradientEnd: gradient[1],
      background: const Color(0xFFF5F5F7),
      cardBackground: Colors.white,
      chartBackground: const Color(0xFFF9FAFB),    // ← جدید
      textPrimary: const Color(0xFF1F2937),
      textSecondary: const Color(0xFF6B7280),
      textTertiary: const Color(0xFF9CA3AF),
      border: const Color(0xFFE5E7EB),
      divider: const Color(0xFFF3F4F6),
      iconInactive: const Color(0xFF9CA3AF),
      stat1Bg: const Color(0xFFFEE2E2),
      stat1Icon: const Color(0xFFEF4444),
      stat2Bg: const Color(0xFFFEF3C7),
      stat2Icon: const Color(0xFFF59E0B),
      stat3Bg: const Color(0xFFD1FAE5),
      stat3Icon: const Color(0xFF10B981),
    );

    return _buildTheme(
      brightness: Brightness.light,
      primary: primary,
      appColors: appColors,
    );
  }

  // ============ تم تیره ============
  static ThemeData dark(String themeId) {
    final gradient = _gradientColors(themeId);
    final primary = _primaryColor(themeId);

    final appColors = AppColors(
      gradientStart: gradient[0],
      gradientEnd: gradient[1],
      background: const Color(0xFF0F172A),
      cardBackground: const Color(0xFF1E293B),
      chartBackground: const Color(0xFF334155),    // ← جدید (روشن‌تر از کارت)
      textPrimary: const Color(0xFFF1F5F9),
      textSecondary: const Color(0xFFCBD5E1),
      textTertiary: const Color(0xFF94A3B8),
      border: const Color(0xFF334155),
      divider: const Color(0xFF334155),
      iconInactive: const Color(0xFF94A3B8),
      stat1Bg: const Color(0xFF7F1D1D),
      stat1Icon: const Color(0xFFFCA5A5),
      stat2Bg: const Color(0xFF78350F),
      stat2Icon: const Color(0xFFFCD34D),
      stat3Bg: const Color(0xFF064E3B),
      stat3Icon: const Color(0xFF6EE7B7),
    );

    return _buildTheme(
      brightness: Brightness.dark,
      primary: primary,
      appColors: appColors,
    );
  }

  // ============ ساخت ThemeData ============
  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color primary,
    required AppColors appColors,
  }) {
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: appColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
        primary: primary,
        surface: appColors.cardBackground,
        onSurface: appColors.textPrimary,
      ),
      extensions: [appColors],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: appColors.textPrimary),
        titleTextStyle: TextStyle(
          color: appColors.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: appColors.divider,
        thickness: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return isDark ? const Color(0xFF64748B) : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB);
        }),
      ),
    );
  }
}

// ============ Extension برای دسترسی آسان ============
extension AppColorsExtension on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}