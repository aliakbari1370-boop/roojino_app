import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// کارت پایه‌ی طراحی روژینو: گوشه‌ی ۱۶، حاشیه‌ی ظریف، سایه‌ی ملایم، بدون بلور سنگین.
class RCard extends StatelessWidget {
  const RCard({
    super.key,
    this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.onTap,
    this.highlight = false,
    this.radius = AppTheme.radius,
  });

  final Widget? child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final bool highlight;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final br = BorderRadius.circular(radius);
    final deco = BoxDecoration(
      borderRadius: br,
      color: highlight ? null : p.card,
      gradient: highlight
          ? LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                AppColors.gold.withOpacity(p.isDark ? 0.22 : 0.28),
                p.card,
              ],
            )
          : null,
      border: Border.all(
        color: highlight ? AppColors.gold.withOpacity(0.5) : p.border,
      ),
      boxShadow: p.shadow,
    );
    final inner = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: br,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    final box = DecoratedBox(decoration: deco, child: inner);
    return margin == null ? box : Padding(padding: margin!, child: box);
  }
}
