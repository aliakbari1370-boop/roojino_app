import 'package:flutter/material.dart';

/// رنگ‌های ثابت برند (نام‌های قبلی حفظ شده‌اند تا بقیه‌ی صفحه‌ها نشکنند).
class AppColors {
  AppColors._();
  static const Color scaffold = Color(0xFF07110C);
  static const Color card = Color(0xFF0E1D16);
  static const Color cardAlt = Color(0xFF14291F);
  static const Color gold = Color(0xFF12B873);
  static const Color goldSoft = Color(0xFF6FEDB0);
  static const Color up = Color(0xFF00C896);
  static const Color down = Color(0xFFFF4D4D);
  static const Color lightScaffold = Color(0xFFF8F9FA);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF111927);
  static const Color darkText = Color(0xFFE8EAED);

  // نام‌های استاندارد دیزاین‌سیستم (هم‌ارز ثابت‌های بالا)
  /// رنگ برند (سبز لوگو) – نام gold برای سازگاری با کدهای قبلی حفظ شده.
  static const Color brand = gold;
  static const Color brandDeep = Color(0xFF0A5C34);
  static const Color brandMid = Color(0xFF087A45);
  static const Color brandLight = Color(0xFF14D77A);
  static const Color darkBg = scaffold;
  static const Color darkCard = card;
  static const Color green = up;
  static const Color red = down;
  static const Color lightBg = lightScaffold;
  static const Color lightSub = Color(0xFF6B7280);
}

/// پالت وابسته به تم (تیره/روشن) که با context.pal خوانده می‌شود.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.scaffold,
    required this.card,
    required this.cardAlt,
    required this.border,
    required this.text,
    required this.subtext,
    required this.shadow,
    required this.isDark,
  });

  final Color scaffold;
  final Color card;
  final Color cardAlt;
  final Color border;
  final Color text;
  final Color subtext;
  final List<BoxShadow> shadow;
  final bool isDark;

  static const AppPalette dark = AppPalette(
    scaffold: AppColors.scaffold,
    card: AppColors.card,
    cardAlt: AppColors.cardAlt,
    border: Color(0x2612B873),
    text: AppColors.darkText,
    subtext: Color(0xFF9DB3A8),
    shadow: [],
    isDark: true,
  );

  static const AppPalette light = AppPalette(
    scaffold: AppColors.lightScaffold,
    card: AppColors.lightCard,
    cardAlt: Color(0xFFF1F3F5),
    border: Color(0x14111927),
    text: AppColors.lightText,
    subtext: Color(0xFF5F6B7A),
    shadow: [
      BoxShadow(color: Color(0x14111927), blurRadius: 14, offset: Offset(0, 4)),
    ],
    isDark: false,
  );

  @override
  AppPalette copyWith({bool? isDark}) => (isDark ?? this.isDark) ? dark : light;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      t < 0.5 ? this : (other is AppPalette ? other : this);
}

extension AppPaletteX on BuildContext {
  AppPalette get pal =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
}
