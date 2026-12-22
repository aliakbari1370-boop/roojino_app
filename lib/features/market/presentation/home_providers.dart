import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav/shell_nav.dart';
import '../../../core/utils/poll_timer.dart';
import '../data/market_model.dart';
import '../data/market_repository.dart';

/// داده‌ی خانه: همه‌ی بازارها (بدون فیلتر گروه) با همان repository و polling ۱۵ ثانیه‌ای.
class HomeData {
  const HomeData({
    required this.list,
    required this.cached,
    required this.hms,
  });
  final List<Market> list;
  final bool cached;
  final String hms;

  Market? bySlug(String slug) {
    for (final m in list) {
      if (m.slug == slug) return m;
    }
    return null;
  }

  /// شاخص کل بورس: بر اساس نام فارسی یا slug.
  Market? get totalIndex {
    for (final m in list) {
      if (m.faName.contains('شاخص کل')) return m;
    }
    for (final m in list) {
      final s = m.slug.toLowerCase();
      if (s.contains('shakhes') || s.contains('tedpix') || s == 'tse-index') {
        return m;
      }
    }
    return null;
  }

  /// بیشترین رشد امروز.
  List<Market> top(int n) {
    final l = [...list]..sort((a, b) => b.percent.compareTo(a.percent));
    return l.take(n).toList();
  }
}

class HomeNotifier extends StateNotifier<AsyncValue<HomeData>> {
  HomeNotifier(this._ref) : super(const AsyncValue.loading()) {
    load();
    _timer = PollTimer(
      interval: const Duration(seconds: 30),
      onTick: () {
        // فقط وقتی همین تب جلوی کاربر است به سرور درخواست می‌زنیم
        if (_ref.read(shellIndexProvider) == 0) load(silent: true);
      },
    );
  }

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
    final id = ++_seq;
    if (!silent) state = const AsyncValue.loading();
    try {
      final res = await _ref.read(marketRepositoryProvider).fetchMarkets();
      if (_disposed || id != _seq) return;
      state = AsyncValue.data(
          HomeData(list: res.list, cached: res.isCached, hms: _hms(res.savedAt)));
    } catch (e, st) {
      if (_disposed || id != _seq) return;
      if (silent && state.hasValue) return;
      state = AsyncValue.error(e, st);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}

final homeProvider =
    StateNotifierProvider<HomeNotifier, AsyncValue<HomeData>>(
        (ref) => HomeNotifier(ref));
