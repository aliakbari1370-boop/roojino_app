class Candle {
  const Candle({
    required this.t,
    required this.d,
    required this.o,
    required this.h,
    required this.l,
    required this.c,
  });

  final int t;
  final String d;
  final double o;
  final double h;
  final double l;
  final double c;

  static double _d(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0.0;

  factory Candle.fromJson(Map<String, dynamic> j) => Candle(
        t: j['t'] is num ? (j['t'] as num).toInt() : 0,
        d: '${j['d'] ?? ''}',
        o: _d(j['o']),
        h: _d(j['h']),
        l: _d(j['l']),
        c: _d(j['c']),
      );

  Map<String, dynamic> toJson() =>
      {'t': t, 'd': d, 'o': o, 'h': h, 'l': l, 'c': c};
}
