import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class _PulseScope extends InheritedWidget {
  const _PulseScope({required this.animation, required super.child});
  final Animation<double> animation;

  @override
  bool updateShouldNotify(_PulseScope old) => old.animation != animation;
}

/// یک کنترلر پالس برای همه‌ی اسکلتون‌های زیرمجموعه (سبک برای گوشی ضعیف).
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});
  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _PulseScope(animation: _c, child: widget.child);
}

/// جعبه‌ی خاکستری پالسی. بیرون از SkeletonPulse ثابت (بدون انیمیشن) نمایش داده می‌شود.
class Skeleton extends StatelessWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius = 10,
    this.margin,
  });

  final double? width;
  final double height;
  final double radius;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final a = context.dependOnInheritedWidgetOfExactType<_PulseScope>()?.animation;
    final base = p.isDark ? const Color(0xFF1E2530) : const Color(0xFFE9ECEF);
    final peak = p.isDark ? const Color(0xFF2A3342) : const Color(0xFFF4F5F7);
    Widget box(Color c) => Container(
          width: width,
          height: height,
          margin: margin,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(radius),
          ),
        );
    if (a == null) return box(base);
    return AnimatedBuilder(
      animation: a,
      builder: (_, __) => box(Color.lerp(base, peak, a.value)!),
    );
  }
}

/// اسکلتونِ ردیف قیمت.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key, this.height = 66});
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.pal.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: context.pal.border),
      ),
      child: const Row(children: [
        Expanded(child: Skeleton(height: 16, width: 120)),
        SizedBox(width: 12),
        Skeleton(height: 18, width: 90),
      ]),
    );
  }
}
