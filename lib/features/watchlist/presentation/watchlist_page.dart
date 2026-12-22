import 'package:flutter/material.dart';
import '../../../core/widgets/common_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/price_row.dart';
import '../../../core/widgets/rcard.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/login_page.dart';
import '../../detail/presentation/detail_page.dart';
import 'watchlist_providers.dart';

class WatchlistPage extends ConsumerWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(watchlistProvider);
    final token = ref.watch(tokenProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('دیده‌بان'),
        actions: [
          IconButton(
            tooltip: 'وضعیت سرور',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).pushNamed('/status'),
          ),
        ],
      ),
      body: Column(
        children: [
          if (token == null)
            RCard(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Expanded(child: Text('برای همگام‌سازی دیده‌بان وارد شوید.')),
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<bool>(builder: (_) => const LoginPage())),
                    child: const Text('ورود'),
                  ),
                ],
              ),
            ),
          Expanded(child: _body(context, ref, st)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, WatchState st) {
    if (st.loading && st.items.isEmpty) {
      return const DotsLoader();
    }
    if (st.error != null && st.items.isEmpty) {
      return ErrorRetry(
        message: 'دریافت دیده‌بان انجام نشد. اتصال اینترنت را بررسی کنید.',
        onRetry: () => ref.read(watchlistProvider.notifier).load(),
      );
    }
    if (st.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(watchlistProvider.notifier).load(),
        child: ListView(children: const [
          SizedBox(height: 80),
          SizedBox(
              height: 260,
              child: EmptyState('هنوز نمادی به دیده‌بان اضافه نکرده‌اید.',
                  icon: Icons.star_border)),
        ]),
      );
    }
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () => ref.read(watchlistProvider.notifier).load(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: st.items.length,
        itemBuilder: (_, i) {
          final m = st.items[i];
          return PriceRow(
            name: m.faName,
            price: m.price,
            percent: m.percent,
            decimals: m.decimals,
            unit: m.unit,
            toman: m.toman,
            source: m.source,
            heroTag: 'wl-${m.slug}',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) =>
                    DetailPage(slug: m.slug, title: m.faName, heroTag: 'wl-${m.slug}'))),
            leading: IconButton(
              tooltip: 'حذف',
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => ref.read(watchlistProvider.notifier).remove(m.slug),
            ),
          );
        },
      ),
    );
  }
}
