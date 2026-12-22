import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/price_format.dart';
import 'empty_state.dart';
import 'skeleton.dart';

export 'empty_state.dart';
export 'error_retry.dart';
export 'skeleton.dart';

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 6, this.height = 84});
  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: count,
        itemBuilder: (_, __) => SkeletonRow(height: height),
      ),
    );
  }
}

class CachedBanner extends StatelessWidget {
  const CachedBanner({super.key, this.savedAt});
  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) {
    String t = '';
    final d = savedAt;
    if (d != null) {
      String p(int n) => n.toString().padLeft(2, '0');
      t = ' (${PriceFormat.toFa('${p(d.hour)}:${p(d.minute)}')})';
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      color: AppColors.gold.withOpacity(0.15),
      child: Text('آفلاین؛ آخرین داده‌ی ذخیره‌شده$t',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.gold)),
    );
  }
}

/// پیام خالی داخل ListView تا pull-to-refresh کار کند.
class EmptyMessage extends StatelessWidget {
  const EmptyMessage(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: 420, child: EmptyState(text)),
        ],
      );
}


/// لودینگ سه‌نقطه‌ای
class DotsLoader extends StatefulWidget {
  const DotsLoader({super.key});
  @override
  State<DotsLoader> createState() => _DotsLoaderState();
}

class _DotsLoaderState extends State<DotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1000))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.gold.withOpacity(
                        ((_c.value * 3 - i) % 3 < 1) ? 1.0 : 0.3),
                  ),
                ),
            ],
          ),
        ),
      );
}
