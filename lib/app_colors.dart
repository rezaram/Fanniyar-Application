import 'package:flutter/material.dart';

/// رنگ‌های خاص اپ که ThemeData استاندارد پوشش نمیده
class AppColors extends ThemeExtension<AppColors> {
  // گرادیانت اصلی تم
  final Color gradientStart;
  final Color gradientEnd;

  // پس‌زمینه
  final Color background;
  final Color cardBackground;
  final Color chartBackground;    // ← جدید

  // متن‌ها
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  // خطوط
  final Color border;
  final Color divider;

  // آیکون غیرفعال
  final Color iconInactive;

  // رنگ‌های کارت‌های آماری
  final Color stat1Bg;
  final Color stat1Icon;
  final Color stat2Bg;
  final Color stat2Icon;
  final Color stat3Bg;
  final Color stat3Icon;

  const AppColors({
    required this.gradientStart,
    required this.gradientEnd,
    required this.background,
    required this.cardBackground,
    required this.chartBackground,    // ← جدید
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.border,
    required this.divider,
    required this.iconInactive,
    required this.stat1Bg,
    required this.stat1Icon,
    required this.stat2Bg,
    required this.stat2Icon,
    required this.stat3Bg,
    required this.stat3Icon,
  });

  @override
  AppColors copyWith({
    Color? gradientStart,
    Color? gradientEnd,
    Color? background,
    Color? cardBackground,
    Color? chartBackground,    // ← جدید
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? border,
    Color? divider,
    Color? iconInactive,
    Color? stat1Bg,
    Color? stat1Icon,
    Color? stat2Bg,
    Color? stat2Icon,
    Color? stat3Bg,
    Color? stat3Icon,
  }) {
    return AppColors(
      gradientStart: gradientStart ?? this.gradientStart,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      background: background ?? this.background,
      cardBackground: cardBackground ?? this.cardBackground,
      chartBackground: chartBackground ?? this.chartBackground,    // ← جدید
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      iconInactive: iconInactive ?? this.iconInactive,
      stat1Bg: stat1Bg ?? this.stat1Bg,
      stat1Icon: stat1Icon ?? this.stat1Icon,
      stat2Bg: stat2Bg ?? this.stat2Bg,
      stat2Icon: stat2Icon ?? this.stat2Icon,
      stat3Bg: stat3Bg ?? this.stat3Bg,
      stat3Icon: stat3Icon ?? this.stat3Icon,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      gradientStart: Color.lerp(gradientStart, other.gradientStart, t)!,
      gradientEnd: Color.lerp(gradientEnd, other.gradientEnd, t)!,
      background: Color.lerp(background, other.background, t)!,
      cardBackground:
          Color.lerp(cardBackground, other.cardBackground, t)!,
      chartBackground:
          Color.lerp(chartBackground, other.chartBackground, t)!,    // ← جدید
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      iconInactive: Color.lerp(iconInactive, other.iconInactive, t)!,
      stat1Bg: Color.lerp(stat1Bg, other.stat1Bg, t)!,
      stat1Icon: Color.lerp(stat1Icon, other.stat1Icon, t)!,
      stat2Bg: Color.lerp(stat2Bg, other.stat2Bg, t)!,
      stat2Icon: Color.lerp(stat2Icon, other.stat2Icon, t)!,
      stat3Bg: Color.lerp(stat3Bg, other.stat3Bg, t)!,
      stat3Icon: Color.lerp(stat3Icon, other.stat3Icon, t)!,
    );
  }
}