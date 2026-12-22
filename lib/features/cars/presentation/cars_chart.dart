import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class CarLine {
  const CarLine(this.color, this.values);
  final Color color;

  /// مقدار null یعنی نقطه ندارد
  final List<double?> values;
}

/// نمودار خطی ساده بدون پکیج؛ همه خطوط در یک محور مشترک رسم می‌شوند.
class CarsChart extends StatelessWidget {
  const CarsChart({super.key, required this.lines, this.height = 220});
  final List<CarLine> lines;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ok = lines.any((l) => l.values.whereType<double>().length > 1);
    if (!ok) {
      return SizedBox(
          height: height, child: Center(child: Text('دیتای نمودار موجود نیست', style: TextStyle(color: context.pal.subtext))));
    }
    return SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _P(lines, context.pal.border)));
  }
}

class _P extends CustomPainter {
  _P(this.lines, this.gridColor);
  final List<CarLine> lines;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [for (final l in lines) ...l.values.whereType<double>()];
    if (all.isEmpty) return;
    var lo = all.reduce((a, b) => a < b ? a : b);
    var hi = all.reduce((a, b) => a > b ? a : b);
    if (hi - lo < 1e-9) hi = lo + 1;
    final n = lines.map((l) => l.values.length).reduce((a, b) => a > b ? a : b);
    if (n < 2) return;
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var g = 0; g <= 3; g++) {
      final y = 8 + (size.height - 16) * g / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    for (final l in lines) {
      final path = Path();
      var first = true;
      for (var i = 0; i < l.values.length; i++) {
        final v = l.values[i];
        if (v == null) continue;
        final x = size.width * i / (n - 1);
        final y = size.height - 8 - (size.height - 16) * (v - lo) / (hi - lo);
        if (first) {
          path.moveTo(x, y);
          first = false;
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = l.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeJoin = StrokeJoin.round);
    }
  }

  @override
  bool shouldRepaint(covariant _P old) => old.lines != lines || old.gridColor != gridColor;
}
