import 'package:flutter/material.dart';
import '../../../core/widgets/offline_banner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/news_cards.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/fa_date.dart';
import '../../../core/widgets/common_widgets.dart';
import 'news_providers.dart';

/// حذف تگ‌های HTML ساده از متن.
String stripHtml(String s) => s
    .replaceAll(RegExp(r'<br\s*/?>|</p>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .trim();

class NewsDetailPage extends ConsumerWidget {
  const NewsDetailPage({super.key, required this.slug, this.title = ''});
  final String slug;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(newsDetailProvider(slug));
    return Scaffold(
      appBar: AppBar(
        title: Text(title.isEmpty ? 'خبر' : title,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'اشتراک‌گذاری',
            icon: const Icon(Icons.share),
            onPressed: () {
              final t = d.valueOrNull?.detail;
              final text = t == null
                  ? title
                  : '${t.title}\nhttps://roojino.com/news/${t.slug}';
              if (text.isNotEmpty) Share.share(text);
            },
          ),
        ],
      ),
      body: d.when(
        loading: () => const SkeletonList(count: 3, height: 140),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(newsDetailProvider(slug)),
        ),
        data: (res) {
          final n = res.detail;
          return Column(children: [
            if (res.isCached) const OfflineBanner(),
            Expanded(
              child: ListView(padding: const EdgeInsets.only(bottom: 28), children: [
                if (n.image != null && n.image!.startsWith('http'))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radius + 4),
                      child: SizedBox(
                          height: 210,
                          width: double.infinity,
                          child: NewsCover(image: n.image)),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        CategoryChip(n.category),
                        const SizedBox(width: 8),
                        Text(FaDate.fromIso(n.publishedAtIso),
                            style: AppText.style(AppText.small,
                                color: context.pal.subtext)),
                      ]),
                      const SizedBox(height: 12),
                      Text(n.title,
                          style: AppText.bold(AppText.h2,
                              color: context.pal.text, height: 1.7)),
                    ],
                  ),
                ),
                RCard(
                  margin: const EdgeInsets.fromLTRB(12, 14, 12, 0),
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    n.body.isEmpty ? n.excerpt : stripHtml(n.body),
                    style: AppText.style(AppText.bodyL,
                        color: context.pal.text, height: 2.1),
                  ),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
