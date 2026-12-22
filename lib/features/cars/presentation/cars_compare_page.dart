import 'package:flutter/material.dart';
import '../../../core/widgets/common_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/price_format.dart';
import '../data/cars_models.dart';
import 'cars_chart.dart';
import 'cars_list_page.dart';
import 'cars_providers.dart';

const _colors = [Color(0xFF0D9460), Color(0xFF2563EB), Color(0xFFD97706), Color(0xFF9333EA)];

class CarsComparePage extends ConsumerStatefulWidget {
  const CarsComparePage({super.key, this.initial = const []});
  final List<String> initial;
  @override
  ConsumerState<CarsComparePage> createState() => _CarsComparePageState();
}

class _CarsComparePageState extends ConsumerState<CarsComparePage> {
  late final List<String> _sel = [...widget.initial];

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(carsListProvider(const CarsQuery('', '', '')));
    final names = {for (final c in all.valueOrNull?.data ?? const <CarItem>[]) c.slug: c.name};
    final key = _sel.join(',');
    return Scaffold(
      appBar: AppBar(title: const Text('مقایسه خودرو'), actions: [
        if (_sel.length > 1)
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              try {
                Share.share('مقایسه خودرو در روژینو: ${_sel.map((s) => names[s] ?? s).join(' و ')}\nhttps://roojino.com/cars/compare?c=$key');
              } catch (_) {}
            },
          ),
      ]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Wrap(spacing: 6, children: [
          for (final s in _sel)
            InputChip(label: Text(names[s] ?? s), onDeleted: () => setState(() => _sel.remove(s))),
        ]),
        if (_sel.length < 4)
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: null,
            decoration: InputDecoration(labelText: 'افزودن خودرو (${PriceFormat.toFa('${_sel.length}')} از ۴)'),
            items: [
              for (final e in names.entries)
                if (!_sel.contains(e.key)) DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _sel.add(v));
            },
          ),
        const SizedBox(height: 12),
        if (_sel.length < 2)
          const SizedBox(
              height: 240,
              child: EmptyState('حداقل دو خودرو انتخاب کنید.', icon: Icons.compare_arrows))
        else
          ref.watch(carsCompareProvider(key)).when(
                loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: DotsLoader()),
                error: (e, _) => SizedBox(
                  height: 260,
                  child: ErrorRetry(
                    message: ApiException.from(e).message,
                    onRetry: () => ref.invalidate(carsCompareProvider(key)),
                  ),
                ),
                data: (r) => _result(context, r.data, r.cached, r.savedAt),
              ),
      ]),
    );
  }

  Widget _result(BuildContext context, CarsCompare d, bool cached, String? savedAt) {
    if (d.cols.isEmpty) {
      return const SizedBox(height: 240, child: EmptyState('خودرویی پیدا نشد.'));
    }
    final p = context.pal;
    final days = <String>{
      for (final c in d.cols) for (final h in c.hist) '${h['day']}',
    }.toList()
      ..sort();
    final lines = <CarLine>[];
    for (var i = 0; i < d.cols.length; i++) {
      final m = {for (final h in d.cols[i].hist) '${h['day']}': (h['market'] as num?)?.toDouble()};
      final base = m.values.whereType<double>().isEmpty ? null : m.values.whereType<double>().first;
      lines.add(CarLine(_colors[i % 4], [
        for (final day in days) (base == null || m[day] == null) ? null : m[day]! / base * 100,
      ]));
    }
    Widget cell(String t, {bool best = false, Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(t,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: AppText.small,
                  fontWeight: best ? FontWeight.w900 : FontWeight.w500,
                  color: best ? AppColors.gold : (color ?? p.text))),
        );
    TableRow row(String label, String Function(CarItem) f, {String? bestKey, Color? Function(CarItem)? col}) =>
        TableRow(children: [
          cell(label, color: p.subtext),
          for (final c in d.cols)
            cell(f(c), best: bestKey != null && d.best[bestKey] == c.slug, color: col?.call(c)),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (cached)
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(cachedStamp(savedAt), style: AppText.style(AppText.small, color: AppColors.gold))),
      RCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('روند قیمت بازار (مبدأ ۱۰۰)', style: AppText.bold(AppText.body, color: AppColors.gold)),
          const SizedBox(height: 8),
          CarsChart(lines: lines),
          const SizedBox(height: 6),
          Wrap(spacing: 12, children: [
            for (var i = 0; i < d.cols.length; i++)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.circle, size: 10, color: _colors[i % 4]),
                const SizedBox(width: 4),
                Text(d.cols[i].name, style: AppText.style(AppText.caption, color: p.text)),
              ]),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      RCard(
        padding: const EdgeInsets.all(8),
        child: Table(defaultVerticalAlignment: TableCellVerticalAlignment.middle, children: [
          TableRow(children: [
            cell(''),
            for (final c in d.cols) cell(c.name, best: true),
          ]),
          row('کارخانه', (c) => carMoney(c.factory), bestKey: 'factory'),
          row('بازار', (c) => carMoney(c.market), bestKey: 'market'),
          row('حباب', (c) => c.gapPct == null ? 'نامشخص' : PriceFormat.percent(c.gapPct), bestKey: 'gap',
              col: (c) => bubbleColor(c.gapPct)),
          row('تغییر روزانه', (c) => c.changePct == null ? 'نامشخص' : PriceFormat.percent(c.changePct),
              col: (c) => (c.changePct ?? 0) >= 0 ? AppColors.up : AppColors.down),
          row('تغییر ماهانه', (c) => c.m30 == null ? 'نامشخص' : PriceFormat.percent(c.m30),
              col: (c) => (c.m30 ?? 0) >= 0 ? AppColors.up : AppColors.down),
        ]),
      ),
      Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('مقدار طلایی‌رنگ: ارزان‌ترین یا کم‌حباب‌ترین گزینه',
              style: AppText.style(AppText.tiny, color: p.subtext))),
    ]);
  }
}
