import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../market/data/market_model.dart';
import '../../market/data/market_repository.dart';
import '../data/compare_repository.dart';

/// نمادهای انتخاب‌شده (حداکثر ۶).
final selectedSlugsProvider =
    StateProvider<List<String>>((ref) => <String>['geram18', 'usdollar']);

final compareRangeProvider = StateProvider<String>((ref) => '1y');

/// pct = درصد تغییر، abs = قیمت واقعی (در UI محاسبه می‌شود).
final compareModeProvider = StateProvider<String>((ref) => 'pct');

/// کلید: «slug1,slug2|range»
final compareProvider = FutureProvider.family<CompareData, String>((ref, key) {
  final parts = key.split('|');
  final slugs = parts.first.split(',').where((e) => e.isNotEmpty).toList();
  final range = parts.length > 1 ? parts[1] : '1y';
  return ref.watch(compareRepositoryProvider).fetchCompare(slugs, range);
});

/// همه‌ی نمادها برای انتخاب (از همان مخزن بازار، بدون گروه).
final allMarketsProvider = FutureProvider<List<Market>>((ref) async {
  final r = await ref.watch(marketRepositoryProvider).fetchMarkets();
  return r.list;
});
