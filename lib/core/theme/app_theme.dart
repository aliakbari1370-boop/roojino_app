import 'package:flutter/material.dart';

import 'app_colors.dart';

export 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static const double radius = 16;
  static const String fontFamily = 'Vazirmatn';

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.gold,
      onPrimary: AppColors.scaffold,
      secondary: AppColors.up,
      error: AppColors.down,
      surface: AppColors.card,
      onSurface: AppColors.darkText,
    );
    return _base(scheme, AppPalette.dark);
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppColors.gold,
      onPrimary: AppColors.lightText,
      secondary: AppColors.up,
      error: AppColors.down,
      surface: AppColors.lightCard,
      onSurface: AppColors.lightText,
    );
    return _base(scheme, AppPalette.light);
  }

  static ThemeData _base(ColorScheme scheme, AppPalette p) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.scaffold,
      cardColor: p.card,
      dividerColor: p.border,
      extensions: <ThemeExtension<dynamic>>[p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.scaffold,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: p.text,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          shape: shape,
          minimumSize: const Size(64, 44),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.border),
          shape: shape,
          minimumSize: const Size(64, 44),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.gold),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.4),
        ),
        hintStyle: TextStyle(color: p.subtext, fontSize: 13),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.gold.withOpacity(0.18),
        height: 66,
        labelTextStyle: MaterialStateProperty.resolveWith((s) => TextStyle(
              fontFamily: fontFamily,
              fontSize: 11,
              fontWeight: s.contains(MaterialState.selected)
                  ? FontWeight.w700
                  : FontWeight.w400,
              color: s.contains(MaterialState.selected)
                  ? AppColors.gold
                  : p.subtext,
            )),
        iconTheme: MaterialStateProperty.resolveWith((s) => IconThemeData(
              size: 24,
              color: s.contains(MaterialState.selected)
                  ? AppColors.gold
                  : p.subtext,
            )),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.isDark ? AppColors.cardAlt : AppColors.lightText,
        contentTextStyle: const TextStyle(
            fontFamily: fontFamily, color: Colors.white, fontSize: 13),
        shape: shape,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith((s) =>
            s.contains(MaterialState.selected) ? AppColors.gold : p.subtext),
        trackColor: MaterialStateProperty.resolveWith((s) =>
            s.contains(MaterialState.selected)
                ? AppColors.gold.withOpacity(0.35)
                : p.border),
      ),
    );
  }
}
