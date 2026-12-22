class Market {
  const Market({
    required this.slug,
    required this.faName,
    required this.price,
    required this.change,
    required this.percent,
    required this.high,
    required this.low,
    required this.decimals,
    required this.unit,
    required this.updatedAtIso,
    required this.timeFa,
    this.toman,
    this.grp = '',
    this.source = '',
  });

  final String slug;
  final String faName;
  final double price;
  final double change;
  final double percent;
  final double high;
  final double low;
  final int decimals;
  final String unit;
  final String updatedAtIso;
  final String timeFa;

  /// معادل تومانی برای دارایی‌هایی که با دلار قیمت می‌خورند (کریپتو و انس)؛ null یعنی ندارد.
  final double? toman;

  /// گروه بازار (gold, currency, ...)
  final String grp;

  /// منبع آخرین قیمت (مثلاً «خبرگزاری تسنیم»)؛ خالی یعنی نامشخص.
  final String source;

  static double _d(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0.0;

  static double _round(double v, int decimals) {
    var p = 1.0;
    for (var i = 0; i < decimals; i++) {
      p *= 10;
    }
    return (v * p).roundToDouble() / p;
  }

  factory Market.fromJson(Map<String, dynamic> j) {
    final dec = j['decimals'] is num
        ? (j['decimals'] as num).toInt()
        : int.tryParse('${j['decimals'] ?? 0}') ?? 0;
    return Market(
      slug: '${j['slug'] ?? ''}',
      faName: '${j['fa_name'] ?? j['name'] ?? ''}',
      price: _round(_d(j['price']), dec),
      change: _round(_d(j['change']), dec),
      percent: _round(_d(j['percent']), 2),
      high: _round(_d(j['high']), dec),
      low: _round(_d(j['low']), dec),
      decimals: dec,
      unit: '${j['unit'] ?? ''}',
      updatedAtIso: '${j['updated_at_iso'] ?? ''}',
      timeFa: '${j['time_fa'] ?? ''}',
      toman: _d(j['toman']) > 0 ? _d(j['toman']) : null,
      grp: '${j['grp'] ?? ''}',
      source: '${j['source'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() => {
        'slug': slug,
        'fa_name': faName,
        'price': price,
        'change': change,
        'percent': percent,
        'high': high,
        'low': low,
        'decimals': decimals,
        'unit': unit,
        'updated_at_iso': updatedAtIso,
        'time_fa': timeFa,
        if (toman != null) 'toman': toman,
        'grp': grp,
        if (source.isNotEmpty) 'source': source,
      };
}
