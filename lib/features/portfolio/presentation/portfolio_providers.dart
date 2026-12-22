import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../detail/data/detail_repository.dart';
import '../data/portfolio_models.dart';
import '../data/portfolio_repository.dart';

final pfListProvider = FutureProvider.autoDispose<PfListResult>((ref) {
  ref.watch(tokenProvider);
  return ref.read(portfolioRepositoryProvider).list();
});

final pfDetailProvider =
    FutureProvider.autoDispose.family<PfDetailResult, int>((ref, id) {
  ref.watch(tokenProvider);
  return ref.read(portfolioRepositoryProvider).detail(id);
});

class PerfSeries {
  const PerfSeries(this.key, this.label, this.values);
  final String key, label;
  final List<double> values;
}

class PerfData {
  const PerfData(this.series, this.days);
  final List<PerfSeries> series;
  final int days;
  bool get ok => days >= 2 && series.isNotEmpty && series.first.values.length >= 2;
}

int _dayOf(String ymd) {
  final p = ymd.split('-');
  if (p.length != 3) return 0;
  final d = DateTime.utc(int.tryParse(p[0]) ?? 1970, int.tryParse(p[1]) ?? 1, int.tryParse(p[2]) ?? 1);
  return d.millisecondsSinceEpoch ~/ 86400000;
}

/// عملکرد زنجیره‌ای سبد (بدون اثر واریز/برداشت) در برابر دلار و طلای ۱۸؛ همه در کلاینت.
final pfPerfProvider =
    FutureProvider.autoDispose.family<PerfData, int>((ref, id) async {
  final detail = (await ref.watch(pfDetailProvider(id).future)).data;
  final repo = ref.read(detailRepositoryProvider);
  final today = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 86400000;
  final txs = detail.txs;
  if (txs.isEmpty || detail.holdings.isEmpty) return const PerfData([], 0);
  var start = txs.map((t) => _dayOf(t.txAt)).reduce((a, b) => a < b ? a : b);
  if (today - start > 360) start = today - 360;
  if (today - start < 2) return const PerfData([], 0);
  final n = today - start + 1;

  Future<List<double>?> prices(String slug) async {
    try {
      final r = await repo.fetchChart(slug, '1y');
      if (r.candles.isEmpty) return null;
      final byDay = <int, double>{};
      for (final c in r.candles) {
        byDay[c.t ~/ 86400] = c.c;
      }
      final keys = byDay.keys.toList()..sort();
      final out = <double>[];
      var last = byDay[keys.first]!;
      var k = 0;
      for (var d = start; d <= today; d++) {
        while (k < keys.length && keys[k] <= d) {
          last = byDay[keys[k]]!;
          k++;
        }
        out.add(last);
      }
      return out;
    } catch (_) {
      return null;
    }
  }

  final top = detail.holdings.where((h) => h.assetType == 'instrument').take(4).toList();
  final px = <String, List<double>>{};
  for (final h in top) {
    final p = await prices(h.assetKey);
    if (p != null) px[h.assetKey] = p;
  }
  // مقدار هر دارایی در پایان هر روز = موجودی فعلی − جمع تراکنش‌های بعد از آن روز
  double qtyAt(Holding h, int day) {
    var q = h.netQty;
    for (final t in txs) {
      if (t.assetType == h.assetType && t.assetKey == h.assetKey && _dayOf(t.txAt) > day) {
        q -= t.isBuy ? t.qty : -t.qty;
      }
    }
    return q < 0 ? 0 : q;
  }

  double priceAt(Holding h, int i) => px[h.assetKey]?[i] ?? h.currentPrice;
  final idx = <double>[100];
  for (var i = 1; i < n; i++) {
    var v0 = 0.0, gain = 0.0;
    for (final h in detail.holdings) {
      final q = qtyAt(h, start + i - 1);
      v0 += q * priceAt(h, i - 1);
      gain += q * (priceAt(h, i) - priceAt(h, i - 1));
    }
    idx.add(idx.last * (1 + (v0 > 0 ? gain / v0 : 0)));
  }
  final series = <PerfSeries>[PerfSeries('pf', 'سرمایه من', idx)];
  for (final b in const [['usdollar', 'دلار'], ['geram18', 'طلای ۱۸']]) {
    final p = await prices(b[0]);
    if (p != null && p.first > 0) {
      series.add(PerfSeries(b[0], b[1], [for (final v in p) v / p.first * 100]));
    }
  }
  return PerfData(series, n);
});
