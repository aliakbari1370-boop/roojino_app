import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../theme/app_theme.dart';
import '../utils/price_format.dart';
import 'rcard.dart';

/// رنگ و علامت روند: سبز ▲ ، قرمز ▼ ، خنثی —
Color trendColor(BuildContext context, num? p) {
  if (p == null || p.isNaN) return context.pal.subtext;
  if (p > 0.004) return AppColors.up;
  if (p < -0.004) return AppColors.down;
  return context.pal.subtext;
}

/// نشان درصد تغییر با فلش.
class PercentBadge extends StatelessWidget {
  const PercentBadge(this.percent, {super.key, this.size = AppText.small});
  final num? percent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = percent;
    final c = trendColor(context, p);
    final arrow = (p == null || p.isNaN)
        ? ''
        : (p > 0.004 ? '▲ ' : (p < -0.004 ? '▼ ' : ''));
    final text = (p == null || p.isNaN)
        ? '—'
        : '$arrow${PriceFormat.format(p.abs(), decimals: 2)}٪';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.withOpacity(0.13),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text,
          textDirection: TextDirection.rtl,
          style: AppText.bold(size, color: c)),
    );
  }
}

/// برچسب کوچک منبع قیمت زیر هر نماد (مثلاً «منبع: خبرگزاری تسنیم»).
class SourceChip extends StatelessWidget {
  const SourceChip(this.source, {super.key, this.large = false});
  final String source;
  final bool large;

  @override
  Widget build(BuildContext context) {
    if (source.trim().isEmpty) return const SizedBox.shrink();
    final c = AppColors.up;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: EdgeInsets.symmetric(horizontal: large ? 10 : 8, vertical: large ? 3 : 1),
      decoration: BoxDecoration(
        color: c.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withOpacity(0.30)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(shape: BoxShape.circle, color: c),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text('منبع: $source',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bold(large ? AppText.small : AppText.caption, color: c)),
        ),
      ]),
    );
  }
}

/// ردیف قیمت: نام + قیمت فارسی (با انیمیشن تغییر) + درصد.
class PriceRow extends StatelessWidget {
  const PriceRow({
    super.key,
    required this.name,
    required this.price,
    this.percent,
    this.decimals = 0,
    this.unit = '',
    this.subtitle,
    this.onTap,
    this.heroTag,
    this.leading,
    this.toman,
    this.source = '',
  });

  /// منبع قیمت (اختیاری).
  final String source;

  /// معادل تومانی (اختیاری) زیر قیمت دلاری.
  final num? toman;
  final String name;
  final num? price;
  final num? percent;
  final int decimals;
  final String unit;
  final String? subtitle;
  final VoidCallback? onTap;
  final Object? heroTag;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget title = Text(name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.bold(AppText.bodyL, color: p.text));
    if (heroTag != null) {
      title = Hero(
        tag: heroTag!,
        child: Material(type: MaterialType.transparency, child: title),
      );
    }
    final priceText = PriceFormat.format(price, decimals: decimals);
    return RCard(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(children: [
        ...[
          leading ??
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      AppColors.brand.withOpacity(0.30),
                      AppColors.brand.withOpacity(0.08),
                    ],
                  ),
                  border: Border.all(
                      color: trendColor(context, percent).withOpacity(0.55)),
                ),
                child: Text(name.isEmpty ? '•' : name.substring(0, 1),
                    style: AppText.bold(AppText.body, color: AppColors.brand)),
              ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            title,
            if (subtitle != null && subtitle!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.style(AppText.caption, color: p.subtext)),
              ),
            Align(alignment: AlignmentDirectional.centerStart, child: SourceChip(source)),
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
            child: Text(
              unit.isEmpty ? priceText : '$priceText $unit',
              key: ValueKey<String>(priceText),
              style: AppText.bold(AppText.price, color: p.text),
            ),
          ),
          if (toman != null && toman! > 0) ...[
            const SizedBox(height: 2),
            Text('≈ ${PriceFormat.format(toman)} تومان',
                style: AppText.style(AppText.caption, color: p.subtext)),
          ],
          const SizedBox(height: 4),
          PercentBadge(percent),
        ]),
      ]),
    );
  }
}

/// نسخه‌ی ورودی آماده فارسی: {name, priceFa, percentFa, dir}. dir: 1 صعودی، -1 نزولی، 0 خنثی.
/// با Hero (tag = slug) به جزئیات می‌رود.
class PriceRowFa extends StatelessWidget {
  const PriceRowFa({
    super.key,
    required this.name,
    required this.priceFa,
    required this.percentFa,
    required this.dir,
    this.slug,
    this.onTap,
  });

  final String name;
  final String priceFa;
  final String percentFa;
  final int dir;
  final String? slug;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final c = dir > 0
        ? AppColors.up
        : (dir < 0 ? AppColors.down : p.subtext);
    final arrow = dir > 0 ? '▲' : (dir < 0 ? '▼' : '—');
    Widget title = Text(name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.bold(AppText.bodyL, color: p.text));
    if (slug != null) {
      title = Hero(
        tag: slug!,
        child: Material(type: MaterialType.transparency, child: title),
      );
    }
    return RCard(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(children: [
        Expanded(child: title),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(priceFa, style: AppText.bold(AppText.price, color: p.text)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: c.withOpacity(0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('$arrow $percentFa',
                textDirection: TextDirection.ltr,
                style: AppText.bold(AppText.small, color: c)),
          ),
        ]),
      ]),
    );
  }
}
