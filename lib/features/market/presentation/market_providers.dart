import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav/shell_nav.dart';
import '../../../core/utils/poll_timer.dart';
import '../data/market_model.dart';
import '../data/market_repository.dart';

final groupProvider = StateProvider<String>((ref) => 'gold');
final searchProvider = StateProvider<String>((ref) => '');

/// آیا داده‌ی فعلی از کش آفلاین آمده است.
final cachedProvider = StateProvider<bool>((ref) => false);

/// زمان ذخیره‌ی کش یا آخرین دریافت موفق (HH:MM:SS) برای نمایش.
final lastUpdateProvider = StateProvider<String>((ref) => '');

class MarketsNotifier extends StateNotifier<AsyncValue<List<Market>>> {
  MarketsNotifier(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;
  PollTimer? _timer;
  bool _disposed = false;
  int _seq = 0;

  static String _hms(DateTime? t) {
    final d = t ?? DateTime.now();
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(d.hour)}:${p(d.minute)}:${p(d.second)}';
  }

  Future<void> load({bool silent = false}) async {
    final group = _ref.read(groupProvider);
    final id = ++_seq;
    if (!silent) state = const AsyncValue.loading();
    try {
      final res =
          await _ref.read(marketRepositoryProvider).fetchMarkets(group: group);
      if (_disposed || id != _seq) return;
      _ref.read(cachedProvider.notifier).state = res.isCached;
      _ref.read(lastUpdateProvider.notifier).state = _hms(res.savedAt);
      state = AsyncValue.data(res.list);
    } catch (e, st) {
      if (_disposed || id != _seq) return;
      if (silent && state.hasValue) return;
      state = AsyncValue.error(e, st);
    }
  }

  void startPolling() {
    _timer?.cancel();
    _timer = PollTimer(
      interval: const Duration(seconds: 30),
      onTick: () {
        // فقط وقتی همین تب جلوی کاربر است به سرور درخواست می‌زنیم
        if (_ref.read(shellIndexProvider) == 1) load(silent: true);
      },
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}

final marketsProvider =
    StateNotifierProvider<MarketsNotifier, AsyncValue<List<Market>>>((ref) {
  final n = MarketsNotifier(ref);
  ref.listen<String>(groupProvider, (_, __) => n.load());
  n.load();
  n.startPolling();
  return n;
});
