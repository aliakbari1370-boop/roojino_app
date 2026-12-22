import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/news_cards.dart';
import '../../../core/widgets/offline_banner.dart';
import '../data/news_repository.dart';
import 'news_providers.dart';

class NewsPage extends ConsumerStatefulWidget {
  const NewsPage({super.key});

  @override
  ConsumerState<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends ConsumerState<NewsPage> {
  String _cat = '';

  @override
  Widget build(BuildContext context) {
    final news = ref.watch(newsListProvider);
    final p = context.pal;
    return Scaffold(
      appBar: AppBar(title: const Text('اخبار بازار')),
      body: news.when(
        loading: () => const SkeletonList(count: 4, height: 120),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(newsListProvider),
        ),
        data: (res) {
          final cats = <String>[];
          for (final n in res.items) {
            if (n.category.isNotEmpty && !cats.contains(n.category)) {
              cats.add(n.category);
            }
          }
          final List<NewsItem> items = _cat.isEmpty
              ? res.items
              : res.items.where((n) => n.category == _cat).toList();
          return Column(children: [
            if (res.isCached) OfflineBanner(savedAt: res.savedAt),
            if (cats.isNotEmpty)
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  children: [
                    _chip('همه', _cat.isEmpty, () => setState(() => _cat = ''), p),
                    for (final c in cats)
                      _chip(c, _cat == c, () => setState(() => _cat = c), p),
                  ],
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.brand,
                onRefresh: () async {
                  ref.invalidate(newsListProvider);
                  try {
                    await ref.read(newsListProvider.future);
                  } catch (_) {}
                },
                child: items.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(
                              height: 300,
                              child: EmptyMessage('هنوز خبری منتشر نشده است.')),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 20),
                        itemCount: items.length,
                        itemBuilder: (_, i) => i == 0
                            ? NewsFeatureCard(
                                item: items[i],
                                height: 220,
                                margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                              )
                            : NewsListCard(item: items[i]),
                      ),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _chip(String t, bool on, VoidCallback f, AppPalette p) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: GestureDetector(
        onTap: f,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? AppColors.brand : p.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: on ? AppColors.brand : p.border),
          ),
          child: Text(t,
              style: AppText.bold(AppText.small,
                  color: on ? Colors.white : p.subtext)),
        ),
      ),
    );
  }
}
