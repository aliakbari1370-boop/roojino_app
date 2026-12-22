import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/price_format.dart';

/// بنر سراسری آفلاین: «آخرین بروزرسانی HH:MM:SS - آفلاین».
/// یا زمان آماده (hms) یا savedAt داده می‌شود.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.savedAt, this.hms});

  final DateTime? savedAt;
  final String? hms;

  String _time() {
    final h = hms;
    if (h != null && h.isNotEmpty) return PriceFormat.toFa(h);
    final d = savedAt;
    if (d == null) return '';
    String p(int n) => n.toString().padLeft(2, '0');
    return PriceFormat.toFa('${p(d.hour)}:${p(d.minute)}:${p(d.second)}');
  }

  @override
  Widget build(BuildContext context) {
    final t = _time();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      color: AppColors.gold.withOpacity(0.15),
      child: Text(
        t.isEmpty ? 'آخرین بروزرسانی - آفلاین' : 'آخرین بروزرسانی $t - آفلاین',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, color: AppColors.gold),
      ),
    );
  }
}
