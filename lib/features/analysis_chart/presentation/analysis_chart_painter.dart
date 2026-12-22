import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../detail/data/candle_model.dart';
import '../data/analysis_chart_model.dart';

const double kAcAxisW = 62;
const double kAcTimeH = 22;
const double kAcSubH = 92;
const double kAcMainH = 300;

/// نتایج محاسبهٔ اندیکاتورها برای یک مجموعه کندل.
class AcCalc {
  AcCalc(this.bars, this.spec) {
    final c = bars.map((e) => e.c).toList();
    final i = spec.ind;
    if (i['sma']!.on) sma = AcMath.sma(c, i['sma']!.p);
    if (i['sma2']!.on) sma2 = AcMath.sma(c, i['sma2']!.p);
    if (i['ema']!.on) ema = AcMath.ema(c, i['ema']!.p);
    if (i['bb']!.on) bb = AcMath.bb(c, i['bb']!.p, 2);
    if (i['rsi']!.on) rsi = AcMath.rsi(c, i['rsi']!.p);
    if (i['macd']!.on) macd = AcMath.macd(c);
    if (i['stoch']!.on) stoch = AcMath.stoch(bars);
    if (i['atr']!.on) atr = AcMath.atr(bars);
  }

  final List<Candle> bars;
  final AcSpec spec;
  List<double?>? sma, sma2, ema, rsi, atr;
  List<List<double?>>? bb, macd, stoch;

  List<String> subs() => [
        if (rsi != null) 'rsi',
        if (macd != null) 'macd',
        if (stoch != null) 'stoch',
        if (atr != null) 'atr',
      ];
}

const _cSma = Color(0xFFF59E0B);
const _cSma2 = Color(0xFF8B5CF6);
const _cEma = Color(0xFF06B6D4);
const _cBb = Color(0xFF64748B);
const _cRsi = Color(0xFF8B5CF6);
const _cMacd = Color(0xFF2962FF);
const _fib = [0.0, 0.236, 0.382, 0.5, 0.618, 0.786, 1.0];
const _fibCol = [
  Color(0xFF787B86),
  Color(0xFFF23645),
  Color(0xFFFF9800),
  Color(0xFF4CAF50),
  Color(0xFF089981),
  Color(0xFF00BCD4),
  Color(0xFF787B86),
];

class AcPainter extends CustomPainter {
  AcPainter({
    required this.calc,
    required this.raw,
    required this.decimals,
    required this.n,
    required this.start,
    required this.cross,
    required this.pal,
    required this.name,
  });

  final AcCalc calc;
  final List<Candle> raw; // کندل‌های بدون هایکن‌آشی (برای OHLC و زمان)
  final int decimals;
  final double n;
  final double start;
  final int? cross;
  final AppPalette pal;
  final String name;

  List<Candle> get bars => calc.bars;
  AcSpec get spec => calc.spec;

  late double _w, _mainH, _cw, _y0, _y1;

  double _tr(double p) => spec.log ? math.log(math.max(p, 1e-9)) : p;
  double _inv(double v) => spec.log ? math.exp(v) : v;
  double _cx(double i) => (i - start + 0.5) * _cw;
  double _py(double p) => _mainH * (1 - (_tr(p) - _y0) / (_y1 - _y0));

  double _tIdx(double t) {
    final d = raw, len = d.length;
    if (len < 2) return 0;
    final avg = (d.last.t - d.first.t) / (len - 1);
    if (avg <= 0) return 0;
    if (t <= d.first.t) return (t - d.first.t) / avg;
    if (t >= d.last.t) return len - 1 + (t - d.last.t) / avg;
    var lo = 0, hi = len - 1;
    while (hi - lo > 1) {
      final m = (lo + hi) >> 1;
      if (d[m].t <= t) {
        lo = m;
      } else {
        hi = m;
      }
    }
    return lo + (t - d[lo].t) / (d[hi].t - d[lo].t);
  }

  TextStyle _ts(Color c, [double s = 10, FontWeight w = FontWeight.w400]) =>
      TextStyle(color: c, fontSize: s, fontFamily: AppTheme.fontFamily, fontWeight: w);

  void _text(Canvas c, String s, Offset o, TextStyle st,
      {TextAlign align = TextAlign.left, double maxW = 400, bool vcenter = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: st),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(maxWidth: maxW);
    var dx = o.dx;
    if (align == TextAlign.center) dx -= tp.width / 2;
    if (align == TextAlign.right) dx -= tp.width;
    tp.paint(c, Offset(dx, vcenter ? o.dy - tp.height / 2 : o.dy));
  }

  void _label(Canvas c, String s, double x, double y, Color bg, Color fg) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: _ts(fg, 10)),
      textDirection: TextDirection.ltr,
    )..layout();
    final r = Rect.fromLTWH(x, y - 8, tp.width + 8, 16);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), Paint()..color = bg);
    tp.paint(c, Offset(x + 4, y - tp.height / 2));
  }

  String _f(double v, [int? d]) => PriceFormat.format(v, decimals: d ?? decimals);

  Paint _line(Color col, double w) => Paint()
    ..color = col
    ..strokeWidth = w
    ..style = PaintingStyle.stroke;

  void _dashed(Canvas c, Offset a, Offset b, Paint p, {double dash = 5, double gap = 4}) {
    final len = (b - a).distance;
    if (len <= 0) return;
    final dir = (b - a) / len;
    var d = 0.0;
    while (d < len) {
      final e = math.min(d + dash, len);
      c.drawLine(a + dir * d, a + dir * e, p);
      d += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final subs = calc.subs();
    _w = size.width - kAcAxisW;
    _mainH = size.height - kAcTimeH - subs.length * kAcSubH;
    if (_w <= 0 || _mainH <= 0) return;
    _cw = _w / n;
    canvas.drawRect(Offset.zero & size, Paint()..color = pal.card);
    if (bars.isEmpty) return;

    // محدودهٔ قیمتی دیدنی
    final a = math.max(0, start.floor()), b = math.min(bars.length - 1, (start + n).ceil());
    var hi = -double.infinity, lo = double.infinity;
    final lineT = spec.type == 'line' || spec.type == 'area';
    for (var i = a; i <= b; i++) {
      final x = bars[i];
      hi = math.max(hi, lineT ? x.c : x.h);
      lo = math.min(lo, lineT ? x.c : x.l);
      final bb = calc.bb;
      if (bb != null && bb[1][i] != null) {
        hi = math.max(hi, bb[1][i]!);
        lo = math.min(lo, bb[2][i]!);
      }
    }
    if (!hi.isFinite) {
      hi = 1;
      lo = 0;
    }
    if (hi == lo) {
      hi += 1;
      lo -= 1;
    }
    final h = _tr(hi), l = _tr(lo), pad = (h - l) * 0.08;
    _y0 = l - pad;
    _y1 = h + pad;

    _grid(canvas, size);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, _w, _mainH));
    _body(canvas, a, b);
    _overlays(canvas);
    for (final d in spec.drawings) {
      _drawing(canvas, d);
    }
    canvas.restore();
    _lastPrice(canvas);
    for (var k = 0; k < subs.length; k++) {
      _pane(canvas, subs[k], _mainH + k * kAcSubH, size);
    }
    _timeAxis(canvas, size);
    _crossHair(canvas, size);
    _legend(canvas);
    canvas.drawRect(
        Offset.zero & size, _line(pal.border, 1));
  }

  void _grid(Canvas c, Size size) {
    final lo = _inv(_y0), hi = _inv(_y1);
    final raw0 = (hi - lo) / math.max(3, _mainH / 56);
    final mag = math.pow(10, (math.log(raw0) / math.ln10).floor()).toDouble();
    final f = raw0 / mag;
    final step = (f < 1.5 ? 1 : f < 3.5 ? 2 : f < 7.5 ? 5 : 10) * mag;
    final dd = math.max(decimals, step < 1 ? (-(math.log(step) / math.ln10)).ceil() : 0);
    final gp = _line(pal.border, 1);
    for (var p = (lo / step).ceil() * step; p <= hi; p += step) {
      final y = _py(p).roundToDouble() + 0.5;
      c.drawLine(Offset(0, y), Offset(_w, y), gp);
      _text(c, _f(p, dd), Offset(_w + 5, y), _ts(pal.subtext), vcenter: true, maxW: kAcAxisW - 4);
    }
    c.drawLine(Offset(_w + 0.5, 0), Offset(_w + 0.5, size.height - kAcTimeH), gp);
    final s = math.max(1, (90 / _cw).round());
    for (var i = (start / s).ceil() * s; i < start + n; i += s) {
      final x = _cx(i.toDouble()).roundToDouble() + 0.5;
      if (x > 0 && x < _w) _dashed(c, Offset(x, 0), Offset(x, size.height - kAcTimeH), gp, dash: 2, gap: 3);
    }
  }

  void _body(Canvas c, int a, int b) {
    if (spec.type == 'line' || spec.type == 'area') {
      final path = Path();
      var first = true;
      double lastX = 0, firstX = 0;
      for (var i = a; i <= b; i++) {
        final x = _cx(i.toDouble()), y = _py(bars[i].c);
        if (first) {
          path.moveTo(x, y);
          firstX = x;
          first = false;
        } else {
          path.lineTo(x, y);
        }
        lastX = x;
      }
      if (spec.type == 'area' && !first) {
        final fill = Path.from(path)
          ..lineTo(lastX, _mainH)
          ..lineTo(firstX, _mainH)
          ..close();
        c.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.gold.withOpacity(0.32), AppColors.gold.withOpacity(0.02)],
            ).createShader(Rect.fromLTWH(0, 0, _w, _mainH)),
        );
      }
      c.drawPath(path, _line(AppColors.gold, 2)..strokeJoin = StrokeJoin.round);
      return;
    }
    final bw = math.max(1.0, (_cw * 0.68).floorToDouble());
    for (var i = math.max(0, a - 1); i <= math.min(bars.length - 1, b + 1); i++) {
      final k = bars[i];
      final up = k.c >= k.o;
      final col = up ? AppColors.up : AppColors.down;
      final x = _cx(i.toDouble()).roundToDouble() + 0.5;
      c.drawLine(Offset(x, _py(k.h)), Offset(x, _py(k.l)), _line(col, 1));
      final y1 = _py(math.max(k.o, k.c)), y2 = _py(math.min(k.o, k.c));
      c.drawRect(Rect.fromLTWH((x - bw / 2).roundToDouble(), y1.roundToDouble(), bw, math.max(1, y2 - y1)),
          Paint()..color = col);
    }
  }

  void _series(Canvas c, List<double?> arr, Color col, double w, double Function(double) fy) {
    final a = math.max(0, start.floor() - 1), b = math.min(arr.length - 1, (start + n).ceil() + 1);
    final path = Path();
    var on = false;
    for (var i = a; i <= b; i++) {
      final v = arr[i];
      if (v == null) {
        on = false;
        continue;
      }
      final x = _cx(i.toDouble()), y = fy(v);
      if (!on) {
        path.moveTo(x, y);
        on = true;
      } else {
        path.lineTo(x, y);
      }
    }
    c.drawPath(path, _line(col, w)..strokeJoin = StrokeJoin.round);
  }

  void _overlays(Canvas c) {
    final bb = calc.bb;
    if (bb != null) {
      _series(c, bb[1], _cBb, 1, _py);
      _series(c, bb[2], _cBb, 1, _py);
      _series(c, bb[0], _cBb.withOpacity(0.66), 1, _py);
    }
    if (calc.sma != null) _series(c, calc.sma!, _cSma, 1.5, _py);
    if (calc.sma2 != null) _series(c, calc.sma2!, _cSma2, 1.5, _py);
    if (calc.ema != null) _series(c, calc.ema!, _cEma, 1.5, _py);
  }

  Offset _pt(AcPoint p) => Offset(_cx(_tIdx(p.t)), _py(p.p));

  void _drawing(Canvas c, AcDrawing o) {
    final a = _pt(o.a);
    final b = o.b == null ? null : _pt(o.b!);
    final col = o.color;
    switch (o.k) {
      case 'trend':
        c.drawLine(a, b!, _line(col, 1.8));
        break;
      case 'ray':
        var e = b!;
        if (b.dx != a.dx) {
          final m = (b.dy - a.dy) / (b.dx - a.dx);
          final xe = b.dx > a.dx ? _w + 50 : -50.0;
          e = Offset(xe, a.dy + m * (xe - a.dx));
        }
        c.drawLine(a, e, _line(col, 1.8));
        break;
      case 'hline':
        _dashed(c, Offset(0, a.dy), Offset(_w, a.dy), _line(col, 1.6), dash: 6, gap: 4);
        _label(c, _f(o.a.p), _w + 1, a.dy, col, Colors.white);
        break;
      case 'vline':
        _dashed(c, Offset(a.dx, 0), Offset(a.dx, _mainH), _line(col, 1.6), dash: 6, gap: 4);
        break;
      case 'rect':
        final r = Rect.fromPoints(a, b!);
        c.drawRect(r, Paint()..color = col.withOpacity(0.13));
        c.drawRect(r, _line(col, 1.6));
        break;
      case 'fib':
        final x0 = math.min(a.dx, b!.dx);
        final ys = [
          for (final l in _fib) _py(_inv(_tr(o.b!.p) - (_tr(o.b!.p) - _tr(o.a.p)) * l)),
        ];
        for (var i = 0; i < _fib.length; i++) {
          if (i > 0) {
            c.drawRect(Rect.fromLTRB(x0, math.min(ys[i], ys[i - 1]), _w, math.max(ys[i], ys[i - 1])),
                Paint()..color = _fibCol[i].withOpacity(0.1));
          }
          c.drawLine(Offset(x0, ys[i]), Offset(_w, ys[i]), _line(_fibCol[i], 1));
          final price = _inv(_tr(o.b!.p) - (_tr(o.b!.p) - _tr(o.a.p)) * _fib[i]);
          _text(c, '${PriceFormat.toFa(_fib[i].toString())}  (${_f(price)})', Offset(x0 + 4, ys[i] - 13),
              _ts(_fibCol[i], 10));
        }
        _dashed(c, a, b, _line(const Color(0xFF787B86), 1), dash: 4, gap: 3);
        break;
      case 'text':
        final tp = TextPainter(
          text: TextSpan(text: o.txt, style: _ts(Colors.white, 12)),
          textDirection: TextDirection.rtl,
        )..layout(maxWidth: 220);
        final r = Rect.fromLTWH(a.dx, a.dy - 11, tp.width + 12, math.max(22, tp.height + 6));
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), Paint()..color = col);
        tp.paint(c, Offset(a.dx + 6, r.top + (r.height - tp.height) / 2));
        break;
      case 'measure':
        final dp = o.b!.p - o.a.p;
        final pc = dp / (o.a.p == 0 ? 1 : o.a.p) * 100;
        final bars2 = (_tIdx(o.b!.t) - _tIdx(o.a.t)).round();
        final mc = dp >= 0 ? AppColors.up : AppColors.down;
        final r = Rect.fromPoints(a, b!);
        c.drawRect(r, Paint()..color = mc.withOpacity(0.15));
        c.drawRect(r, _line(mc, 1));
        final txt =
            '${_f(dp)}  (${PriceFormat.toFa('${pc >= 0 ? '+' : ''}${pc.toStringAsFixed(2)}')}٪)  ·  ${PriceFormat.toFa('${bars2.abs()}')} کندل';
        _label(c, txt, r.center.dx - 70, r.top - 12, mc, Colors.white);
        break;
    }
  }

  void _lastPrice(Canvas c) {
    final l = bars.last;
    final y = _py(l.c);
    if (y < 0 || y > _mainH) return;
    final col = l.c >= l.o ? AppColors.up : AppColors.down;
    _dashed(c, Offset(0, y), Offset(_w, y), _line(col, 1), dash: 4, gap: 3);
    _label(c, _f(l.c), _w + 1, y, col, Colors.white);
  }

  void _pane(Canvas c, String k, double y0, Size size) {
    final h = kAcSubH - 6;
    double lo = 0, hi = 100;
    List<double?> flat = const [];
    if (k == 'macd') flat = [...calc.macd![0], ...calc.macd![1], ...calc.macd![2]];
    if (k == 'atr') flat = calc.atr!;
    if (k == 'macd' || k == 'atr') {
      lo = double.infinity;
      hi = -double.infinity;
      for (final v in flat) {
        if (v == null) continue;
        lo = math.min(lo, v);
        hi = math.max(hi, v);
      }
      if (k == 'macd') {
        lo = math.min(lo, 0);
        hi = math.max(hi, 0);
      }
      if (!lo.isFinite) {
        lo = 0;
        hi = 1;
      }
      if (hi == lo) hi = lo + 1;
      final pd = (hi - lo) * 0.1;
      lo -= pd;
      hi += pd;
    }
    double fy(double v) => y0 + 4 + h * (1 - (v - lo) / (hi - lo));
    c.drawLine(Offset(0, y0 + 0.5), Offset(size.width, y0 + 0.5), _line(pal.border, 1));
    c.save();
    c.clipRect(Rect.fromLTWH(0, y0 + 1, _w, kAcSubH - 2));
    final dash = _line(pal.subtext.withOpacity(0.5), 1);
    if (k == 'rsi') {
      for (final v in [30.0, 70.0]) {
        _dashed(c, Offset(0, fy(v)), Offset(_w, fy(v)), dash, dash: 4, gap: 3);
      }
      _series(c, calc.rsi!, _cRsi, 1.5, fy);
    } else if (k == 'stoch') {
      for (final v in [20.0, 80.0]) {
        _dashed(c, Offset(0, fy(v)), Offset(_w, fy(v)), dash, dash: 4, gap: 3);
      }
      _series(c, calc.stoch![0], _cMacd, 1.4, fy);
      _series(c, calc.stoch![1], _cSma, 1.4, fy);
    } else if (k == 'atr') {
      _series(c, calc.atr!, _cEma, 1.5, fy);
    } else {
      final z = fy(0);
      c.drawLine(Offset(0, z), Offset(_w, z), dash);
      final hist = calc.macd![2];
      final bw = math.max(1.0, _cw * 0.6);
      for (var i = math.max(0, start.floor() - 1);
          i <= math.min(hist.length - 1, (start + n).ceil() + 1);
          i++) {
        final v = hist[i];
        if (v == null) continue;
        final yy = fy(v);
        c.drawRect(Rect.fromLTRB(_cx(i.toDouble()) - bw / 2, math.min(yy, z), _cx(i.toDouble()) + bw / 2, math.max(yy, z) + 0.5),
            Paint()..color = (v >= 0 ? AppColors.up : AppColors.down).withOpacity(0.67));
      }
      _series(c, calc.macd![0], _cMacd, 1.4, fy);
      _series(c, calc.macd![1], _cSma, 1.4, fy);
    }
    c.restore();
    final marks = k == 'rsi'
        ? [30.0, 70.0]
        : k == 'stoch'
            ? [20.0, 80.0]
            : [lo + (hi - lo) * 0.15, lo + (hi - lo) * 0.85];
    for (final v in marks) {
      _text(c, k == 'rsi' || k == 'stoch' ? PriceFormat.toFa(v.toStringAsFixed(0)) : _f(v, 2),
          Offset(_w + 5, fy(v)), _ts(pal.subtext), vcenter: true, maxW: kAcAxisW - 4);
    }
    final i = _hover();
    String v(List<double?>? a) => a == null || a[i] == null ? '-' : _f(a[i]!, 2);
    final I = spec.ind;
    final label = k == 'rsi'
        ? 'RSI (${PriceFormat.toFa('${I['rsi']!.p}')})  ${v(calc.rsi)}'
        : k == 'atr'
            ? 'ATR (۱۴)  ${v(calc.atr)}'
            : k == 'macd'
                ? 'MACD (۱۲,۲۶,۹)  ${v(calc.macd?[0])} / ${v(calc.macd?[1])} / ${v(calc.macd?[2])}'
                : 'Stoch (۱۴,۳,۳)  %K ${v(calc.stoch?[0])}  %D ${v(calc.stoch?[1])}';
    _text(c, label, Offset(8, y0 + 7), _ts(pal.text, 10));
  }

  int _hover() => (cross ?? bars.length - 1).clamp(0, bars.length - 1);

  void _timeAxis(Canvas c, Size size) {
    final y = size.height - kAcTimeH;
    c.drawLine(Offset(0, y + 0.5), Offset(size.width, y + 0.5), _line(pal.border, 1));
    final s = math.max(1, (90 / _cw).round());
    for (var i = (math.max(0, start) / s).ceil() * s; i < start + n && i < raw.length; i += s) {
      final x = _cx(i.toDouble());
      if (x < 24 || x > _w - 24) continue;
      final d = raw[i].d;
      _text(c, d.length > 5 ? d.substring(spec.tf == '1M' ? 0 : 5, spec.tf == '1M' ? math.min(7, d.length) : d.length) : d,
          Offset(x, y + kAcTimeH / 2), _ts(pal.subtext), align: TextAlign.center, vcenter: true);
    }
  }

  void _crossHair(Canvas c, Size size) {
    final i = cross;
    if (i == null || i < 0 || i >= bars.length) return;
    final x = _cx(i.toDouble());
    _dashed(c, Offset(x, 0), Offset(x, size.height - kAcTimeH), _line(pal.subtext, 1), dash: 4, gap: 4);
    final cl = bars[i].c;
    final y = _py(cl);
    if (y >= 0 && y <= _mainH) {
      _dashed(c, Offset(0, y), Offset(_w, y), _line(pal.subtext, 1), dash: 4, gap: 4);
      _label(c, _f(cl), _w + 1, y, pal.text, pal.card);
    }
  }

  void _legend(Canvas c) {
    final i = _hover();
    final b = raw[math.min(i, raw.length - 1)];
    final p = i > 0 ? raw[math.min(i - 1, raw.length - 1)] : b;
    final chg = (b.c - p.c) / (p.c == 0 ? 1 : p.c) * 100;
    _text(c, '$name  ·  ${_tfLabel(spec.tf)}', const Offset(8, 5), _ts(pal.text, 11, FontWeight.w700));
    final s2 =
        'O ${_f(b.o)}  H ${_f(b.h)}  L ${_f(b.l)}  C ${_f(b.c)}  ${PriceFormat.toFa('${chg >= 0 ? '+' : ''}${chg.toStringAsFixed(2)}')}٪';
    _text(c, s2, const Offset(8, 21), _ts(chg >= 0 ? AppColors.up : AppColors.down, 10), maxW: _w - 10);
    var y = 37.0;
    void add(String t, Color col) {
      _text(c, t, Offset(8, y), _ts(col, 10));
      y += 14;
    }

    String at(List<double?>? a) => a == null || i >= a.length || a[i] == null ? '-' : _f(a[i]!);
    final I = spec.ind;
    if (calc.sma != null) add('SMA ${PriceFormat.toFa('${I['sma']!.p}')}  ${at(calc.sma)}', _cSma);
    if (calc.sma2 != null) add('SMA ${PriceFormat.toFa('${I['sma2']!.p}')}  ${at(calc.sma2)}', _cSma2);
    if (calc.ema != null) add('EMA ${PriceFormat.toFa('${I['ema']!.p}')}  ${at(calc.ema)}', _cEma);
    if (calc.bb != null) add('Bollinger ${PriceFormat.toFa('${I['bb']!.p}')}  ${at(calc.bb![2])} ~ ${at(calc.bb![1])}', _cBb);
  }

  @override
  bool shouldRepaint(covariant AcPainter old) => true;
}

String _tfLabel(String tf) {
  switch (tf) {
    case '15m':
      return '۱۵ دقیقه';
    case '1h':
      return '۱ ساعت';
    case '4h':
      return '۴ ساعت';
    case '1w':
      return 'هفتگی';
    case '1M':
      return 'ماهانه';
    default:
      return 'روزانه';
  }
}
