import 'package:flutter/material.dart';
import '../../../core/widgets/offline_banner.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../market/presentation/market_providers.dart';

/// تابلو مغازه: قیمت‌های درشت، رفرش خودکار با همان پولینگ ۱۵ ثانیه‌ی خانه.
class ShopboardPage extends ConsumerStatefulWidget {
  const ShopboardPage({super.key});

  @override
  ConsumerState<ShopboardPage> createState() => _ShopboardPageState();
}

class _ShopboardPageState extends ConsumerState<ShopboardPage> {
  late final StateController<String> _groupCtl;
  String _prevGroup = 'gold';

  @override
  void initState() {
    super.initState();
    _groupCtl = ref.read(groupProvider.notifier);
    _prevGroup = ref.read(groupProvider);
    Future.microtask(() => _groupCtl.state = 'union');
    _wake(true);
  }

  @override
  void dispose() {
    _wake(false);
    final prev = _prevGroup;
    final ctl = _groupCtl;
    Future.microtask(() => ctl.state = prev);
    super.dispose();
  }

  Future<void> _wake(bool on) async {
    try {
      if (on) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (e) {
      debugPrint('wakelock failed: $e');
    }
  }

  static const _groups = <String, String>{
    'union': 'اتحادیه',
    'gold': 'طلا و سکه',
    'currency': 'ارز',
    'crypto': 'کریپتو',
  };

  @override
  Widget build(BuildContext context) {
    final markets = ref.watch(marketsProvider);
    final group = ref.watch(groupProvider);
    final cached = ref.watch(cachedProvider);
    final last = ref.watch(lastUpdateProvider);
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(children: [
              for (final e in _groups.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: group == e.key,
                    showCheckmark: false,
                    selectedColor: AppColors.gold,
                    labelStyle: TextStyle(
                        color: group == e.key ? Colors.black : Colors.white70),
                    onSelected: (_) =>
                        ref.read(groupProvider.notifier).state = e.key,
                  ),
                ),
              const Spacer(),
              Text(
                last.isEmpty ? '' : PriceFormat.toFa(last),
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ]),
          ),
          if (cached) OfflineBanner(hms: last),
          Expanded(
            child: markets.when(
              skipLoadingOnReload: true,
              loading: () => const SkeletonList(count: 5, height: 110),
              error: (e, _) => ErrorRetry(
                message: ApiException.from(e).message,
                onRetry: () => ref.read(marketsProvider.notifier).load(),
              ),
              data: (list) => RefreshIndicator(
                color: AppColors.gold,
                onRefresh: () =>
                    ref.read(marketsProvider.notifier).load(silent: true),
                child: list.isEmpty
                    ? const EmptyMessage('موردی پیدا نشد.')
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: list.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, color: Colors.white12),
                        itemBuilder: (_, i) {
                          final m = list[i];
                          final col = m.percent > 0.004
                              ? AppColors.up
                              : (m.percent < -0.004
                                  ? AppColors.down
                                  : Colors.grey);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Row(children: [
                              Expanded(
                                flex: 5,
                                child: Text(m.faName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white)),
                              ),
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        PriceFormat.format(m.price,
                                            decimals: m.decimals),
                                        style: const TextStyle(
                                            fontSize: 42,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.gold),
                                      ),
                                    ),
                                    Text(PriceFormat.percent(m.percent),
                                        style: TextStyle(
                                            fontSize: 18, color: col)),
                                  ],
                                ),
                              ),
                            ]),
                          );
                        },
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.down,
                    foregroundColor: Colors.white),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close, size: 26),
                label: const Text('خروج از تابلو',
                    style: TextStyle(fontSize: 18)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
