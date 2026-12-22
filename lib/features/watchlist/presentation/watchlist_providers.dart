import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../market/data/market_model.dart';
import '../../market/data/market_repository.dart';
import '../data/watchlist_repository.dart';

class WatchState {
  const WatchState({
    this.items = const [],
    this.slugs = const [],
    this.loading = true,
    this.error,
    this.cached = false,
  });
  final List<Market> items;
  final List<String> slugs;
  final bool loading;
  final String? error;
  final bool cached;
}

class WatchlistNotifier extends StateNotifier<WatchState> {
  WatchlistNotifier(this._ref) : super(const WatchState()) {
    load();
  }
  final Ref _ref;

  Future<void> load() async {
    final repo = _ref.read(watchlistRepositoryProvider);
    state = WatchState(
        items: state.items, slugs: state.slugs, loading: true, cached: state.cached);
    final slugs = (await repo.getLocalSlugs()).toSet();
    try {
      final server = await repo.fetchServer();
      if (server != null) {
        for (final s in slugs.difference(server.toSet())) {
          try {
            await repo.addServer(s);
          } catch (_) {}
        }
        for (final s in server) {
          await repo.setLocal(s);
          slugs.add(s);
        }
      }
    } catch (_) {
      // سینک سرور ناموفق؛ با لوکال ادامه می‌دهیم
    }
    if (slugs.isEmpty) {
      state = const WatchState(loading: false);
      return;
    }
    try {
      final res = await _ref.read(marketRepositoryProvider).fetchMarkets();
      final items = res.list.where((m) => slugs.contains(m.slug)).toList();
      state = WatchState(
          items: items, slugs: slugs.toList(), loading: false, cached: res.isCached);
    } catch (e) {
      state = WatchState(slugs: slugs.toList(), loading: false, error: '$e');
    }
  }

  Future<void> remove(String slug) async {
    final repo = _ref.read(watchlistRepositoryProvider);
    final now = await repo.getLocalSlugs();
    if (now.contains(slug)) await repo.toggleLocal(slug);
    try {
      await repo.removeServer(slug);
    } catch (_) {}
    state = WatchState(
      items: state.items.where((m) => m.slug != slug).toList(),
      slugs: state.slugs.where((s) => s != slug).toList(),
      loading: false,
      cached: state.cached,
    );
  }
}

final watchlistProvider =
    StateNotifierProvider<WatchlistNotifier, WatchState>((ref) {
  ref.watch(tokenProvider);
  return WatchlistNotifier(ref);
});
