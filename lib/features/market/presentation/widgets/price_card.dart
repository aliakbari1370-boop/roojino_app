import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/price_format.dart';
import '../../data/market_model.dart';

class PriceCard extends StatelessWidget {
  const PriceCard({
    super.key,
    required this.market,
    required this.onTap,
    this.isCached = false,
  });

  final Market market;
  final VoidCallback onTap;
  final bool isCached;

  @override
  Widget build(BuildContext context) {
    final p = market.percent;
    final color = p > 0.004
        ? AppColors.up
        : (p < -0.004 ? AppColors.down : Colors.grey);
    final icon = p > 0.004
        ? Icons.arrow_drop_up
        : (p < -0.004 ? Icons.arrow_drop_down : Icons.remove);
    final card = Theme.of(context).cardColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Material(
        color: card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        market.faName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, color: color, size: 22),
                          Text(
                            PriceFormat.percent(p),
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                color: color,
                                fontSize: 13,
                                fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      PriceFormat.format(market.price,
                          decimals: market.decimals),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gold),
                    ),
                    const SizedBox(width: 6),
                    if (market.unit.isNotEmpty)
                      Flexible(
                        child: Text(
                          market.unit,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.white54),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      market.timeFa,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.white38),
                    ),
                    const Spacer(),
                    if (isCached)
                      const Text(
                        'آخرین بروزرسانی',
                        style: TextStyle(fontSize: 11, color: AppColors.gold),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
