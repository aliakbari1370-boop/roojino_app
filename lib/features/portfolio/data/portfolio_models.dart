import '../../../core/utils/price_format.dart';

double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0.0;
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
String _s(dynamic v) => v == null ? '' : '$v';

/// ارقام فارسی/عربی و جداکننده‌ها → ASCII برای ارسال به سرور.
String faToEn(String input) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in input.split('')) {
    final i = fa.indexOf(ch);
    final j = ar.indexOf(ch);
    if (i >= 0) {
      b.write(i);
    } else if (j >= 0) {
      b.write(j);
    } else if (ch == '٫') {
      b.write('.');
    } else if (ch == '٬' || ch == ',' || ch == ' ') {
      continue;
    } else {
      b.write(ch);
    }
  }
  return b.toString();
}

/// تبدیل متن ورودی به عدد (null اگر نامعتبر).
double? parseNum(String input) {
  final s = faToEn(input.trim());
  if (s.isEmpty || !RegExp(r'^\d+(\.\d+)?$').hasMatch(s)) return null;
  return double.tryParse(s);
}

/// مقدار با حداکثر ۶ رقم اعشار بدون صفرهای بی‌مصرف، فارسی.
String fmtQty(double v) {
  var s = v.toStringAsFixed(6);
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  final parts = s.split('.');
  final head = PriceFormat.format(double.tryParse(parts[0]) ?? 0);
  return parts.length > 1 ? '$head٫${PriceFormat.toFa(parts[1])}' : head;
}

class PfGroupShare {
  const PfGroupShare({required this.key, required this.label, required this.value});
  final String key, label;
  final double value;

  factory PfGroupShare.fromJson(Map<String, dynamic> j) =>
      PfGroupShare(key: _s(j['key']), label: _s(j['label']), value: _d(j['value']));
}

class PfTotals {
  const PfTotals({
    this.invested = 0,
    this.currentValue = 0,
    this.unrealized = 0,
    this.realized = 0,
    this.totalPnl = 0,
    this.pct = 0,
    this.groups = const [],
  });
  final double invested, currentValue, unrealized, realized, totalPnl, pct;
  final List<PfGroupShare> groups;

  factory PfTotals.fromJson(Map<String, dynamic> j) => PfTotals(
        invested: _d(j['invested']),
        currentValue: _d(j['current_value']),
        unrealized: _d(j['unrealized']),
        realized: _d(j['realized']),
        totalPnl: _d(j['total_pnl']),
        pct: _d(j['pct']),
        groups: j['by_group'] is List
            ? [
                for (final e in j['by_group'] as List)
                  if (e is Map) PfGroupShare.fromJson(Map<String, dynamic>.from(e))
              ]
            : const [],
      );
}

/// خلاصه‌ی یک سبد در لیست.
class PortfolioSummary {
  const PortfolioSummary({
    required this.id,
    required this.name,
    this.note,
    this.invested = 0,
    this.currentValue = 0,
    this.unrealized = 0,
    this.pct = 0,
    this.nAssets = 0,
    this.updatedAt = '',
  });
  final int id;
  final String name;
  final String? note;
  final double invested, currentValue, unrealized, pct;
  final int nAssets;
  final String updatedAt;

  factory PortfolioSummary.fromJson(Map<String, dynamic> j) => PortfolioSummary(
        id: _i(j['id']),
        name: _s(j['name']),
        note: j['note'] == null ? null : _s(j['note']),
        invested: _d(j['invested']),
        currentValue: _d(j['current_value']),
        unrealized: _d(j['unrealized']),
        pct: _d(j['pct']),
        nAssets: _i(j['n_assets']),
        updatedAt: _s(j['updated_at']),
      );
}

class Holding {
  const Holding({
    required this.assetType,
    required this.assetKey,
    required this.name,
    this.grp = '',
    this.unit = '',
    this.decimals = 0,
    this.netQty = 0,
    this.avgBuy = 0,
    this.currentPrice = 0,
    this.currentValue = 0,
    this.invested = 0,
    this.unrealized = 0,
    this.pct = 0,
    this.realized = 0,
    this.dayPct = 0,
  });
  final String assetType, assetKey, name, grp, unit;
  final int decimals;
  final double netQty, avgBuy, currentPrice, currentValue, invested, unrealized, pct, realized, dayPct;

  factory Holding.fromJson(Map<String, dynamic> j) => Holding(
        assetType: _s(j['asset_type']),
        assetKey: _s(j['asset_key']),
        name: _s(j['name']),
        grp: _s(j['grp']),
        unit: _s(j['unit']),
        decimals: _i(j['decimals']),
        netQty: _d(j['net_qty']),
        avgBuy: _d(j['avg_buy']),
        currentPrice: _d(j['current_price']),
        currentValue: _d(j['current_value']),
        invested: _d(j['invested_remaining']),
        unrealized: _d(j['unrealized']),
        pct: _d(j['pct']),
        realized: _d(j['realized']),
        dayPct: _d(j['day_pct']),
      );
}

class PfTx {
  const PfTx({
    required this.id,
    required this.assetType,
    required this.assetKey,
    required this.name,
    required this.side,
    this.qty = 0,
    this.price = 0,
    this.fee = 0,
    this.total = 0,
    this.txAt = '',
    this.txAtFa = '',
    this.note,
  });
  final int id, fee;
  final String assetType, assetKey, name, side, txAt, txAtFa;
  final double qty, price, total;
  final String? note;

  bool get isBuy => side == 'buy';

  factory PfTx.fromJson(Map<String, dynamic> j) => PfTx(
        id: _i(j['id']),
        assetType: _s(j['asset_type']),
        assetKey: _s(j['asset_key']),
        name: _s(j['name']),
        side: _s(j['side']),
        qty: _d(j['qty']),
        price: _d(j['price']),
        fee: _i(j['fee']),
        total: _d(j['total']),
        txAt: _s(j['tx_at']),
        txAtFa: _s(j['tx_at_fa']),
        note: j['note'] == null ? null : _s(j['note']),
      );
}

class PortfolioDetail {
  const PortfolioDetail({
    required this.id,
    required this.name,
    this.note,
    this.totals = const PfTotals(),
    this.holdings = const [],
    this.txs = const [],
    this.timeFa = '',
  });
  final int id;
  final String name;
  final String? note;
  final PfTotals totals;
  final List<Holding> holdings;
  final List<PfTx> txs;
  final String timeFa;

  factory PortfolioDetail.fromJson(Map<String, dynamic> j) => PortfolioDetail(
        id: _i(j['id']),
        name: _s(j['name']),
        note: j['note'] == null ? null : _s(j['note']),
        totals: j['summary'] is Map
            ? PfTotals.fromJson(Map<String, dynamic>.from(j['summary'] as Map))
            : const PfTotals(),
        holdings: j['holdings'] is List
            ? [
                for (final e in j['holdings'] as List)
                  if (e is Map) Holding.fromJson(Map<String, dynamic>.from(e))
              ]
            : const [],
        txs: j['txs'] is List
            ? [
                for (final e in j['txs'] as List)
                  if (e is Map) PfTx.fromJson(Map<String, dynamic>.from(e))
              ]
            : const [],
        timeFa: _s(j['time_fa']),
      );
}

class PfListResult {
  const PfListResult(this.items, {this.isCached = false, this.savedAt});
  final List<PortfolioSummary> items;
  final bool isCached;
  final DateTime? savedAt;

  double get totalValue => items.fold(0.0, (a, b) => a + b.currentValue);
  double get totalInvested => items.fold(0.0, (a, b) => a + b.invested);
  double get totalUnrealized => items.fold(0.0, (a, b) => a + b.unrealized);
}

class PfDetailResult {
  const PfDetailResult(this.data, {this.isCached = false, this.savedAt});
  final PortfolioDetail data;
  final bool isCached;
  final DateTime? savedAt;
}
