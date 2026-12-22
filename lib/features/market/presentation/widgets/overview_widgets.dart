import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/price_format.dart';
import '../../../../core/widgets/price_row.dart';
import '../../../../core/widgets/rcard.dart';
import '../../data/market_model.dart';
import '../../data/market_stats.dart';

String _faInt(int n) => PriceFormat.toFa('$n');

String _faPct(double v) => '${PriceFormat.format(v.abs(), decimals: 2)}٪';

/// عنوان کوچک هر کارت (مثل mk-h سایت).
class _Head extends StatelessWidget {
  const _Head(this.title, [this.sub = '']);
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(title, style: AppText.bold(AppText.body, color: p.text)),
        const SizedBox(width: 8),
        if (sub.isNotEmpty)
          Expanded(
            child: Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.style(AppText.caption, color: p.subtext)),
          ),
      ]),
    );
  }
}

/// نبض بازار: تعداد نمادها، رشد، کاهش، میانگین تغییر و شاخص حال‌وهوا.
class PulseSection extends StatelessWidget {
  const PulseSection({super.key, required this.s});
  final MarketStats s;

  Widget _mini(BuildContext c, String label, String value, String sub, Color color) {
    final p = c.pal;
    return Expanded(
      child: RCard(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: AppText.style(AppText.caption, color: p.subtext)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: AppText.bold(AppText.h2, color: color)),
          ),
          const SizedBox(height: 2),
          Text(sub, style: AppText.style(AppText.caption, color: p.subtext)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final n = s.n == 0 ? 1 : s.n;
    final avgColor = s.avg > 0 ? AppColors.up : (s.avg < 0 ? AppColors.down : p.subtext);
    return Column(children: [
      Row(children: [
        _mini(context, 'در حال رشد', _faInt(s.up), '${PriceFormat.toFa('${(s.up / n * 100).round()}')}٪ نمادها', AppColors.up),
        const SizedBox(width: 8),
        _mini(context, 'در حال کاهش', _faInt(s.down), '${PriceFormat.toFa('${(s.down / n * 100).round()}')}٪ نمادها', AppColors.down),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        _mini(context, 'نمادهای فعال', _faInt(s.n), 'قیمت‌دار', p.text),
        const SizedBox(width: 8),
        _mini(context, 'میانگین تغییر روز', '${_faPct(s.avg)} ${s.avg > 0 ? '▲' : (s.avg < 0 ? '▼' : '')}', 'برآیند بازار', avgColor),
      ]),
      const SizedBox(height: 8),
      _Mood(s: s),
    ]);
  }
}

/// شاخص حال‌وهوای بازار با نوار رنگی و نشانگر.
class _Mood extends StatelessWidget {
  const _Mood({required this.s});
  final MarketStats s;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final mood = s.mood;
    final color = mood >= 65 ? AppColors.up : (mood >= 45 ? p.subtext : AppColors.down);
    return RCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('شاخص حال‌وهوای بازار', style: AppText.style(AppText.small, color: p.subtext)),
          const Spacer(),
          Text('${_faInt(mood)} ', style: AppText.bold(AppText.h2, color: color)),
          Text(s.moodLabel, style: AppText.bold(AppText.small, color: color)),
        ]),
        const SizedBox(height: 10),
        SizedBox(
          height: 14,
          child: LayoutBuilder(builder: (context, c) {
            final x = (1 - mood / 100) * c.maxWidth; // راست = نگرانی، چپ = خوش‌بینی
            return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: const LinearGradient(colors: [AppColors.up, Color(0xFF9DB3A8), AppColors.down]),
                ),
              ),
              Positioned(
                left: (x - 7).clamp(0.0, c.maxWidth - 14),
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.text,
                    border: Border.all(color: p.card, width: 2.5),
                  ),
                ),
              ),
            ]);
          }),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('نگرانی', style: AppText.style(AppText.caption, color: p.subtext)),
          Text('خوش‌بینی', style: AppText.style(AppText.caption, color: p.subtext)),
        ]),
      ]),
    );
  }
}

/// برندگان، بازندگان، پرنوسان‌ترین، نزدیک سقف و کف روز.
class TopsSection extends StatefulWidget {
  const TopsSection({super.key, required this.s, required this.onOpen});
  final MarketStats s;
  final void Function(Market m) onOpen;

  @override
  State<TopsSection> createState() => _TopsSectionState();
}

class _TopsSectionState extends State<TopsSection> {
  int _i = 0;

  static const _titles = [
    '🔥 برندگان روز',
    '🧊 بازندگان روز',
    '⚡ پرنوسان‌ترین',
    '🏔 نزدیک سقف',
    '🕳 نزدیک کف',
  ];
  static const _subs = [
    'بیشترین رشد',
    'بیشترین افت',
    'بیشترین دامنه‌ی بالا تا پایین امروز',
    'قیمت نزدیک بالاترین امروز',
    'قیمت نزدیک پایین‌ترین امروز',
  ];

  List<Market> _list() {
    final s = widget.s;
    switch (_i) {
      case 0:
        return s.gainers;
      case 1:
        return s.losers;
      case 2:
        return s.volatile;
      case 3:
        return s.nearHigh;
      default:
        return s.nearLow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final list = _list();
    return RCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _titles.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, k) => ChoiceChip(
              label: Text(_titles[k], style: const TextStyle(fontSize: AppText.small)),
              selected: _i == k,
              showCheckmark: false,
              selectedColor: AppColors.gold,
              labelStyle: TextStyle(color: _i == k ? AppColors.scaffold : p.text),
              onSelected: (_) => setState(() => _i = k),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(_subs[_i], style: AppText.style(AppText.caption, color: p.subtext)),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Column(
            key: ValueKey<int>(_i),
            children: [
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text('داده‌ای نیست.', style: AppText.style(AppText.small, color: p.subtext)),
                ),
              for (var k = 0; k < list.length; k++)
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => widget.onOpen(list[k]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                    child: Row(children: [
                      SizedBox(
                        width: 22,
                        child: Text(_faInt(k + 1), style: AppText.bold(AppText.small, color: p.subtext)),
                      ),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(list[k].faName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.bold(AppText.body, color: p.text)),
                          Text(
                            '${PriceFormat.format(list[k].price, decimals: list[k].decimals)} ${list[k].unit}',
                            style: AppText.style(AppText.caption, color: p.subtext),
                          ),
                        ]),
                      ),
                      PercentBadge(list[k].percent),
                    ]),
                  ),
                ),
            ],
          ),
        ),
      ]),
    );
  }
}

/// نقشهٔ حرارتی: رنگ هر خانه از روی درصد تغییر روز (۵ پله مثل سایت).
class HeatMapSection extends StatelessWidget {
  const HeatMapSection({super.key, required this.s, required this.onOpen});
  final MarketStats s;
  final void Function(Market m) onOpen;

  static int level(double p) {
    final a = p.abs();
    return a < 0.05 ? 0 : (a < 0.5 ? 1 : (a < 1.5 ? 2 : (a < 3 ? 3 : 4)));
  }

  static Color color(BuildContext c, double p) {
    final l = level(p);
    if (l == 0) return c.pal.cardAlt;
    final base = p > 0 ? AppColors.up : AppColors.down;
    return base.withOpacity(0.18 + l * 0.17);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final tiles = s.heat;
    return RCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _Head('نقشه‌ی حرارتی بازار', 'رنگ بر اساس تغییر روزانه'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tiles.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.55,
          ),
          itemBuilder: (_, i) {
            final m = tiles[i];
            final bg = color(context, m.percent);
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onOpen(m),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(m.faName.replaceAll(RegExp(r'\s*\(.*$'), ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bold(AppText.small, color: p.text)),
                  const SizedBox(height: 2),
                  Text(
                    '${m.percent > 0.004 ? '+' : (m.percent < -0.004 ? '−' : '')}${_faPct(m.percent)}',
                    textDirection: TextDirection.ltr,
                    style: AppText.bold(AppText.caption, color: p.text),
                  ),
                  Text(PriceFormat.format(m.price, decimals: m.decimals),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.style(10, color: p.subtext)),
                ]),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('کاهش شدید', style: AppText.style(AppText.caption, color: p.subtext)),
          const SizedBox(width: 6),
          for (final v in [-4.0, -2.0, 0.0, 2.0, 4.0])
            Container(
              width: 18,
              height: 10,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(color: color(context, v == 0 ? 0 : v), borderRadius: BorderRadius.circular(3)),
            ),
          const SizedBox(width: 6),
          Text('رشد شدید', style: AppText.style(AppText.caption, color: p.subtext)),
        ]),
      ]),
    );
  }
}

/// گستردگی بازار و میانگین تغییر هر بازار.
class BreadthSection extends StatelessWidget {
  const BreadthSection({super.key, required this.s, required this.onGroup});
  final MarketStats s;
  final void Function(String key) onGroup;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    if (s.groups.isEmpty) return const SizedBox.shrink();
    var mx = 0.5;
    for (final g in s.groups) {
      if (g.avg.abs() > mx) mx = g.avg.abs();
    }
    return Column(children: [
      RCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _Head('گستردگی بازار', 'سهم نمادهای صعودی و نزولی'),
          for (final g in s.groups)
            InkWell(
              onTap: () => onGroup(g.key),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  SizedBox(
                    width: 84,
                    child: Text('${g.label} (${_faInt(g.n)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.style(AppText.small, color: p.text)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        height: 10,
                        child: Row(children: [
                          if (g.up > 0) Expanded(flex: g.up, child: Container(color: AppColors.up)),
                          if (g.flat > 0) Expanded(flex: g.flat, child: Container(color: p.subtext.withOpacity(0.4))),
                          if (g.down > 0) Expanded(flex: g.down, child: Container(color: AppColors.down)),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(_faInt(g.up), style: AppText.bold(AppText.small, color: AppColors.up)),
                  Text(' / ', style: AppText.style(AppText.small, color: p.subtext)),
                  Text(_faInt(g.down), style: AppText.bold(AppText.small, color: AppColors.down)),
                ]),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      RCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _Head('میانگین تغییر هر بازار', 'تغییر روزانه'),
          for (final g in s.groups)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                SizedBox(
                  width: 84,
                  child: Text(g.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.style(AppText.small, color: p.text)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(children: [
                      Container(height: 10, color: p.cardAlt),
                      FractionallySizedBox(
                        widthFactor: (g.avg.abs() / mx).clamp(0.02, 1.0),
                        child: Container(height: 10, color: g.avg >= 0 ? AppColors.up : AppColors.down),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 56,
                  child: Text(_faPct(g.avg),
                      textAlign: TextAlign.end,
                      style: AppText.bold(AppText.small,
                          color: g.avg > 0 ? AppColors.up : (g.avg < 0 ? AppColors.down : p.subtext))),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}
