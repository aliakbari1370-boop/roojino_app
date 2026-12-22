import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/search_repository.dart';

/// متن جستجوی نهایی (بعد از debounce).
final queryProvider = StateProvider<String>((ref) => '');

/// بازه‌ی پرجستجوترین‌ها: ۱ / ۷ / ۳۰ روز.
final trendDaysProvider = StateProvider<int>((ref) => 7);

final searchProvider = FutureProvider.family<SearchResult, String>(
  (ref, q) => ref.watch(searchRepositoryProvider).fetchSearch(q),
);

final trendingProvider = FutureProvider.family<TrendResult, int>(
  (ref, d) => ref.watch(searchRepositoryProvider).fetchTrending(d),
);
