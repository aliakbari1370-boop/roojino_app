import 'package:flutter/material.dart';
import '../../../core/widgets/offline_banner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../data/bubble_repository.dart';
import 'bubble_providers.dart';

class BubblePage extends ConsumerWidget {
  const BubblePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(bubbleProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('حباب سکه')),
      body: b.when(
        skipLoadingOnReload: true,
        loading: () => const SkeletonList(count: 6, height: 56),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(bubbleProvider),
        ),
        data: (res) => Column(children: [
          if (res.isCached) OfflineBanner(savedAt: res.savedAt),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.gold,
              onRefresh: () async {
                ref.invalidate(bubbleProvider);
                try {
                  await ref.read(bubbleProvider.future);
                } catch (_) {}
              },
              child: res.rows.isEmpty
                  ? const EmptyMessage('داده‌ای برای نمایش نیست.')
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      children: [
                        _header(context),
                        for (final r in res.rows) _row(context, r),
                        const SizedBox(height: 12),
                        Text(
                          'اختلاف = قیمت اتحادیه − قیمت جهانی. اطلاعات این برنامه صرفاً جنبه‌ی آگاهی‌رسانی دارد و توصیه‌ی خرید یا سرمایه‌گذاری نیست.',
                          style: AppText.style(AppText.caption, color: context.pal.subtext),
                        ),
                      ],
                    ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final hs = AppText.style(AppText.caption, color: context.pal.subtext);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        Expanded(flex: 4, child: Text('عنوان', style: hs)),
        Expanded(flex: 4, child: Text('جهانی', style: hs)),
        Expanded(flex: 4, child: Text('اتحادیه', style: hs)),
        Expanded(flex: 4, child: Text('اختلاف', style: hs)),
        Expanded(flex: 3, child: Text('درصد', style: hs)),
      ]),
    );
  }

  Widget _cell(String t, {Color? color, bool bold = false}) => Text(t,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400));

  Widget _row(BuildContext context, BubbleRow r) {
    const na = 'نامشخص';
    final c = !r.ok
        ? AppColors.lightSub
        : (r.pct! > 0 ? AppColors.up : (r.pct! < 0 ? AppColors.down : AppColors.lightSub));
    return RCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        Expanded(flex: 4, child: _cell(r.label, bold: true)),
        Expanded(
            flex: 4,
            child: _cell(r.globalPrice == null
                ? na
                : PriceFormat.format(r.globalPrice))),
        Expanded(
            flex: 4,
            child: _cell(r.unionPrice == null
                ? na
                : PriceFormat.format(r.unionPrice))),
        Expanded(
            flex: 4,
            child: _cell(r.diff == null ? na : PriceFormat.format(r.diff),
                color: c)),
        Expanded(
            flex: 3,
            child: _cell(r.pct == null ? na : PriceFormat.percent(r.pct),
                color: c, bold: true)),
      ]),
    );
  }
}
