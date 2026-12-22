import 'package:flutter/material.dart';
import '../../../core/widgets/common_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/price_row.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/utils/price_format.dart';
import '../data/cars_models.dart';
import 'cars_calc_page.dart';
import 'cars_chart.dart';
import 'cars_compare_page.dart';
import 'cars_list_page.dart';
import 'cars_providers.dart';

class CarDetailPage extends ConsumerWidget {
  const CarDetailPage({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(carDetailProvider(slug));
    return Scaffold(
      appBar: AppBar(title: Text(res.valueOrNull?.data.name ?? 'جزئیات خودرو')),
      body: res.when(
        loading: () => const DotsLoader(),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(carDetailProvider(slug)),
        ),
        data: (r) => _body(context, r.data, r.cached, r.savedAt),
      ),
    );
  }

  Widget _box(BuildContext context, Widget child, {bool highlight = false}) =>
      SizedBox(
        width: double.infinity,
        child: RCard(
            margin: const EdgeInsets.only(bottom: 12),
            highlight: highlight,
            padding: const EdgeInsets.all(16),
            child: child),
      );

  Widget _body(BuildContext context, CarItem c, bool cached, String? savedAt) {
    final p = context.pal;
    final bc = bubbleColor(c.gapPct);
    final market = [for (final h in c.hist) (h['market'] as num?)?.toDouble()];
    final factory = [for (final h in c.hist) (h['factory'] as num?)?.toDouble()];
    return ListView(padding: const EdgeInsets.all(12), children: [
      if (cached)
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(cachedStamp(savedAt),
                style: AppText.style(AppText.small, color: AppColors.gold))),
      _box(
        context,
        highlight: true,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(c.name, style: AppText.bold(AppText.h2, color: p.text))),
            if (c.demo)
              Text('نمونه', style: AppText.style(AppText.small, color: AppColors.gold)),
          ]),
          Text(c.brand, style: AppText.style(AppText.small, color: p.subtext)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('قیمت کارخانه',
                    style: AppText.style(AppText.caption, color: p.subtext)),
                Text(carMoney(c.factory),
                    style: AppText.bold(AppText.bodyL, color: p.text)),
              ]),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('قیمت بازار',
                    style: AppText.style(AppText.caption, color: p.subtext)),
                Text(carMoney(c.market),
                    style: AppText.bold(AppText.price, color: AppColors.gold)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: bc.withOpacity(.18), borderRadius: BorderRadius.circular(10)),
              child: Text(
                  c.gapPct == null
                      ? 'حباب: نامشخص'
                      : 'حباب ${carMoney(c.gapDiff)} (${PriceFormat.percent(c.gapPct)}) - ${bubbleLabel(c.gapPct)}',
                  style: AppText.bold(AppText.small, color: bc)),
            ),
            if (c.changePct != null) PercentBadge(c.changePct),
          ]),
          if (c.pricedFa != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('آخرین بروزرسانی: ${PriceFormat.toFa(c.pricedFa!)}',
                  style: AppText.style(AppText.caption, color: p.subtext)),
            ),
        ]),
      ),
      _box(
        context,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('روند ۱ سال اخیر',
              style: AppText.bold(AppText.body, color: AppColors.gold)),
          const SizedBox(height: 8),
          CarsChart(lines: [CarLine(AppColors.up, market), CarLine(AppColors.gold, factory)]),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.circle, size: 10, color: AppColors.up),
            const SizedBox(width: 4),
            Text('بازار', style: AppText.style(AppText.caption, color: p.text)),
            const SizedBox(width: 12),
            const Icon(Icons.circle, size: 10, color: AppColors.gold),
            const SizedBox(width: 4),
            Text('کارخانه', style: AppText.style(AppText.caption, color: p.text)),
          ]),
        ]),
      ),
      Wrap(spacing: 8, runSpacing: 6, children: [
        OutlinedButton.icon(
          onPressed: () {
            try {
              Share.share('${c.name}\nقیمت کارخانه: ${carMoney(c.factory)}\nقیمت بازار: ${carMoney(c.market)}\nحباب: ${c.gapPct == null ? 'نامشخص' : PriceFormat.percent(c.gapPct)}\nروژینو');
            } catch (_) {}
          },
          icon: const Icon(Icons.share, size: 16),
          label: const Text('اشتراک'),
        ),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute<void>(builder: (_) => CarsComparePage(initial: [c.slug]))),
          icon: const Icon(Icons.compare_arrows, size: 16),
          label: const Text('مقایسه'),
        ),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute<void>(builder: (_) => CarsCalcPage(initial: c.slug))),
          icon: const Icon(Icons.calculate_outlined, size: 16),
          label: const Text('ماشین‌حساب خرید'),
        ),
      ]),
      if (c.same.isNotEmpty) ...[
        const SectionHeader(
            title: 'خودروهای هم‌برند', padding: EdgeInsets.fromLTRB(4, 18, 4, 8)),
        for (final s in c.same) CarRow(c: s),
      ],
    ]);
  }
}
