import 'package:flutter/material.dart';
import '../../../core/widgets/common_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../market/data/market_model.dart';
import '../../../core/utils/price_format.dart';
import '../data/tools_calc.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../portfolio/presentation/portfolio_list_page.dart';
import '../../portfolio/presentation/portfolio_providers.dart';
import '../../social/presentation/auth_gate.dart';
import 'tools_providers.dart';

typedef _Row = List<Object>; // [label, value] یا [label, value, barFraction, color]

class _F {
  const _F(this.label, this.init, {this.options, this.multiline = false});
  final String label;
  final String init;
  final Map<String, String>? options;
  final bool multiline;
}

String _n(double v, [int d = 0]) => PriceFormat.format(v, decimals: d);

const List<IconData> _icons = [
  Icons.currency_exchange,
  Icons.bubble_chart,
  Icons.account_balance_wallet_outlined,
  Icons.savings_outlined,
  Icons.straighten,
  Icons.swap_vert_circle_outlined,
  Icons.diamond_outlined,
  Icons.request_quote_outlined,
  Icons.trending_up,
  Icons.calculate_outlined,
  Icons.shield_outlined,
  Icons.price_change_outlined,
];

List<_CalcCard> _buildCards(Map<String, Market> prices) {
  final usd = toolsPrice(prices, 'usdollar');
  final g24 = toolsGram24(prices);
  final gWorld = toolsWorldGram24(prices);
  final opts = <String, String>{
    for (final m in prices.values) m.slug: m.faName
  };
  const karats = {'24': '۲۴', '22': '۲۲', '21': '۲۱', '18': '۱۸'};
    return <_CalcCard>[
      _CalcCard(
        id: 't-conv',
        title: 'مبدل ارز و طلا',
        swap: true,
        fields: [
          const _F('مقدار', '1'),
          _F('تبدیل از', 'usdollar', options: opts),
          _F('تبدیل به', 'geram18', options: opts),
        ],
        calc: (v) {
          final a = prices[v[1]];
          final b = prices[v[2]];
          if (a == null || b == null) return [const ['نتیجه', 'قیمت‌ها در دسترس نیست']];
          final r = ToolsCalc.convert(ToolsCalc.num(v[0]), a.price, b.price,
              a.unit, b.unit, usd: usd);
          return [['نتیجه تبدیل', _n(r, 4)]];
        },
      ),
      _CalcCard(
        id: 't-bubble',
        title: 'حباب‌سنج سکه',
        fields: const [],
        calc: (_) {
          final out = <_Row>[];
          const names = {
            'sekeh-emami': 'سکه امامی',
            'sekeh-nim': 'نیم‌سکه',
            'sekeh-rob': 'ربع‌سکه',
            'sekeh-gerami': 'سکه گرمی',
          };
          ToolsCalc.coinWeights.forEach((slug, w) {
            final c = prices[ToolsCalc.coinUnionSlugs[slug] ?? ''];
            if (c == null) return;
            final b = ToolsCalc.bubbleCoin(c.price, gWorld, w);
            if (b['ok'] != true) return;
            final pct = b['pct'] as double;
            final col = pct < 0
                ? AppColors.lightSub
                : (pct <= 10 ? AppColors.up : AppColors.down);
            out.add([
              names[slug] ?? slug,
              'بازار ${_n(c.price)} | ذاتی ${_n(b['intrinsic'] as double)} | حباب ${_n(b['diff'] as double)} تومان | ${PriceFormat.percent(pct)} | ${b['status']}',
              (pct.abs() / 20).clamp(0.04, 1.0).toDouble(),
              col,
            ]);
          });
          return out.isEmpty ? [const ['نتیجه', 'قیمت‌ها در دسترس نیست']] : out;
        },
      ),
      _CalcCard(
        id: 't-asset',
        title: 'ارزش دارایی من',
        fields: const [
          _F('طلای ۱۸ (گرم)', '0'),
          _F('طلای ۲۴ (گرم)', '0'),
          _F('سکه امامی (عدد)', '0'),
          _F('نیم‌سکه (عدد)', '0'),
          _F('ربع‌سکه (عدد)', '0'),
          _F('دلار (\$)', '0'),
        ],
        calc: (v) {
          final r = ToolsCalc.assetValue({
            'g18': ToolsCalc.num(v[0]),
            'g24': ToolsCalc.num(v[1]),
            'se': ToolsCalc.num(v[2]),
            'sn': ToolsCalc.num(v[3]),
            'sr': ToolsCalc.num(v[4]),
            'usd': ToolsCalc.num(v[5]),
          }, {
            'g18': toolsPrice(prices, 'geram18'),
            'g24': g24,
            'se': toolsPrice(prices, 'sekeh-emami'),
            'sn': toolsPrice(prices, 'sekeh-nim'),
            'sr': toolsPrice(prices, 'sekeh-rob'),
            'usd': usd,
          });
          return [
            ['جمع (تومان)', _n(r['total']!)],
            ['معادل دلار', _n(r['totalUsd']!, 2)],
          ];
        },
      ),
      _CalcCard(
        id: 't-deposit',
        title: 'سود سپرده',
        fields: const [
          _F('مبلغ (تومان)', '100000000'),
          _F('سود سالانه (٪)', '23'),
          _F('مدت (ماه)', '12'),
        ],
        calc: (v) {
          final r = ToolsCalc.deposit(
              ToolsCalc.num(v[0]), ToolsCalc.num(v[1]), ToolsCalc.num(v[2]));
          return [['سود ساده', _n(r['profit']!)], ['مبلغ نهایی', _n(r['final']!)]];
        },
      ),
      _CalcCard(
        id: 't-unit',
        title: 'تبدیل واحد طلا',
        fields: const [
          _F('مقدار', '1'),
          _F('واحد', '1', options: {
            '1': 'گرم',
            '4.6083': 'مثقال',
            '31.1035': 'اونس تروی',
            '1000': 'کیلوگرم'
          }),
          _F('عیار', '24', options: karats),
        ],
        calc: (v) {
          final r = ToolsCalc.unitConvert(ToolsCalc.num(v[0]),
              double.tryParse(v[1]) ?? 1, double.tryParse(v[2]) ?? 24,
              g24 > 0 ? g24 : null);
          return [
            ['گرم', _n(r['gram']!, 4)],
            ['مثقال', _n(r['mithqal']!, 4)],
            ['اونس تروی', _n(r['ounce']!, 5)],
            ['معادل ۲۴ عیار (گرم)', _n(r['pure24']!, 4)],
            if (g24 > 0) ['ارزش تقریبی (تومان)', _n(r['value']!)],
          ];
        },
      ),
      _CalcCard(
        id: 't-pnl',
        title: 'سود و زیان معامله',
        fields: const [
          _F('قیمت خرید (واحد)', '0'),
          _F('قیمت فروش (واحد)', '0'),
          _F('مقدار / تعداد', '1'),
          _F('کارمزد هر طرف (٪)', '0'),
          _F('مالیات بر سود (٪)', '0'),
        ],
        calc: (v) {
          final b = ToolsCalc.num(v[0]), s = ToolsCalc.num(v[1]), q = ToolsCalc.num(v[2]);
          if (b <= 0 || s <= 0 || q <= 0) return [const ['نتیجه', 'قیمت‌ها را وارد کنید']];
          final r = ToolsCalc.pnl(b, s, q, ToolsCalc.num(v[3]), ToolsCalc.num(v[4]));
          return [
            ['هزینه‌ی کل خرید', _n(r['cost']!)],
            ['درآمد خالص فروش', _n(r['revenue']!)],
            ['مالیات', _n(r['tax']!)],
            ['سود / زیان خالص', _n(r['net']!)],
            ['درصد بازده', PriceFormat.percent(r['pct'])],
          ];
        },
      ),
      _CalcCard(
        id: 't-made',
        title: 'قیمت طلای ساخته‌شده',
        fields: const [
          _F('وزن (گرم)', '1'),
          _F('عیار', '18', options: {'18': '۱۸', '21': '۲۱', '22': '۲۲', '24': '۲۴'}),
          _F('اجرت ساخت (٪)', '10'),
          _F('سود فروشنده (٪)', '7'),
          _F('مالیات بر ارزش افزوده (٪)', '10'),
        ],
        calc: (v) {
          if (g24 <= 0) return [const ['قیمت گرم', 'نامشخص']];
          final r = ToolsCalc.madeGold(
              ToolsCalc.num(v[0]), double.tryParse(v[1]) ?? 18,
              ToolsCalc.num(v[2]), ToolsCalc.num(v[3]), ToolsCalc.num(v[4]), g24);
          return [
            ['قیمت هر گرم این عیار', _n(r['gramPrice']!)],
            ['ارزش طلای خام', _n(r['raw']!)],
            ['اجرت ساخت', _n(r['wage']!)],
            ['سود فروشنده', _n(r['profit']!)],
            ['مالیات (روی اجرت و سود)', _n(r['tax']!)],
            ['قیمت نهایی (تومان)', _n(r['total']!)],
          ];
        },
      ),
      _CalcCard(
        id: 't-loan',
        title: 'قسط وام',
        fields: const [
          _F('مبلغ وام (تومان)', '500000000'),
          _F('نرخ سالانه (٪)', '23'),
          _F('تعداد ماه', '36'),
        ],
        calc: (v) {
          final r = ToolsCalc.loan(ToolsCalc.num(v[0]), ToolsCalc.num(v[1]),
              ToolsCalc.num(v[2]).round());
          if (r == null) return [const ['نتیجه', 'ورودی نامعتبر']];
          return [
            ['قسط ماهانه', _n(r['monthly']!)],
            ['مجموع بازپرداخت', _n(r['total']!)],
            ['مجموع سود', _n(r['interest']!)],
          ];
        },
      ),
      _CalcCard(
        id: 't-comp',
        title: 'سود مرکب',
        fields: const [
          _F('سرمایه‌ی اولیه (تومان)', '100000000'),
          _F('واریز ماهانه', '0'),
          _F('سود سالانه (٪)', '25'),
          _F('مدت (سال)', '5'),
        ],
        calc: (v) {
          final r = ToolsCalc.compound(ToolsCalc.num(v[0]), ToolsCalc.num(v[1]),
              ToolsCalc.num(v[2]), ToolsCalc.num(v[3]));
          if (r == null) return [const ['نتیجه', 'مدت نامعتبر']];
          return [
            ['مجموع واریزی', _n(r['deposited']!)],
            ['ارزش نهایی', _n(r['final']!)],
            ['سود', _n(r['profit']!)],
          ];
        },
      ),
      _CalcCard(
        id: 't-avg',
        title: 'میانگین قیمت خرید',
        fields: const [
          _F('هر خط: مقدار و قیمت (مثلاً ۲ 26000000)', '1 26000000\n2 25500000',
              multiline: true),
          _F('قیمت فعلی (اختیاری)', ''),
        ],
        calc: (v) {
          final r = ToolsCalc.avg(v[0], ToolsCalc.num(v[1]));
          if (r == null) return [const ['نتیجه', 'ورودی نامعتبر']];
          return [
            ['مجموع مقدار', _n(r['qty']!, 4)],
            ['مجموع هزینه', _n(r['cost']!)],
            ['میانگین خرید', _n(r['avg']!)],
            if (r['pl'] != null)
              ['سود/زیان', '${_n(r['pl']!)} (${PriceFormat.percent(r['plPct'])})'],
          ];
        },
      ),
      _CalcCard(
        id: 't-risk',
        title: 'حجم و ریسک معامله',
        fields: const [
          _F('سرمایه (تومان)', '100000000'),
          _F('ریسک (٪ سرمایه)', '2'),
          _F('قیمت ورود', '26000000'),
          _F('قیمت حد ضرر', '25000000'),
          _F('حد سود (اختیاری)', ''),
        ],
        calc: (v) {
          final r = ToolsCalc.risk(ToolsCalc.num(v[0]), ToolsCalc.num(v[1]),
              ToolsCalc.num(v[2]), ToolsCalc.num(v[3]), ToolsCalc.num(v[4]));
          if (r == null) return [const ['نتیجه', 'ورودی نامعتبر']];
          return [
            ['حداکثر زیان', _n(r['loss']!)],
            ['حجم مجاز (واحد)', _n(r['qty']!, 4)],
            ['ارزش موقعیت', _n(r['value']!)],
            ['نسبت به سرمایه', '${_n(r['ofCapital']!, 1)}٪'],
            if (r['rr'] != null) ['ریسک به سود', '۱ به ${_n(r['rr']!, 2)}'],
          ];
        },
      ),
      _CalcCard(
        id: 't-infl',
        title: 'قدرت خرید و تورم',
        fields: const [
          _F('مبلغ امروز (تومان)', '100000000'),
          _F('تورم سالانه (٪)', '35'),
          _F('سال', '3'),
        ],
        calc: (v) {
          final r = ToolsCalc.inflation(
              ToolsCalc.num(v[0]), ToolsCalc.num(v[1]), ToolsCalc.num(v[2]));
          if (r == null) return [const ['نتیجه', 'ورودی نامعتبر']];
          return [
            ['قدرت خرید پس از آن مدت', _n(r['power']!)],
            ['مبلغ لازم برای خرید معادل امروز', _n(r['needed']!)],
            ['افت قدرت خرید', '${_n(r['loss']!, 1)}٪'],
          ];
        },
      ),
    ];

}

class ToolsPage extends ConsumerWidget {
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final prices = ref.watch(toolsPricesProvider);
    final loading = ref.watch(toolsMarketsProvider).isLoading && prices.isEmpty;
    final cards = _buildCards(prices);
    return Scaffold(
      appBar: AppBar(title: const Text('ابزارهای مالی')),
      body: loading
          ? const DotsLoader()
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                if (prices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                        'قیمت زنده در دسترس نیست؛ ابزارهای بدون قیمت کار می‌کنند.',
                        style: AppText.style(AppText.small, color: p.subtext)),
                  ),
                const _PortfolioBanner(),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cards.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.25),
                  itemBuilder: (_, i) => RCard(
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => _ToolScreen(index: i))),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.gold.withOpacity(0.14),
                          ),
                          child: Icon(_icons[i], color: AppColors.gold),
                        ),
                        const SizedBox(height: 10),
                        Text(cards[i].title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bold(AppText.body, color: p.text)),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('محاسبه‌ها تقریبی است و توصیه‌ی سرمایه‌گذاری نیست.',
                      textAlign: TextAlign.center,
                      style: AppText.style(AppText.tiny, color: p.subtext)),
                ),
              ],
            ),
    );
  }
}

class _ToolScreen extends ConsumerWidget {
  const _ToolScreen({required this.index});
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prices = ref.watch(toolsPricesProvider);
    final cards = _buildCards(prices);
    final c = cards[index];
    return Scaffold(
      appBar: AppBar(title: Text(c.title)),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [c],
      ),
    );
  }
}

class _CalcCard extends StatefulWidget {
  const _CalcCard({
    required this.id,
    required this.title,
    required this.fields,
    required this.calc,
    this.swap = false,
  });
  final String id;
  final String title;
  final List<_F> fields;
  final List<_Row> Function(List<String> v) calc;
  final bool swap;

  @override
  State<_CalcCard> createState() => _CalcCardState();
}

class _CalcCardState extends State<_CalcCard> {
  late final List<TextEditingController> _c = [
    for (final f in widget.fields) TextEditingController(text: f.init)
  ];

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  List<_Row> _rows() {
    try {
      return widget.calc([for (final c in _c) c.text]);
    } catch (_) {
      return [const ['نتیجه', 'ورودی نامعتبر']];
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    final p = context.pal;
    return RCard(
      key: ValueKey(widget.id),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title,
              style: AppText.bold(AppText.bodyL, color: AppColors.gold)),
          const SizedBox(height: 8),
          for (var i = 0; i < widget.fields.length; i++) ...[
            if (widget.fields[i].options != null)
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: widget.fields[i].options!.containsKey(_c[i].text)
                    ? _c[i].text
                    : null,
                decoration: InputDecoration(labelText: widget.fields[i].label),
                items: [
                  for (final e in widget.fields[i].options!.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value))
                ],
                onChanged: (v) => setState(() => _c[i].text = v ?? _c[i].text),
              )
            else
              TextField(
                controller: _c[i],
                keyboardType: widget.fields[i].multiline
                    ? TextInputType.multiline
                    : const TextInputType.numberWithOptions(decimal: true),
                maxLines: widget.fields[i].multiline ? 4 : 1,
                decoration: InputDecoration(labelText: widget.fields[i].label),
                onChanged: (_) => setState(() {}),
              ),
            const SizedBox(height: 8),
          ],
          if (widget.swap)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  final t = _c[1].text;
                  _c[1].text = _c[2].text;
                  _c[2].text = t;
                }),
                icon: const Icon(Icons.swap_vert),
                label: const Text('جابجایی'),
              ),
            ),
          const Divider(),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                        flex: 3,
                        child: Text('${r[0]}',
                            style: AppText.style(AppText.small, color: p.subtext))),
                    Expanded(
                        flex: r.length > 2 ? 6 : 4,
                        child: Text('${r[1]}',
                            textAlign: TextAlign.end,
                            style: AppText.bold(AppText.small, color: AppColors.gold))),
                  ]),
                  if (r.length > 2)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: LinearProgressIndicator(
                          value: r[2] as double,
                          color: r[3] as Color,
                          backgroundColor: p.border,
                          minHeight: 5),
                    ),
                ],
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () {
                try {
                  Share.share(
                      '${widget.title} (روژینو)\n${[for (final r in rows) '${r[0]}: ${r[1]}'].join('\n')}');
                } catch (_) {}
              },
              icon: const Icon(Icons.share, size: 16),
              label: const Text('اشتراک نتیجه'),
            ),
          ),
        ],
      ),
    );
  }
}


/// بنر «سرمایه من» بالای ابزارها.
class _PortfolioBanner extends ConsumerWidget {
  const _PortfolioBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logged = ref.watch(tokenProvider) != null;
    final r = logged ? ref.watch(pfListProvider).valueOrNull : null;
    const white = AppColors.lightCard;
    final br = BorderRadius.circular(AppTheme.radius + 4);
    return InkWell(
      borderRadius: br,
      onTap: () async {
        if (!await ensureLoggedIn(context, ref)) return;
        if (!context.mounted) return;
        await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PortfolioListPage()));
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: br,
          gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.brandDeep, AppColors.brandMid, AppColors.gold]),
          boxShadow: [
            BoxShadow(
                color: AppColors.gold.withOpacity(0.25),
                blurRadius: 14,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: white.withOpacity(0.18)),
            child: const Icon(Icons.account_balance_wallet_outlined,
                color: white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('سرمایه من',
                  style: AppText.bold(AppText.title, color: white)),
              const SizedBox(height: 3),
              Text(
                  r == null || r.items.isEmpty
                      ? 'خرید و فروش‌هایتان را ثبت کنید و سود و زیان را ببینید'
                      : 'ارزش کل: ${PriceFormat.format(r.totalValue)} تومان',
                  style: AppText.style(AppText.small,
                      color: white.withOpacity(0.9), height: 1.6)),
            ]),
          ),
          const Icon(Icons.chevron_left, color: white),
        ]),
      ),
    );
  }
}
