import 'market_model.dart';

/// آمار یک گروه از بازار (برای نمودار گستردگی و میانگین تغییر).
class GroupStat {
  const GroupStat(this.key, this.label, this.n, this.up, this.down, this.flat, this.avg);
  final String key;
  final String label;
  final int n;
  final int up;
  final int down;
  final int flat;
  final double avg;
}

/// خلاصهٔ بازار؛ همان محاسبه‌ی MarketData::overview سایت، سمت اپ و از روی همان قیمت‌ها.
class MarketStats {
  MarketStats._(this.items, this.up, this.down, this.avg, this.groups);

  final List<Market> items;
  final int up;
  final int down;
  final double avg;
  final List<GroupStat> groups;

  int get n => items.length;
  int get flat => n - up - down;

  /// شاخص حال‌وهوا ۰ تا ۱۰۰
  int get mood => n == 0 ? 50 : ((up + flat / 2) / n * 100).round();

  String get moodLabel => mood >= 65 ? 'خوش‌بینی' : (mood >= 45 ? 'خنثی' : 'نگرانی');

  static const Map<String, String> groupLabels = {
    'gold': 'طلا و سکه',
    'currency': 'ارز',
    'crypto': 'کریپتو',
    'union': 'اتحادیه',
    'stock': 'بورس',
    'global': 'جهانی',
    'fund': 'صندوق',
  };

  factory MarketStats.of(List<Market> all) {
    final items = all.where((m) => m.price > 0).toList();
    int up = 0, down = 0;
    double sum = 0;
    for (final m in items) {
      if (m.percent > 0.004) up++;
      if (m.percent < -0.004) down++;
      sum += m.percent;
    }
    final groups = <GroupStat>[];
    for (final e in groupLabels.entries) {
      final g = items.where((m) => m.grp == e.key).toList();
      if (g.isEmpty) continue;
      final gu = g.where((m) => m.percent > 0.004).length;
      final gd = g.where((m) => m.percent < -0.004).length;
      final avg = g.fold<double>(0, (a, m) => a + m.percent) / g.length;
      groups.add(GroupStat(e.key, e.value, g.length, gu, gd, g.length - gu - gd, avg));
    }
    return MarketStats._(items, up, down, items.isEmpty ? 0 : sum / items.length, groups);
  }

  static double _pos(Market m) =>
      m.high > m.low ? (m.price - m.low) / (m.high - m.low) : 0.5;

  static double _range(Market m) => m.low > 0 ? (m.high - m.low) / m.low * 100 : 0;

  List<Market> get gainers =>
      (items.where((m) => m.percent > 0).toList()..sort((a, b) => b.percent.compareTo(a.percent)))
          .take(7)
          .toList();

  List<Market> get losers =>
      (items.where((m) => m.percent < 0).toList()..sort((a, b) => a.percent.compareTo(b.percent)))
          .take(7)
          .toList();

  List<Market> get _multi => items.where((m) => m.high > m.low).toList();

  List<Market> get volatile =>
      (_multi..sort((a, b) => _range(b).compareTo(_range(a)))).take(7).toList();

  List<Market> get nearHigh =>
      (_multi..sort((a, b) => _pos(b).compareTo(_pos(a)))).take(7).toList();

  List<Market> get nearLow =>
      (_multi..sort((a, b) => _pos(a).compareTo(_pos(b)))).take(7).toList();

  List<Market> get heat => items.take(60).toList();

  /// جایگاه قیمت در دامنه‌ی امروز (۰ تا ۱)
  static double position(Market m) => _pos(m).clamp(0.0, 1.0);

  /// درصد دامنه‌ی امروز (بالا تا پایین)
  static double dayRange(Market m) => _range(m);
}
