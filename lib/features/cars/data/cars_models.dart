double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

class CarItem {
  CarItem({
    required this.slug,
    required this.brand,
    required this.name,
    this.factory,
    this.market,
    this.gapDiff,
    this.gapPct,
    this.changePct,
    this.m30,
    this.demo = false,
    this.pricedFa,
    this.hist = const [],
    this.same = const [],
  });

  final String slug, brand, name;
  final int? factory, market, gapDiff;
  final double? gapPct, changePct, m30;
  final bool demo;
  final String? pricedFa;
  final List<Map<String, dynamic>> hist;
  final List<CarItem> same;

  factory CarItem.fromJson(Map<String, dynamic> j) => CarItem(
        slug: '${j['slug'] ?? ''}',
        brand: '${j['brand'] ?? ''}',
        name: '${j['name'] ?? ''}',
        factory: _i(j['factory_price']),
        market: _i(j['market_price']),
        gapDiff: _i(j['gap_diff']),
        gapPct: _d(j['gap_pct']),
        changePct: _d(j['change_pct']),
        m30: _d(j['m30']),
        demo: j['demo'] == true || j['demo'] == 1,
        pricedFa: j['priced_fa']?.toString(),
        hist: j['hist'] is List
            ? [for (final h in j['hist'] as List) if (h is Map) Map<String, dynamic>.from(h)]
            : const [],
        same: j['same'] is List
            ? [for (final h in j['same'] as List) if (h is Map) CarItem.fromJson(Map<String, dynamic>.from(h))]
            : const [],
      );
}

class CarsCompare {
  CarsCompare(this.cols, this.best);
  final List<CarItem> cols;
  final Map<String, String?> best;

  factory CarsCompare.fromJson(Map<String, dynamic> j) {
    final b = j['best'] is Map ? Map<String, dynamic>.from(j['best'] as Map) : <String, dynamic>{};
    return CarsCompare(
      [for (final c in (j['cols'] as List? ?? const [])) if (c is Map) CarItem.fromJson(Map<String, dynamic>.from(c))],
      {for (final e in b.entries) e.key: e.value?.toString()},
    );
  }
}

class CarsSummary {
  CarsSummary({
    this.n = 0,
    this.avgGap,
    this.avgChg,
    this.nUp = 0,
    this.nDown = 0,
    this.lastFa,
    this.demo = false,
    this.up = const [],
    this.down = const [],
    this.bubble = const [],
    this.cheap = const [],
  });

  final int n, nUp, nDown;
  final double? avgGap, avgChg;
  final String? lastFa;
  final bool demo;
  final List<CarItem> up, down, bubble, cheap;

  factory CarsSummary.fromJson(Map<String, dynamic> j) {
    List<CarItem> l(String k) =>
        [for (final c in (j[k] as List? ?? const [])) if (c is Map) CarItem.fromJson(Map<String, dynamic>.from(c))];
    return CarsSummary(
      n: _i(j['n']) ?? 0,
      avgGap: _d(j['avg_gap']),
      avgChg: _d(j['avg_chg']),
      nUp: _i(j['n_up']) ?? 0,
      nDown: _i(j['n_down']) ?? 0,
      lastFa: j['last_fa']?.toString(),
      demo: j['demo'] == true,
      up: l('up'),
      down: l('down'),
      bubble: l('bubble'),
      cheap: l('cheap'),
    );
  }
}
