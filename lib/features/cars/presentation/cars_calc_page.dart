import 'package:flutter/material.dart';
import '../../../core/widgets/common_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/price_format.dart';
import '../../tools/data/tools_calc.dart';
import '../data/cars_models.dart';
import 'cars_list_page.dart';
import 'cars_providers.dart';

class CarsCalcPage extends ConsumerStatefulWidget {
  const CarsCalcPage({super.key, this.initial});
  final String? initial;
  @override
  ConsumerState<CarsCalcPage> createState() => _CarsCalcPageState();
}

class _CarsCalcPageState extends ConsumerState<CarsCalcPage> {
  String? _slug;
  bool _useMarket = true;
  final _down = TextEditingController(text: '0');
  final _months = TextEditingController(text: '36');
  final _rate = TextEditingController(text: '23');

  @override
  void initState() {
    super.initState();
    _slug = widget.initial;
  }

  @override
  void dispose() {
    _down.dispose();
    _months.dispose();
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final res = ref.watch(carsListProvider(const CarsQuery('', '', '')));
    final cars = res.valueOrNull?.data ?? const <CarItem>[];
    CarItem? car;
    for (final c in cars) {
      if (c.slug == _slug) car = c;
    }
    final price = car == null ? 0 : ((_useMarket ? car.market : car.factory) ?? 0);
    final down = ToolsCalc.num(_down.text);
    final loan = price > 0 && price - down > 0
        ? ToolsCalc.loan((price - down).toDouble(), ToolsCalc.num(_rate.text), ToolsCalc.num(_months.text).round())
        : null;
    final lines = <String>[
      if (car != null) 'خودرو: ${car.name}',
      if (price > 0) 'قیمت: ${PriceFormat.format(price)} تومان',
      if (price > 0) 'پیش‌پرداخت: ${PriceFormat.format(down)}',
      if (loan != null) 'قسط ماهانه: ${PriceFormat.format(loan['monthly'])}',
      if (loan != null) 'مجموع سود: ${PriceFormat.format(loan['interest'])}',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('ماشین‌حساب خرید خودرو')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (res.isLoading && cars.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: DotsLoader())
        else if (cars.isEmpty)
          const SizedBox(height: 260, child: EmptyState('فهرست خودرو در دسترس نیست.', icon: Icons.directions_car_outlined))
        else ...[
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: cars.any((c) => c.slug == _slug) ? _slug : null,
            decoration: const InputDecoration(labelText: 'خودرو'),
            items: [for (final c in cars) DropdownMenuItem(value: c.slug, child: Text('${c.brand} ${c.name}'))],
            onChanged: (v) => setState(() => _slug = v),
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('قیمت بازار')),
              ButtonSegment(value: false, label: Text('قیمت کارخانه')),
            ],
            selected: {_useMarket},
            onSelectionChanged: (s) => setState(() => _useMarket = s.first),
          ),
          const SizedBox(height: 8),
          for (final e in [(_down, 'پیش‌پرداخت (تومان)'), (_months, 'تعداد ماه'), (_rate, 'نرخ سالانه (٪)')])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextField(
                controller: e.$1,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: e.$2),
                onChanged: (_) => setState(() {}),
              ),
            ),
          RCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (car == null)
                const Text('یک خودرو انتخاب کنید.')
              else if (price <= 0)
                const Text('قیمت این خودرو نامشخص است.')
              else if (loan == null)
                const Text('پیش‌پرداخت بیشتر از قیمت است یا ورودی نامعتبر است.')
              else ...[
                Text('مبلغ وام: ${PriceFormat.format(price - down)} تومان'),
                const SizedBox(height: 6),
                Text('قسط ماهانه: ${PriceFormat.format(loan['monthly'])} تومان',
                    style: AppText.bold(AppText.title, color: AppColors.gold)),
                Text('مجموع بازپرداخت: ${PriceFormat.format(loan['total'])}'),
                Text('مجموع سود: ${PriceFormat.format(loan['interest'])}'),
              ],
            ]),
          ),
          if (lines.length > 2)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () {
                  try {
                    Share.share('${lines.join('\n')}\nروژینو');
                  } catch (_) {}
                },
                icon: const Icon(Icons.share, size: 16),
                label: const Text('اشتراک نتیجه'),
              ),
            ),
        ],
      ]),
    );
  }
}
