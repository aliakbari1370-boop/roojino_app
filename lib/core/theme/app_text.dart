import 'package:flutter/material.dart';

/// اندازه‌ها و سبک‌های متن وزیرمتن؛ رنگ پیش‌فرض از تم می‌آید.
class AppText {
  AppText._();

  static const double display = 22; // بولد
  static const double tiny = 11;
  static const double caption = 11;
  static const double small = 12;
  static const double body = 14;
  static const double bodyL = 15;
  static const double title = 17;
  static const double h2 = 20;
  static const double h1 = 24;
  static const double price = 18;
  static const double hero = 30;

  static TextStyle style(double size,
          {Color? color, FontWeight weight = FontWeight.w400, double? height}) =>
      TextStyle(fontSize: size, color: color, fontWeight: weight, height: height);

  static TextStyle bold(double size, {Color? color, double? height}) =>
      style(size, color: color, weight: FontWeight.w700, height: height);
}
