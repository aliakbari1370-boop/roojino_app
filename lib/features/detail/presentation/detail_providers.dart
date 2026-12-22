import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../market/data/market_model.dart';
import '../../market/data/market_repository.dart';
import '../data/detail_repository.dart';

final detailProvider =
    FutureProvider.family<DetailResult, String>((ref, slug) {
  return ref.watch(detailRepositoryProvider).fetchDetail(slug);
});

final chartRangeProvider = StateProvider<String>((ref) => '1m');

class ChartArgs {
  const ChartArgs(this.slug, this.range);
  final String slug;
  final String range;

  @override
  bool operator ==(Object other) =>
      other is ChartArgs && other.slug == slug && other.range == range;

  @override
  int get hashCode => Object.hash(slug, range);
}

final chartProvider =
    FutureProvider.family<ChartResult, ChartArgs>((ref, args) {
  return ref
      .watch(detailRepositoryProvider)
      .fetchChart(args.slug, args.range);
});

/// نمادهای هم‌گروه («نمادهای مشابه» صفحهٔ نماد در سایت)؛ با کش آفلاین مخزن بازار.
final similarProvider = FutureProvider.autoDispose
    .family<List<Market>, String>((ref, grp) async {
  if (grp.isEmpty) return const <Market>[];
  final r = await ref.watch(marketRepositoryProvider).fetchMarkets(group: grp);
  return r.list;
});
