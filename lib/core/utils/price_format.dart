/// تبدیل ارقام انگلیسی به فارسی و قالب‌بندی عدد، بدون هیچ پکیج اضافه.
class PriceFormat {
  PriceFormat._();

  static const String _en = '0123456789';
  static const String _fa = '۰۱۲۳۴۵۶۷۸۹';

  /// «1234.5» ← «۱۲۳۴٫۵»
  static String toFa(String input) {
    final b = StringBuffer();
    for (final ch in input.split('')) {
      final i = _en.indexOf(ch);
      if (i >= 0) {
        b.write(_fa[i]);
      } else if (ch == '.') {
        b.write('٫');
      } else if (ch == ',') {
        b.write('٬');
      } else {
        b.write(ch);
      }
    }
    return b.toString();
  }

  /// 26339200 ← «۲۶٬۳۳۹٬۲۰۰» ، با [decimals] رقم اعشار.
  static String format(num? value, {int decimals = 0}) {
    if (value == null || value.isNaN || value.isInfinite) return '—';
    final negative = value < 0;
    final fixed = value.abs().toStringAsFixed(decimals < 0 ? 0 : decimals);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final grouped = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) grouped.write(',');
      grouped.write(intPart[i]);
    }
    var out = grouped.toString();
    if (parts.length > 1) out = '$out.${parts[1]}';
    final fa = toFa(out);
    return negative ? '$fa−' : fa;
  }

  /// درصد با علامت: «۲٫۴۱+٪»
  static String percent(num? value) {
    if (value == null || value.isNaN) return '—';
    final s = format(value.abs(), decimals: 2);
    final sign = value > 0 ? '+' : (value < 0 ? '−' : '');
    return '$s$sign٪';
  }
}
