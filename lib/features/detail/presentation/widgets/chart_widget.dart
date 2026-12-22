import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/price_format.dart';
import '../../data/candle_model.dart';

/// نمودار کندل‌استیک با CustomPainter (بدون وابستگی به نسخه‌ی fl_chart).
class ChartWidget extends StatelessWidget {
  const ChartWidget({
    super.key,
    required this.candles,
    required this.decimals,
    this.gridColor = Colors.white12,
    this.labelColor = Colors.white54,
    this.showMa = false,
  });

  final Color gridColor;
  final Color labelColor;

  /// میانگین متحرک ۷ کندل (MA۷) مثل سایت
  final bool showMa;

  final List<Candle> candles;
  final int decimals;

  @override
  Widget build(BuildContext context) {
    if (candles.isEmpty) {
      return const Center(child: Text('دیتای نمودار موجود نیست'));
    }
    return CustomPaint(
      size: Size.infinite,
      painter: _CandlePainter(candles, decimals, gridColor, labelColor, showMa),
    );
  }
}

class _CandlePainter extends CustomPainter {
  _CandlePainter(this.candles, this.decimals, this.gridColor, this.labelColor, this.showMa);
  final bool showMa;
  final List<Candle> candles;
  final int decimals;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const axisW = 64.0;
    final w = size.width - axisW;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    var lo = candles.map((e) => e.l).reduce((a, b) => a < b ? a : b);
    var hi = candles.map((e) => e.h).reduce((a, b) => a > b ? a : b);
    if (hi - lo < 1e-9) {
      hi += 1;
      lo -= 1;
    }
    final pad = (hi - lo) * 0.06;
    hi += pad;
    lo -= pad;
    double y(double v) => h - (v - lo) / (hi - lo) * h;

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 0.6;
    for (var i = 0; i <= 4; i++) {
      final gy = h * i / 4;
      canvas.drawLine(Offset(0, gy), Offset(w, gy), grid);
      final v = hi - (hi - lo) * i / 4;
      final tp = TextPainter(
        text: TextSpan(
          text: PriceFormat.format(v, decimals: decimals),
          style: TextStyle(
              fontSize: 9, color: labelColor, fontFamily: AppTheme.fontFamily),
        ),
        textDirection: TextDirection.rtl,
      )..layout(maxWidth: axisW);
      tp.paint(canvas, Offset(w + 4, (gy - 6).clamp(0, h - 12)));
    }

    final n = candles.length;
    if (n < 2) {
      final c = candles.first;
      canvas.drawLine(Offset(0, y(c.c)), Offset(w, y(c.c)),
          Paint()..color = AppColors.gold..strokeWidth = 2);
      return;
    }
    final slot = w / n;
    final bw = (slot * 0.62).clamp(1.5, 14.0);
    for (var i = 0; i < n; i++) {
      final c = candles[i];
      final up = c.c >= c.o;
      final paint = Paint()
        ..color = up ? AppColors.up : AppColors.down
        ..strokeWidth = 1.2;
      final x = slot * (i + 0.5);
      canvas.drawLine(Offset(x, y(c.h)), Offset(x, y(c.l)), paint);
      var top = y(up ? c.c : c.o);
      var bot = y(up ? c.o : c.c);
      if (bot - top < 1.5) bot = top + 1.5;
      canvas.drawRect(Rect.fromLTRB(x - bw / 2, top, x + bw / 2, bot), paint);
    }
    if (showMa && n >= 7) {
      final ma = Path();
      var started = false;
      for (var i = 6; i < n; i++) {
        var sum = 0.0;
        for (var k = i - 6; k <= i; k++) {
          sum += candles[k].c;
        }
        final px = slot * (i + 0.5);
        final py = y(sum / 7);
        if (!started) {
          ma.moveTo(px, py);
          started = true;
        } else {
          ma.lineTo(px, py);
        }
      }
      canvas.drawPath(
        ma,
        Paint()
          ..color = AppColors.goldSoft
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CandlePainter old) =>
      old.candles != candles ||
      old.decimals != decimals ||
      old.showMa != showMa ||
      old.gridColor != gridColor ||
      old.labelColor != labelColor;
}
