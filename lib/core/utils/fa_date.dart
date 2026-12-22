import 'package:shamsi_date/shamsi_date.dart';

import 'price_format.dart';

/// تبدیل تاریخ میلادی سرور به شمسی فارسی.
class FaDate {
  FaDate._();

  static const List<String> _months = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];
  static const List<String> _weekdays = [
    'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه',
  ];

  static String fromDateTime(DateTime d) {
    try {
      final j = Jalali.fromDateTime(d);
      return PriceFormat.toFa('${j.day} ${_months[j.month - 1]} ${j.year}');
    } catch (_) {
      return '';
    }
  }

  /// «2026-12-14T10:00:00+00:00» ← «۲۳ آذر ۱۴۰۵»
  static String fromIso(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final d = DateTime.tryParse(iso);
    return d == null ? '' : fromDateTime(d.toLocal());
  }

  /// «2026-12-13» ← «شنبه ۲۲ آذر ۱۴۰۵»
  static String fromDay(String day) {
    final d = DateTime.tryParse(day);
    if (d == null) return day;
    return '${_weekdays[d.weekday - 1]} ${fromDateTime(d)}';
  }
}
