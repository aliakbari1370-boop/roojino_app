import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'portfolio_providers.dart';

const List<Color> kPieColors = [
  AppColors.gold,
  Colors.amber,
  Colors.lightBlue,
  Colors.deepOrange,
  Colors.purpleAccent,
  Colors.teal,
  Colors.blueGrey,
];

class PiePainter extends CustomPainter {
  PiePainter(this.values, this.bg);
  final List<double> values;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    if (total <= 0) return;
    final r = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: Offset(size.width / 2, size.height / 2), radius: r - 6);
    var a = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..color = kPieColors[i % kPieColors.length];
      canvas.drawArc(rect, a, math.max(0.0, sweep - 0.03), false, p);
      a += sweep;
    }
  }

  @override
  bool shouldRepaint(PiePainter old) => old.values != values;
}

const List<Color> kPerfColors = [AppColors.gold, Colors.lightBlue, AppColors.up];

class PerfPainter extends CustomPainter {
  PerfPainter(this.series, this.grid);
  final List<PerfSeries> series;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    var lo = double.infinity, hi = -double.infinity;
    for (final s in series) {
      for (final v in s.values) {
        lo = math.min(lo, v);
        hi = math.max(hi, v);
      }
    }
    if (!lo.isFinite || !hi.isFinite) return;
    if (hi - lo < 0.5) {
      hi += 0.5;
      lo -= 0.5;
    }
    final g = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), g);
    }
    for (var si = 0; si < series.length; si++) {
      final v = series[si].values;
      if (v.length < 2) continue;
      final path = Path();
      for (var i = 0; i < v.length; i++) {
        final x = size.width * i / (v.length - 1);
        final y = size.height - (v[i] - lo) / (hi - lo) * size.height;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      final c = kPerfColors[si % kPerfColors.length];
      if (si == 0) {
        final fill = Path.from(path)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(
            fill,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.withOpacity(0.28), c.withOpacity(0)],
              ).createShader(Offset.zero & size));
      }
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = si == 0 ? 2.4 : 1.6
            ..strokeJoin = StrokeJoin.round
            ..color = c);
    }
  }

  @override
  bool shouldRepaint(PerfPainter old) => old.series != series;
}
