import 'dart:math' as math;

/// توابع خالص ماشین‌حساب؛ بدون Dio و بدون وابستگی به UI.
class ToolsCalc {
  ToolsCalc._();

  static const double mithqalGram = 4.6083;
  static const double ounceGram = 31.1035;
  /// وزن طلای خالص (گرم) = وزن کل × ۰٫۹ (عیار ۹۰۰): ۸٫۱۳۳ / ۴٫۰۶۶۵ / ۲٫۰۳۳۲۵ / ۱
  static const double coinFineness = 0.9;
  static const Map<String, double> coinWeights = {
    'sekeh-emami': 8.133 * coinFineness,
    'sekeh-nim': 4.0665 * coinFineness,
    'sekeh-rob': 2.03325 * coinFineness,
    'sekeh-gerami': 1.0 * coinFineness,
  };

  /// قیمت بازار سکه در اتحادیه (حباب باید نسبت به قیمت واقعی بازار سنجیده شود).
  static const Map<String, String> coinUnionSlugs = {
    'sekeh-emami': 'union-sekeh-new',
    'sekeh-nim': 'union-sekeh-nim',
    'sekeh-rob': 'union-sekeh-rob',
    'sekeh-gerami': 'union-sekeh-gerami',
  };

  /// ارقام فارسی/عربی و جداکننده‌ها ← عدد انگلیسی (معادل Fa.en)
  static String en(String s) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = fa.indexOf(ch);
      final j = ar.indexOf(ch);
      if (i >= 0) {
        b.write(i);
      } else if (j >= 0) {
        b.write(j);
      } else if (ch == '٫') {
        b.write('.');
      } else if (ch == '٬' || ch == ',') {
        continue;
      } else {
        b.write(ch);
      }
    }
    return b.toString();
  }

  static double num(String s) {
    final v = double.tryParse(en(s).replaceAll(RegExp(r'\s'), ''));
    return v == null || v.isNaN || v.isInfinite ? 0 : v;
  }

  static double r2(double v) =>
      v.isNaN || v.isInfinite ? 0 : (v * 100).roundToDouble() / 100;

  static double toman(double price, String unit, double usd) =>
      unit == 'دلار' ? price * usd : price;

  /// مبدل با دلار واسط مثل tools.blade.php
  static double convert(double amount, double fromPrice, double toPrice,
      String fromUnit, String toUnit,
      {required double usd}) {
    final a = toman(fromPrice, fromUnit, usd);
    final b = toman(toPrice, toUnit, usd);
    if (b <= 0) return 0;
    return r2(amount * a / b);
  }

  /// حباب سکه: ارزش ذاتی = وزن × قیمت گرم ۲۴
  static Map<String, dynamic> bubbleCoin(
      double marketPrice, double geram24Price, double weight) {
    final iv = geram24Price * weight;
    if (iv <= 0 || marketPrice <= 0) {
      return {'ok': false, 'intrinsic': 0.0, 'diff': 0.0, 'pct': 0.0, 'status': 'نامشخص'};
    }
    final diff = marketPrice - iv;
    final pct = diff / iv * 100;
    final dirty = pct.abs() < 0.05;
    return {
      'ok': true,
      'intrinsic': r2(iv),
      'diff': r2(diff),
      'pct': dirty ? 0.0 : r2(pct),
      'status': pct < 0 ? 'زیر قیمت' : (pct <= 10 ? 'منطقی' : 'زیاد'),
    };
  }

  /// ورودی: مقدارها و قیمت‌ها با کلید g18,g24,se,sn,sr,usd
  static Map<String, double> assetValue(
      Map<String, double> qty, Map<String, double> price) {
    final out = <String, double>{};
    var t = 0.0;
    for (final k in qty.keys) {
      final v = (qty[k] ?? 0) * (price[k] ?? 0);
      out[k] = r2(v);
      t += v;
    }
    out['total'] = r2(t);
    final usd = price['usd'] ?? 0;
    out['totalUsd'] = usd > 0 ? r2(t / usd) : 0;
    return out;
  }

  /// سود ساده‌ی ماهانه: p × r٪ × m / 12
  static Map<String, double> deposit(double p, double r, double m) {
    final profit = p * r / 100 * m / 12;
    return {'profit': r2(profit), 'final': r2(p + profit)};
  }

  /// تبدیل واحد طلا: amount × unitGram ← گرم؛ k = عیار
  static Map<String, double> unitConvert(
      double amount, double unitGram, double karat, double? gram24Price) {
    final g = amount * unitGram;
    final pure = g * karat / 24;
    return {
      'gram': r2(g),
      'mithqal': (g / mithqalGram * 10000).roundToDouble() / 10000,
      'ounce': (g / ounceGram * 100000).roundToDouble() / 100000,
      'pure24': (pure * 10000).roundToDouble() / 10000,
      'value': gram24Price == null ? 0 : r2(pure * gram24Price),
    };
  }

  static Map<String, double> pnl(
      double buy, double sell, double qty, double feePct, double taxPct) {
    final fee = feePct / 100;
    final cost = buy * qty * (1 + fee);
    final rev = sell * qty * (1 - fee);
    final gross = rev - cost;
    final tax = gross > 0 ? gross * taxPct / 100 : 0.0;
    final net = gross - tax;
    return {
      'cost': r2(cost),
      'revenue': r2(rev),
      'tax': r2(tax),
      'net': r2(net),
      'pct': cost > 0 ? r2(net / cost * 100) : 0,
    };
  }

  /// طلای ساخته‌شده؛ مالیات فقط روی اجرت + سود
  static Map<String, double> madeGold(double weight, double karat,
      double wagePct, double profitPct, double taxPct, double gram24) {
    final gp = gram24 * karat / 24;
    final raw = weight * gp;
    final wage = raw * wagePct / 100;
    final profit = (raw + wage) * profitPct / 100;
    final tax = (wage + profit) * taxPct / 100;
    return {
      'gramPrice': r2(gp),
      'raw': r2(raw),
      'wage': r2(wage),
      'profit': r2(profit),
      'tax': r2(tax),
      'total': r2(raw + wage + profit + tax),
    };
  }

  static Map<String, double>? loan(double p, double annualPct, int n) {
    if (p <= 0 || n <= 0) return null;
    final r = annualPct / 1200;
    final m = r > 0 ? p * r / (1 - math.pow(1 + r, -n)) : p / n;
    final tot = m * n;
    return {'monthly': r2(m), 'total': r2(tot), 'interest': r2(tot - p)};
  }

  static Map<String, double>? compound(
      double p, double add, double annualPct, double years) {
    final n = (years * 12).round();
    if (n <= 0 || n > 1200) return null;
    final r = annualPct / 1200;
    var v = p;
    var put = p;
    for (var i = 0; i < n; i++) {
      v = v * (1 + r) + add;
      put += add;
    }
    return {'deposited': r2(put), 'final': r2(v), 'profit': r2(v - put)};
  }

  /// هر خط: «مقدار قیمت»
  static Map<String, double>? avg(String lines, double now) {
    var q = 0.0;
    var c = 0.0;
    for (final l in en(lines).split('\n')) {
      final m = l.trim().split(RegExp(r'\s+'));
      if (m.length < 2) continue;
      final a = double.tryParse(m[0]) ?? 0;
      final b = double.tryParse(m[1]) ?? 0;
      if (a > 0 && b > 0) {
        q += a;
        c += a * b;
      }
    }
    if (q <= 0) return null;
    final av = c / q;
    final out = <String, double>{'qty': r2(q), 'cost': r2(c), 'avg': r2(av)};
    if (now > 0) {
      out['pl'] = r2((now - av) * q);
      out['plPct'] = r2((now / av - 1) * 100);
    }
    return out;
  }

  static Map<String, double>? risk(double capital, double riskPct,
      double entry, double stop, double target) {
    final d = (entry - stop).abs();
    if (capital <= 0 || entry <= 0 || d <= 0 || riskPct <= 0) return null;
    final loss = capital * riskPct / 100;
    final q = loss / d;
    final out = <String, double>{
      'loss': r2(loss),
      'qty': (q * 10000).roundToDouble() / 10000,
      'value': r2(q * entry),
      'ofCapital': r2(q * entry / capital * 100),
    };
    if (target > 0 && ((target > entry) == (entry > stop))) {
      out['rr'] = r2((target - entry).abs() / d);
    }
    return out;
  }

  static Map<String, double>? inflation(double p, double ratePct, double years) {
    if (p <= 0 || years < 0 || years > 100) return null;
    final k = math.pow(1 + ratePct / 100, years).toDouble();
    return {
      'power': r2(p / k),
      'needed': r2(p * k),
      'loss': r2((1 - 1 / k) * 100),
    };
  }
}
