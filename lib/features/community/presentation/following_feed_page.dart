import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav/shell_nav.dart';
import 'community_providers.dart';
import 'community_widgets.dart';

/// فید تحلیل‌های دنبال‌شده‌ها؛ با saved=true همان گرید برای ذخیره‌شده‌ها.
class FollowingFeedPage extends ConsumerWidget {
  const FollowingFeedPage({super.key, this.saved = false});
  final bool saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = saved ? savedProvider : followingProvider;
    final st = ref.watch(provider);
    final ctrl = ref.read(provider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(saved ? 'ذخیره‌شده‌ها' : 'دنبال‌شده‌ها')),
      body: FeedScroller(
        state: st,
        onRefresh: ctrl.refresh,
        onLoadMore: ctrl.loadMore,
        onRetryMore: ctrl.retryMore,
        emptyText: saved
            ? 'هنوز تحلیلی ذخیره نکرده‌اید.'
            : 'هنوز کسی را دنبال نکرده‌اید.',
        emptyIcon: saved ? Icons.bookmark_border : Icons.people_outline,
        emptyActionLabel: saved ? null : 'رفتن به اکسپلورر',
        onEmptyAction: saved
            ? null
            : () {
                ref.read(shellIndexProvider.notifier).state = 2;
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
      ),
    );
  }
}
