import 'portfolio_models.dart';

double _d(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(faToEn('${v ?? ''}')) ?? 0;
}

String _s(dynamic v) => v == null ? '' : '$v';

List<Map<String, dynamic>> _maps(dynamic v) => v is List
    ? [
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e)
      ]
    : <Map<String, dynamic>>[];

/// هدف مالی یک سبد.
class PfGoal {
  const PfGoal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.targetAmountFa,
    this.targetAt,
    this.targetAtFa,
    this.daysLeft,
    required this.currentValue,
    required this.pct,
  });

  factory PfGoal.fromJson(Map<String, dynamic> j) => PfGoal(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        title: _s(j['title']),
        targetAmount: _d(j['target_amount']),
        targetAmountFa: _s(j['target_amount_fa']),
        targetAt: j['target_at'] == null ? null : _s(j['target_at']),
        targetAtFa: j['target_at_fa'] == null ? null : _s(j['target_at_fa']),
        daysLeft: j['days_left'] is num ? (j['days_left'] as num).toInt() : null,
        currentValue: _d(j['current_value']),
        pct: _d(j['pct']),
      );

  final int id;
  final String title;
  final double targetAmount;
  final String targetAmountFa;
  final String? targetAt;
  final String? targetAtFa;
  final int? daysLeft;
  final double currentValue;
  final double pct;
}

class PfGoalsResult {
  const PfGoalsResult(this.items, {this.isCached = false, this.savedAt});
  final List<PfGoal> items;
  final bool isCached;
  final DateTime? savedAt;
}

class PfCurvePoint {
  const PfCurvePoint(this.d, this.value, this.invested);
  final String d;
  final double value, invested;
}

class PfAssetPnl {
  const PfAssetPnl(this.key, this.name, this.pnl, this.pct);
  final String key, name;
  final double pnl, pct;
}

class PfMonth {
  const PfMonth(this.label, this.value, this.pnl);
  final String label;
  final double value, pnl;
}

/// گزارش عملکرد سبد.
class PfReport {
  const PfReport({
    required this.range,
    required this.startDate,
    required this.endDate,
    required this.startValue,
    required this.endValue,
    required this.pnl,
    required this.pct,
    required this.realized,
    required this.curve,
    required this.usd,
    required this.gold,
    required this.byAsset,
    required this.monthly,
    required this.summaryFa,
  });

  factory PfReport.fromJson(Map<String, dynamic> j) {
    final bench = j['bench'] is Map ? Map<String, dynamic>.from(j['bench'] as Map) : <String, dynamic>{};
    List<double> nums(dynamic v) => v is List ? [for (final e in v) _d(e)] : <double>[];
    return PfReport(
      range: _s(j['range']),
      startDate: _s(j['start_date']),
      endDate: _s(j['end_date']),
      startValue: _d(j['start_value']),
      endValue: _d(j['end_value']),
      pnl: _d(j['pnl']),
      pct: _d(j['pct']),
      realized: _d(j['realized']),
      curve: [
        for (final m in _maps(j['curve'])) PfCurvePoint(_s(m['d']), _d(m['value']), _d(m['invested']))
      ],
      usd: nums(bench['usd']),
      gold: nums(bench['gold']),
      byAsset: [
        for (final m in _maps(j['by_asset'])) PfAssetPnl(_s(m['key']), _s(m['name']), _d(m['pnl']), _d(m['pct']))
      ],
      monthly: [
        for (final m in _maps(j['monthly'])) PfMonth(_s(m['m_fa'] ?? m['m']), _d(m['value']), _d(m['pnl']))
      ],
      summaryFa: _s(j['summary_fa']),
    );
  }

  final String range, startDate, endDate, summaryFa;
  final double startValue, endValue, pnl, pct, realized;
  final List<PfCurvePoint> curve;
  final List<double> usd, gold;
  final List<PfAssetPnl> byAsset;
  final List<PfMonth> monthly;

  bool get hasCurve => curve.length >= 2;
}

class PfReportResult {
  const PfReportResult(this.data, {this.isCached = false, this.savedAt});
  final PfReport data;
  final bool isCached;
  final DateTime? savedAt;
}
