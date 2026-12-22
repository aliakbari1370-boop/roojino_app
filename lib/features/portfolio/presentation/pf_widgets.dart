import 'package:flutter/material.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';

/// یک عدد کوچک در هدر «سرمایه من».
class PfStat {
  const PfStat(this.label, this.value);
  final String label;
  final String value;
}

/// هدر گرادیانی بزرگ: ارزش امروز + سود/زیان + چند آمار کوچک.
class PfHero extends StatelessWidget {
  const PfHero({
    super.key,
    required this.label,
    required this.value,
    required this.pnl,
    required this.pct,
    this.stats = const [],
    this.caption,
  });

  final String label;
  final double value;
  final double pnl;
  final double pct;
  final List<PfStat> stats;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final up = pnl >= 0;
    const white = AppColors.lightCard;
    final br = BorderRadius.circular(AppTheme.radius + 6);
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.brandDeep, AppColors.brandMid, AppColors.gold],
        ),
        boxShadow: [
          BoxShadow(
              color: AppColors.gold.withOpacity(0.28),
              blurRadius: 18,
              offset: const Offset(0, 8)),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: Stack(children: [
          PositionedDirectional(
            top: -40,
            start: -30,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: white.withOpacity(0.07)),
            ),
          ),
          PositionedDirectional(
            bottom: -50,
            end: -20,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: white.withOpacity(0.06)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.account_balance_wallet_outlined,
                    color: white.withOpacity(0.85), size: 18),
                const SizedBox(width: 6),
                Text(label,
                    style: AppText.style(AppText.small,
                        color: white.withOpacity(0.85))),
              ]),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: FittedBox(
                  key: ValueKey<double>(value),
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: PriceFormat.format(value),
                        style: AppText.bold(30, color: white)),
                    TextSpan(
                        text: '  تومان',
                        style: AppText.style(AppText.small,
                            color: white.withOpacity(0.8))),
                  ])),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: white,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(up ? Icons.trending_up : Icons.trending_down,
                      size: 18, color: up ? AppColors.up : AppColors.down),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                        '${up ? 'سود' : 'زیان'} ${PriceFormat.format(pnl.abs())} تومان  (${PriceFormat.percent(pct)})',
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bold(AppText.small,
                            color: up ? AppColors.up : AppColors.down)),
                  ),
                ]),
              ),
              if (caption != null) ...[
                const SizedBox(height: 8),
                Text(caption!,
                    style: AppText.style(AppText.caption,
                        color: white.withOpacity(0.8))),
              ],
              if (stats.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Row(children: [
                    for (final s in stats)
                      Expanded(
                        child: Column(children: [
                          Text(s.label,
                              style: AppText.style(AppText.caption,
                                  color: white.withOpacity(0.75))),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(s.value,
                                style: AppText.bold(AppText.small,
                                    color: white)),
                          ),
                        ]),
                      ),
                  ]),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// دکمه‌ی میان‌بر با آیکون و برچسب.
class PfAction extends StatelessWidget {
  const PfAction(
      {super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: p.border),
          ),
          child: Column(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.gold.withOpacity(0.14)),
              child: Icon(icon, color: AppColors.gold, size: 22),
            ),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: AppText.bold(AppText.caption, color: p.text)),
          ]),
        ),
      ),
    );
  }
}

/// عنوان بخش با توضیح یک‌خطی ساده.
class PfTitle extends StatelessWidget {
  const PfTitle(this.title, {super.key, this.hint});
  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 8),
          Text(title, style: AppText.bold(AppText.bodyL, color: p.text)),
        ]),
        if (hint != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, top: 3),
            child: Text(hint!,
                style: AppText.style(AppText.caption, color: p.subtext)),
          ),
      ]),
    );
  }
}

/// نوار سهم یک دارایی از کل.
class PfShareBar extends StatelessWidget {
  const PfShareBar({super.key, required this.fraction, this.color = AppColors.gold});
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
          value: f, minHeight: 6, backgroundColor: p.border, color: color),
    );
  }
}

/// قرص کوچک سود/زیان درصدی.
class PfPill extends StatelessWidget {
  const PfPill(this.pct, {super.key});
  final double pct;

  @override
  Widget build(BuildContext context) {
    final c = pct >= 0 ? AppColors.up : AppColors.down;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: c.withOpacity(0.14),
          borderRadius: BorderRadius.circular(AppTheme.radius)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(pct >= 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down,
            color: c, size: 18),
        Text(PriceFormat.format(pct.abs(), decimals: 2) + '٪',
            style: AppText.bold(AppText.caption, color: c)),
      ]),
    );
  }
}
