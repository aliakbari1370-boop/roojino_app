import 'package:flutter/material.dart';
import '../../../core/widgets/common_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_call.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/price_format.dart';
import '../../market/data/market_repository.dart';

/// قیمت زنده (یا آخرین کش) دلار و تتر برای مبدل ارز.
final converterRatesProvider =
    FutureProvider<Map<String, double>>((ref) async {
  final res = await ref.read(marketRepositoryProvider).fetchMarkets();
  final out = <String, double>{};
  for (final m in res.list) {
    if (m.slug == 'usdollar' || m.slug == 'tether') out[m.slug] = m.price;
  }
  return out;
});

class ConverterPage extends StatelessWidget {
  const ConverterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مبدل'),
          bottom: const TabBar(
            indicatorColor: AppColors.gold,
            tabs: [Tab(text: 'طلا'), Tab(text: 'ارز')],
          ),
        ),
        body: const TabBarView(children: [_GoldTab(), _FxTab()]),
      ),
    );
  }
}

Widget _resultRow(String label, String value) => RCard(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Expanded(child: Text(label)),
        Flexible(
          child: Text(value,
              style: const TextStyle(
                  color: AppColors.gold, fontWeight: FontWeight.w700)),
        ),
      ]),
    );

class _ChipRow extends StatelessWidget {
  const _ChipRow(
      {required this.keys, required this.labels, required this.cur, required this.on});
  final List<String> keys;
  final Map<String, String> labels;
  final String cur;
  final void Function(String) on;
  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        children: [
          for (final k in keys)
            ChoiceChip(
              label: Text(labels[k] ?? k),
              selected: cur == k,
              showCheckmark: false,
              selectedColor: AppColors.gold,
              labelStyle: TextStyle(color: cur == k ? AppColors.darkBg : null),
              onSelected: (_) => on(k),
            ),
        ],
      );
}

/// مبدل واحد طلا: پایه = وزن به گرم ۱۸ عیار.
class _GoldTab extends StatefulWidget {
  const _GoldTab();
  @override
  State<_GoldTab> createState() => _GoldTabState();
}

class _GoldTabState extends State<_GoldTab> {
  static const _keys = ['g18', 'g24', 'mesghal', 'ounce'];
  static const _labels = {
    'g18': 'گرم ۱۸',
    'g24': 'گرم ۲۴',
    'mesghal': 'مثقال',
    'ounce': 'انس',
  };
  // یک واحد، چند گرم ۱۸ عیار است.
  static const _toG18 = {
    'g18': 1.0,
    'g24': 24 / 18,
    'mesghal': 4.3318,
    'ounce': 31.103 * 24 / 18,
  };
  final _c = TextEditingController(text: '1');
  String _src = 'g18';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(normalizeDigits(_c.text)) ?? 0;
    final base = amount * _toG18[_src]!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
              labelText: 'مقدار', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        const Text('واحد مبدا'),
        _ChipRow(
            keys: _keys,
            labels: _labels,
            cur: _src,
            on: (k) => setState(() => _src = k)),
        const SizedBox(height: 8),
        for (final k in _keys)
          _resultRow(_labels[k]!,
              PriceFormat.format(base / _toG18[k]!, decimals: 4)),
        const SizedBox(height: 12),
        const Text(
          'تبدیل بر پایه‌ی وزن است (۱ مثقال = ۴٫۳۳۱۸ گرم ۱۸ عیار؛ انس و گرم ۲۴ بر اساس طلای خالص).',
          style: TextStyle(fontSize: 11, color: AppColors.lightSub),
        ),
      ],
    );
  }
}

class _FxTab extends ConsumerStatefulWidget {
  const _FxTab();
  @override
  ConsumerState<_FxTab> createState() => _FxTabState();
}

class _FxTabState extends ConsumerState<_FxTab> {
  static const _keys = ['toman', 'usd', 'usdt'];
  static const _labels = {'toman': 'تومان', 'usd': 'دلار', 'usdt': 'تتر'};
  final _c = TextEditingController(text: '1');
  String _src = 'usd';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rates = ref.watch(converterRatesProvider);
    return rates.when(
      loading: () =>
          DotsLoader(),
      error: (e, _) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$e'),
          const SizedBox(height: 8),
          FilledButton(
              onPressed: () => ref.invalidate(converterRatesProvider),
              child: const Text('تلاش مجدد')),
        ]),
      ),
      data: (r) {
        final usd = r['usdollar'];
        final usdt = r['tether'];
        if (usd == null || usdt == null) {
          return const Center(child: Text('قیمت دلار یا تتر در دسترس نیست.'));
        }
        final perToman = {'toman': 1.0, 'usd': usd, 'usdt': usdt};
        final amount = double.tryParse(normalizeDigits(_c.text)) ?? 0;
        final toman = amount * perToman[_src]!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _c,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textDirection: TextDirection.ltr,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  labelText: 'مقدار', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            const Text('واحد مبدا'),
            _ChipRow(
                keys: _keys,
                labels: _labels,
                cur: _src,
                on: (k) => setState(() => _src = k)),
            const SizedBox(height: 8),
            for (final k in _keys)
              _resultRow(_labels[k]!,
                  PriceFormat.format(toman / perToman[k]!, decimals: k == 'toman' ? 0 : 4)),
            const SizedBox(height: 12),
            Text(
              'نرخ‌ها: دلار ${PriceFormat.format(usd)} • تتر ${PriceFormat.format(usdt)} تومان',
              style: const TextStyle(fontSize: 11, color: AppColors.lightSub),
            ),
          ],
        );
      },
    );
  }
}
