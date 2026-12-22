import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/price_format.dart';
import '../../../../core/widgets/price_row.dart';
import '../../../../core/widgets/rcard.dart';
import '../../data/market_model.dart';
import '../../data/market_stats.dart';
import 'spark_line.dart';

/// ردیف نماد مثل جدول سایت: نام، قیمت، تغییر، روند، جایگاه در دامنهٔ امروز، بالاترین و پایین‌ترین.
class MarketRow extends StatelessWidget {
  const MarketRow({super.key, required this.m, required this.spark, required this.onTap, this.heroTag});

  final Market m;
  final List<double>? spark;
  final VoidCallback onTap;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget title = Text(m.faName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.bold(AppText.bodyL, color: p.text));
    if (heroTag != null) {
      title = Hero(tag: heroTag!, child: Material(type: MaterialType.transparency, child: title));
    }
    final hasRange = m.high > m.low;
    return RCard(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: onTap,
      child: Column(children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              title,
              const SizedBox(height: 2),
              Text(
                [if (m.unit.isNotEmpty) m.unit, PriceFormat.toFa(m.timeFa)]
                    .where((e) => e.isNotEmpty)
                    .join(' • '),
                style: AppText.style(AppText.caption, color: p.subtext),
              ),
              Align(alignment: AlignmentDirectional.centerStart, child: SourceChip(m.source)),
            ]),
          ),
          SparkLine(values: spark ?? const [], percent: m.percent),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(PriceFormat.format(m.price, decimals: m.decimals),
                  key: ValueKey<String>('${m.slug}${m.price}'),
                  style: AppText.bold(AppText.bodyL, color: p.text)),
            ),
            const SizedBox(height: 3),
            PercentBadge(m.percent),
          ]),
        ]),
        if (hasRange) ...[
          const SizedBox(height: 10),
          Row(children: [
            Text(PriceFormat.format(m.low, decimals: m.decimals),
                style: AppText.style(AppText.caption, color: p.subtext)),
            const SizedBox(width: 8),
            Expanded(child: _RangeBar(pos: MarketStats.position(m))),
            const SizedBox(width: 8),
            Text(PriceFormat.format(m.high, decimals: m.decimals),
                style: AppText.style(AppText.caption, color: p.subtext)),
          ]),
        ],
      ]),
    );
  }
}

/// نوار جایگاه قیمت بین پایین‌ترین و بالاترین امروز (قرمز ← سبز).
class _RangeBar extends StatelessWidget {
  const _RangeBar({required this.pos});
  final double pos;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(
      height: 10,
      child: LayoutBuilder(builder: (context, c) {
        final x = (1 - pos) * c.maxWidth; // راست‌به‌چپ: پایین‌ترین سمت راست
        return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: LinearGradient(colors: [
                AppColors.up.withOpacity(0.7),
                p.subtext.withOpacity(0.35),
                AppColors.down.withOpacity(0.7),
              ]),
            ),
          ),
          Positioned(
            left: (x - 5).clamp(0.0, c.maxWidth - 10),
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.text,
                border: Border.all(color: p.card, width: 2),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}
