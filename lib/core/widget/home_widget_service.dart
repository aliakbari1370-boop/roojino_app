import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../features/market/data/market_model.dart';

/// به‌روزرسانی ویجت هوم‌اسکرین اندروید (دلار + طلای ۱۸).
class HomeWidgetService {
  HomeWidgetService._();

  static String _en(double v, int decimals) {
    final s = v.toStringAsFixed(decimals);
    final parts = s.split('.');
    final b = StringBuffer();
    final ip = parts[0];
    for (var i = 0; i < ip.length; i++) {
      if (i > 0 && (ip.length - i) % 3 == 0 && ip[i - 1] != '-') b.write(',');
      b.write(ip[i]);
    }
    return parts.length > 1 ? '$b.${parts[1]}' : b.toString();
  }

  static Future<void> updatePrices(List<Market> markets) async {
    if (kIsWeb) return;
    try {
      Market? usd;
      Market? gold;
      for (final m in markets) {
        if (m.slug == 'usdollar') usd = m;
        if (m.slug == 'geram18') gold = m;
      }
      if (usd == null && gold == null) return;
      final timeFa = usd?.timeFa ?? gold?.timeFa ?? '';
      if (usd != null) {
        await HomeWidget.saveWidgetData<String>(
            'usd_price', _en(usd.price, usd.decimals));
      }
      if (gold != null) {
        await HomeWidget.saveWidgetData<String>(
            'geram18_price', _en(gold.price, gold.decimals));
      }
      await HomeWidget.saveWidgetData<String>('time_fa', timeFa);
      await HomeWidget.updateWidget(androidName: 'RoojinoWidgetProvider');
    } catch (e) {
      debugPrint('home widget update failed: $e');
    }
  }
}
