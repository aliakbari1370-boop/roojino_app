import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/market_repository.dart';

/// قیمت همهٔ بازارها برای تب «نمای کلی» (با کش آفلاین مخزن).
final allMarketsProvider = FutureProvider.autoDispose<MarketResult>(
    (ref) => ref.watch(marketRepositoryProvider).fetchMarkets());
