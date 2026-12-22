import 'dart:math' as math;
import 'dart:ui' show Color;

import '../../detail/data/candle_model.dart';

/// نقطهٔ زمان/قیمت (زمان بر حسب ثانیه، مثل سایت).
class AcPoint {
  const AcPoint(this.t, this.p);
  final double t;
  final double p;

  static AcPoint? from(dynamic v) {
    if (v is! Map) return null;
    final t = v['t'], p = v['p'];
    if (t is! num || p is! num) return null;
    return AcPoint(t.toDouble(), p.toDouble());
  }
}

/// یک ابزار رسم‌شده روی نمودار تحلیل: trend, ray, hline, vline, rect, fib, text, measure
class AcDrawing {
  const AcDrawing(this.k, this.a, this.b, this.color, this.txt);
  final String k;
  final AcPoint a;
  final AcPoint? b;
  final Color color;
  final String txt;

  static Color _col(dynamic v) {
    final s = '$v';
    if (RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(s)) {
      return Color(0xFF000000 | int.parse(s.substring(1), radix: 16));
    }
    return const Color(0xFF2962FF);
  }

  static AcDrawing? from(dynamic v) {
    if (v is! Map) return null;
    final k = '${v['k']}';
    const kinds = ['trend', 'ray', 'hline', 'vline', 'rect', 'fib', 'text', 'measure'];
    if (!kinds.contains(k)) return null;
    final a = AcPoint.from(v['a']);
    if (a == null) return null;
    AcPoint? b;
    if (!['hline', 'vline', 'text'].contains(k)) {
      b = AcPoint.from(v['b']);
      if (b == null) return null;
    }
    return AcDrawing(k, a, b, _col(v['col']), '${v['txt'] ?? ''}');
  }
}

class AcInd {
  AcInd(this.on, this.p);
  bool on;
  int p;
}

/// وضعیت نمودار ذخیره‌شدهٔ تحلیل (همان state سایت).
class AcSpec {
  AcSpec({
    required this.slug,
    required this.tf,
    required this.type,
    required this.log,
    required this.ind,
    required this.drawings,
  });

  final String slug;
  final String tf; // 15m,1h,4h,1d,1w,1M
  String type; // candle | ha | line | area
  bool log;
  final Map<String, AcInd> ind;
  final List<AcDrawing> drawings;

  static Map<String, AcInd> defaults() => {
        'sma': AcInd(true, 20),
        'sma2': AcInd(false, 50),
        'ema': AcInd(false, 21),
        'bb': AcInd(false, 20),
        'rsi': AcInd(false, 14),
        'macd': AcInd(false, 0),
        'stoch': AcInd(false, 0),
        'atr': AcInd(false, 0),
      };

  static AcSpec? fromJson(dynamic j) {
    if (j is! Map) return null;
    final slug = '${j['slug'] ?? ''}';
    if (slug.isEmpty) return null;
    final ind = defaults();
    final raw = j['ind'];
    if (raw is Map) {
      for (final k in ind.keys) {
        final x = raw[k];
        if (x is Map) {
          ind[k]!.on = x['on'] == true;
          final p = x['p'];
          if (p is num && p >= 2 && p <= 400) ind[k]!.p = p.toInt();
        }
      }
    }
    final t = '${j['type'] ?? 'candle'}';
    final dr = <AcDrawing>[];
    if (j['drawings'] is List) {
      for (final o in (j['drawings'] as List)) {
        final d = AcDrawing.from(o);
        if (d != null) dr.add(d);
      }
    }
    return AcSpec(
      slug: slug,
      tf: '${j['tf'] ?? '1d'}',
      type: ['candle', 'ha', 'line', 'area'].contains(t) ? t : 'candle',
      log: j['log'] == true,
      ind: ind,
      drawings: dr,
    );
  }
}

/// محاسبات اندیکاتور؛ همان فرمول‌های cp-core.js سایت.
class AcMath {
  static List<double?> sma(List<double> a, int n) {
    final r = <double?>[];
    for (var i = 0; i < a.length; i++) {
      if (i < n - 1) {
        r.add(null);
        continue;
      }
      var s = 0.0;
      for (var j = i - n + 1; j <= i; j++) {
        s += a[j];
      }
      r.add(s / n);
    }
    return r;
  }

  static List<double?> emaN(List<double?> a, int n) {
    final r = <double?>[];
    final k = 2 / (n + 1);
    double? p;
    var cnt = 0;
    var s = 0.0;
    for (final v in a) {
      if (v == null) {
        r.add(null);
        continue;
      }
      cnt++;
      if (p == null) {
        s += v;
        if (cnt == n) {
          p = s / n;
          r.add(p);
        } else {
          r.add(null);
        }
      } else {
        p = v * k + p * (1 - k);
        r.add(p);
      }
    }
    return r;
  }

  static List<double?> ema(List<double> a, int n) => emaN(a, n);

  /// [middle, upper, lower]
  static List<List<double?>> bb(List<double> c, int n, double k) {
    final m = sma(c, n);
    final u = <double?>[];
    final l = <double?>[];
    for (var i = 0; i < c.length; i++) {
      final mi = m[i];
      if (mi == null) {
        u.add(null);
        l.add(null);
        continue;
      }
      var s = 0.0;
      for (var j = i - n + 1; j <= i; j++) {
        s += (c[j] - mi) * (c[j] - mi);
      }
      final sd = math.sqrt(s / n);
      u.add(mi + k * sd);
      l.add(mi - k * sd);
    }
    return [m, u, l];
  }

  static List<double?> rsi(List<double> c, int n) {
    final r = <double?>[null];
    var g = 0.0, l = 0.0;
    for (var i = 1; i < c.length; i++) {
      final d = c[i] - c[i - 1];
      final u = d > 0 ? d : 0.0;
      final w = d < 0 ? -d : 0.0;
      if (i <= n) {
        g += u;
        l += w;
        if (i == n) {
          g /= n;
          l /= n;
          r.add(l == 0 ? 100 : 100 - 100 / (1 + g / l));
        } else {
          r.add(null);
        }
      } else {
        g = (g * (n - 1) + u) / n;
        l = (l * (n - 1) + w) / n;
        r.add(l == 0 ? 100 : 100 - 100 / (1 + g / l));
      }
    }
    return r;
  }

  /// [macd, signal, hist]
  static List<List<double?>> macd(List<double> c) {
    final a = ema(c, 12), b = ema(c, 26);
    final m = <double?>[];
    for (var i = 0; i < c.length; i++) {
      m.add(a[i] == null || b[i] == null ? null : a[i]! - b[i]!);
    }
    final sig = emaN(m, 9);
    final h = <double?>[];
    for (var i = 0; i < c.length; i++) {
      h.add(m[i] == null || sig[i] == null ? null : m[i]! - sig[i]!);
    }
    return [m, sig, h];
  }

  static List<double?> _smaN(List<double?> a, int n) {
    final r = <double?>[];
    for (var i = 0; i < a.length; i++) {
      var ok = i >= n - 1;
      var s = 0.0;
      if (ok) {
        for (var j = i - n + 1; j <= i; j++) {
          final v = a[j];
          if (v == null) {
            ok = false;
            break;
          }
          s += v;
        }
      }
      r.add(ok ? s / n : null);
    }
    return r;
  }

  /// [%K, %D]
  static List<List<double?>> stoch(List<Candle> bars) {
    const n = 14, sm = 3;
    final raw = <double?>[];
    for (var i = 0; i < bars.length; i++) {
      if (i < n - 1) {
        raw.add(null);
        continue;
      }
      var hh = -double.infinity, ll = double.infinity;
      for (var j = i - n + 1; j <= i; j++) {
        hh = math.max(hh, bars[j].h);
        ll = math.min(ll, bars[j].l);
      }
      raw.add(hh == ll ? 50 : (bars[i].c - ll) / (hh - ll) * 100);
    }
    final k = _smaN(raw, sm);
    return [k, _smaN(k, sm)];
  }

  static List<double?> atr(List<Candle> bars) {
    const n = 14;
    final r = <double?>[];
    double? prev;
    var sum = 0.0;
    for (var i = 0; i < bars.length; i++) {
      final b = bars[i];
      final tr = i == 0
          ? b.h - b.l
          : math.max(b.h - b.l, math.max((b.h - bars[i - 1].c).abs(), (b.l - bars[i - 1].c).abs()));
      if (i < n) {
        sum += tr;
        if (i == n - 1) {
          prev = sum / n;
          r.add(prev);
        } else {
          r.add(null);
        }
      } else {
        prev = (prev! * (n - 1) + tr) / n;
        r.add(prev);
      }
    }
    return r;
  }

  /// هایکن‌آشی
  static List<Candle> ha(List<Candle> d) {
    final out = <Candle>[];
    for (var i = 0; i < d.length; i++) {
      final x = d[i];
      final c = (x.o + x.h + x.l + x.c) / 4;
      final o = i == 0 ? (x.o + x.c) / 2 : (out[i - 1].o + out[i - 1].c) / 2;
      out.add(Candle(t: x.t, d: x.d, o: o, h: math.max(x.h, math.max(o, c)), l: math.min(x.l, math.min(o, c)), c: c));
    }
    return out;
  }

  /// تجمیع کندل روزانه به هفتگی (1w) یا ماهانه (1M)؛ بقیهٔ تایم‌فریم‌ها بدون تغییر.
  static List<Candle> aggregate(List<Candle> d, String tf) {
    if (tf != '1w' && tf != '1M') return d;
    final out = <Candle>[];
    int? key;
    for (final x in d) {
      final dt = DateTime.fromMillisecondsSinceEpoch(x.t * 1000, isUtc: true);
      final k = tf == '1w' ? ((x.t ~/ 86400) + 3) ~/ 7 : dt.year * 12 + dt.month;
      if (key == k && out.isNotEmpty) {
        final l = out.last;
        out[out.length - 1] =
            Candle(t: l.t, d: l.d, o: l.o, h: math.max(l.h, x.h), l: math.min(l.l, x.l), c: x.c);
      } else {
        out.add(x);
        key = k;
      }
    }
    return out;
  }
}
