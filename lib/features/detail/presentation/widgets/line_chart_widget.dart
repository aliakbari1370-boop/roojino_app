import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/price_format.dart';
import '../../data/candle_model.dart';

/// نمودار خطی طلایی با گرادیان زیر خط و کراس‌هایر (لمس/کشیدن). بدون پکیج، سبک برای گوشی ضعیف.
class LineChartWidget extends StatefulWidget {
  const LineChartWidget({super.key, required this.candles, required this.decimals});

  final List<Candle> candles;
  final int decimals;

  @override
  State<LineChartWidget> createState() => _LineChartWidgetState();
}

class _LineChartWidgetState extends State<LineChartWidget> {
  final ValueNotifier<int?> _sel = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _sel.dispose();
    super.dispose();
  }

  void _pick(double dx, double width) {
    final n = widget.candles.length;
    if (n == 0) return;
    const axisW = _LinePainter.axisW;
    final w = width - axisW;
    if (w <= 0) return;
    final i = (dx / w * (n - 1)).round().clamp(0, n - 1);
    _sel.value = i;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.candles;
    if (c.isEmpty) {
      return Center(
          child: Text('دیتای نمودار موجود نیست',
              style: AppText.style(AppText.body, color: context.pal.subtext)));
    }
    final p = context.pal;
    return LayoutBuilder(builder: (context, box) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _pick(d.localPosition.dx, box.maxWidth),
        onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, box.maxWidth),
        onLongPressMoveUpdate: (d) => _pick(d.localPosition.dx, box.maxWidth),
        onTapUp: (_) => Future<void>.delayed(const Duration(seconds: 3), () {
          if (mounted) _sel.value = null;
        }),
        child: CustomPaint(
          size: Size.infinite,
          painter: _LinePainter(
            candles: c,
            decimals: widget.decimals,
            grid: p.border,
            label: p.subtext,
            card: p.card,
            text: p.text,
            sel: _sel,
          ),
        ),
      );
    });
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.candles,
    required this.decimals,
    required this.grid,
    required this.label,
    required this.card,
    required this.text,
    required this.sel,
  }) : super(repaint: sel);

  static const double axisW = 64;
  static const double bottomH = 18;

  final List<Candle> candles;
  final int decimals;
  final Color grid;
  final Color label;
  final Color card;
  final Color text;
  final ValueNotifier<int?> sel;

  TextPainter _tp(String s, double size, Color c, {FontWeight w = FontWeight.w400}) =>
      TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontSize: size,
                color: c,
                fontWeight: w,
                fontFamily: AppTheme.fontFamily)),
        textDirection: TextDirection.rtl,
      )..layout(maxWidth: 140);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - axisW;
    final h = size.height - bottomH;
    if (w <= 0 || h <= 0) return;
    final n = candles.length;
    var lo = candles.map((e) => e.c).reduce((a, b) => a < b ? a : b);
    var hi = candles.map((e) => e.c).reduce((a, b) => a > b ? a : b);
    if (hi - lo < 1e-9) {
      hi += 1;
      lo -= 1;
    }
    final pad = (hi - lo) * 0.08;
    hi += pad;
    lo -= pad;
    double y(double v) => h - (v - lo) / (hi - lo) * h;
    double x(int i) => n == 1 ? w / 2 : w * i / (n - 1);

    final gp = Paint()
      ..color = grid
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 4; i++) {
      final gy = h * i / 4;
      canvas.drawLine(Offset(0, gy), Offset(w, gy), gp);
      final v = hi - (hi - lo) * i / 4;
      final t = _tp(PriceFormat.format(v, decimals: decimals), 9, label);
      t.paint(canvas, Offset(w + 4, (gy - 6).clamp(0, h - 12)));
    }

    // برچسب تاریخ: اول، وسط، آخر
    for (final i in <int>{0, n ~/ 2, n - 1}) {
      final d = candles[i].d;
      if (d.isEmpty) continue;
      final t = _tp(PriceFormat.toFa(d), 9, label);
      final dx = (x(i) - t.width / 2).clamp(0.0, (w - t.width).clamp(0.0, w));
      t.paint(canvas, Offset(dx, h + 3));
    }

    final path = Path();
    for (var i = 0; i < n; i++) {
      final px = x(i);
      final py = y(candles[i].c);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    if (n >= 2) {
      final fill = Path.from(path)
        ..lineTo(x(n - 1), h)
        ..lineTo(x(0), h)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.gold.withOpacity(0.38),
              AppColors.gold.withOpacity(0.0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawLine(Offset(0, y(candles.first.c)), Offset(w, y(candles.first.c)),
          Paint()
            ..color = AppColors.gold
            ..strokeWidth = 2);
    }

    final s = sel.value;
    if (s != null && s >= 0 && s < n) {
      final c = candles[s];
      final px = x(s);
      final py = y(c.c);
      canvas.drawLine(
          Offset(px, 0),
          Offset(px, h),
          Paint()
            ..color = AppColors.gold.withOpacity(0.7)
            ..strokeWidth = 1);
      canvas.drawCircle(Offset(px, py), 5, Paint()..color = AppColors.gold);
      canvas.drawCircle(Offset(px, py), 2.5, Paint()..color = card);
      final price = _tp(PriceFormat.format(c.c, decimals: decimals), 11, text,
          w: FontWeight.w700);
      final date = _tp(PriceFormat.toFa(c.d), 9, label);
      final bw = (price.width > date.width ? price.width : date.width) + 16;
      final bx = (px - bw / 2).clamp(0.0, (w - bw).clamp(0.0, w));
      final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, 2, bw, 38), const Radius.circular(8));
      canvas.drawRRect(rect, Paint()..color = card);
      canvas.drawRRect(
          rect,
          Paint()
            ..color = AppColors.gold.withOpacity(0.6)
            ..style = PaintingStyle.stroke);
      price.paint(canvas, Offset(bx + (bw - price.width) / 2, 6));
      date.paint(canvas, Offset(bx + (bw - date.width) / 2, 24));
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) =>
      old.candles != candles ||
      old.decimals != decimals ||
      old.grid != grid ||
      old.label != label ||
      old.card != card ||
      old.text != text;
}
