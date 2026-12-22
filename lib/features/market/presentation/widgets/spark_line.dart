import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// نمودار روند کوچک (همان sparkline ستون «روند» سایت): خط + سایهٔ ملایم + نقطهٔ آخر.
class SparkLine extends StatelessWidget {
  const SparkLine({super.key, required this.values, this.width = 72, this.height = 30, this.percent});

  final List<double> values;
  final double width;
  final double height;

  /// برای وقتی که سری موجود نیست: رنگ بر اساس درصد روز
  final double? percent;

  @override
  Widget build(BuildContext context) {
    final grey = context.pal.subtext;
    Color color = grey;
    if (values.length >= 2) {
      final d = values.last - values.first;
      color = d > 0 ? AppColors.up : (d < 0 ? AppColors.down : grey);
    } else if (percent != null) {
      color = percent! > 0.004 ? AppColors.up : (percent! < -0.004 ? AppColors.down : grey);
    }
    return RepaintBoundary(
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _SparkPainter(values, color)),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.v, this.color);
  final List<double> v;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) {
      // هنوز تاریخچه نیست: خط خنثی نقطه‌چین مثل سایت
      final p = Paint()
        ..color = color.withOpacity(0.5)
        ..strokeWidth = 1.5;
      final y = size.height / 2;
      for (double x = 0; x < size.width; x += 7) {
        canvas.drawLine(Offset(x, y), Offset(x + 3, y), p);
      }
      return;
    }
    var mn = v.first, mx = v.first;
    for (final x in v) {
      if (x < mn) mn = x;
      if (x > mx) mx = x;
    }
    final r = (mx - mn) == 0 ? 1.0 : (mx - mn);
    final w = size.width - 6, h = size.height;
    final pts = <Offset>[
      for (var i = 0; i < v.length; i++)
        Offset(i / (v.length - 1) * w + 3, h - 4 - (v[i] - mn) / r * (h - 8)),
    ];
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      line.lineTo(o.dx, o.dy);
    }
    final fill = Path.from(line)
      ..lineTo(pts.last.dx, h)
      ..lineTo(pts.first.dx, h)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withOpacity(0.35), color.withOpacity(0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(pts.last, 2.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.v != v || old.color != color;
}
