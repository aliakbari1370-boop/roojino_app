import 'dart:async';

import '../../../core/widgets/common_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/price_row.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/price_format.dart';
import '../data/cars_models.dart';
import 'car_detail_page.dart';
import 'cars_calc_page.dart';
import 'cars_compare_page.dart';
import 'cars_providers.dart';

Color bubbleColor(double? p) =>
    p == null ? AppColors.lightSub : (p < 0 ? AppColors.gold : (p <= 15 ? AppColors.up : AppColors.down));
String bubbleLabel(double? p) =>
    p == null ? 'نامشخص' : (p < 0 ? 'زیر قیمت' : (p <= 15 ? 'منطقی' : 'حباب زیاد'));
String carMoney(int? v) => v == null ? 'نامشخص' : PriceFormat.format(v);
String cachedStamp(String? iso) {
  final s = (iso != null && iso.length >= 19) ? iso.substring(11, 19) : '';
  return 'آخرین بروزرسانی ${PriceFormat.toFa(s)} - آفلاین';
}

class CarsListPage extends ConsumerStatefulWidget {
  const CarsListPage({super.key, this.embedded = false});

  /// true: بدون Scaffold، برای قرار گرفتن داخل تب «بازارها».
  final bool embedded;

  @override
  ConsumerState<CarsListPage> createState() => _CarsListPageState();
}

class _CarsListPageState extends ConsumerState<CarsListPage> {
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(carsQueryProvider);
    final all = ref.watch(carsListProvider(const CarsQuery('', '', '')));
    final brands = <String>{for (final c in all.valueOrNull?.data ?? const <CarItem>[]) c.brand}.toList();
    final res = ref.watch(carsListProvider(q));
    final body = Column(children: [
        if (widget.embedded)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              TextButton.icon(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute<void>(builder: (_) => const CarsComparePage())),
                  icon: const Icon(Icons.compare_arrows, size: 18),
                  label: const Text('مقایسه')),
              TextButton.icon(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute<void>(builder: (_) => const CarsCalcPage())),
                  icon: const Icon(Icons.calculate_outlined, size: 18),
                  label: const Text('ماشین‌حساب')),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            TextField(
              decoration: const InputDecoration(labelText: 'جستجوی خودرو', prefixIcon: Icon(Icons.search)),
              onChanged: (v) {
                _t?.cancel();
                _t = Timer(const Duration(milliseconds: 500), () {
                  final cur = ref.read(carsQueryProvider);
                  ref.read(carsQueryProvider.notifier).state = CarsQuery(cur.brand, v.trim(), cur.sort);
                });
              },
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: brands.contains(q.brand) ? q.brand : '',
                  decoration: const InputDecoration(labelText: 'برند'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('همه')),
                    for (final b in brands) DropdownMenuItem(value: b, child: Text(b)),
                  ],
                  onChanged: (v) =>
                      ref.read(carsQueryProvider.notifier).state = CarsQuery(v ?? '', q.q, q.sort),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: q.sort,
                  decoration: const InputDecoration(labelText: 'مرتب‌سازی'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('پیش‌فرض')),
                    DropdownMenuItem(value: 'market', child: Text('قیمت بازار')),
                    DropdownMenuItem(value: 'gap', child: Text('حباب')),
                    DropdownMenuItem(value: 'change', child: Text('تغییر')),
                  ],
                  onChanged: (v) =>
                      ref.read(carsQueryProvider.notifier).state = CarsQuery(q.brand, q.q, v ?? ''),
                ),
              ),
            ]),
          ]),
        ),
        Expanded(
          child: res.when(
            loading: () => const DotsLoader(),
            error: (e, _) => ErrorRetry(
              message: ApiException.from(e).message,
              onRetry: () => ref.invalidate(carsListProvider(q)),
            ),
            data: (r) => r.data.isEmpty
                ? const EmptyState('خودرویی پیدا نشد.', icon: Icons.directions_car_outlined)
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: r.data.length + (r.cached ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (r.cached && i == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(cachedStamp(r.savedAt),
                              style: AppText.style(AppText.small, color: AppColors.gold)),
                        );
                      }
                      return CarRow(c: r.data[i - (r.cached ? 1 : 0)]);
                    },
                  ),
          ),
        ),
    ]);
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('قیمت خودرو'), actions: [
        IconButton(
            tooltip: 'مقایسه',
            icon: const Icon(Icons.compare_arrows),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CarsComparePage()))),
        IconButton(
            tooltip: 'ماشین‌حساب خرید',
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CarsCalcPage()))),
      ]),
      body: body,
    );
  }
}

class CarRow extends StatelessWidget {
  const CarRow({super.key, required this.c});
  final CarItem c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bc = bubbleColor(c.gapPct);
    return RCard(
      margin: const EdgeInsets.only(bottom: 8),
      onTap: () => Navigator.push(
          context, MaterialPageRoute<void>(builder: (_) => CarDetailPage(slug: c.slug))),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: AppColors.gold.withOpacity(0.14)),
          child: const Icon(Icons.directions_car_filled_outlined, color: AppColors.gold),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                  child: Text(c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bold(AppText.body, color: p.text))),
              if (c.demo)
                Container(
                  margin: const EdgeInsetsDirectional.only(start: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                      color: AppColors.gold.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text('نمونه',
                      style: AppText.style(AppText.tiny, color: AppColors.gold)),
                ),
            ]),
            Text(c.brand, style: AppText.style(AppText.caption, color: p.subtext)),
            const SizedBox(height: 4),
            Text('کارخانه: ${carMoney(c.factory)}',
                style: AppText.style(AppText.small, color: p.subtext)),
            Text('بازار: ${carMoney(c.market)}',
                style: AppText.bold(AppText.small, color: AppColors.gold)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: bc.withOpacity(.18), borderRadius: BorderRadius.circular(10)),
            child: Text(
                c.gapPct == null
                    ? 'نامشخص'
                    : '${bubbleLabel(c.gapPct)} ${PriceFormat.percent(c.gapPct)}',
                style: AppText.bold(AppText.caption, color: bc)),
          ),
          if (c.changePct != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: PercentBadge(c.changePct, size: AppText.caption),
            ),
        ]),
      ]),
    );
  }
}
