import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/status_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/price_format.dart';

class StatusPage extends ConsumerWidget {
  const StatusPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('وضعیت سرویس')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(statusProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            status.when(
              loading: () => const _SkeletonCard(),
              error: (e, _) => _ErrorCard(
                message: ApiException.from(e).message,
                onRetry: () => ref.invalidate(statusProvider),
              ),
              data: (d) => _SuccessCard(data: d),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.lightSub)),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _SuccessCard extends StatelessWidget {
  const _SuccessCard({required this.data});
  final StatusData data;

  @override
  Widget build(BuildContext context) {
    return _CardBox(
      child: Column(
        children: [
          _InfoRow(
            'وضعیت',
            data.ok ? 'سالم (ok: true)' : 'ناسالم (ok: false)',
            color: data.ok ? AppColors.up : AppColors.down,
          ),
          const Divider(height: 1),
          _InfoRow('نسخه API', data.version),
          const Divider(height: 1),
          _InfoRow('ساعت سرور', PriceFormat.toFa(data.timeFa)),
          const Divider(height: 1),
          _InfoRow('تاریخ', PriceFormat.toFa(data.dateFa)),
          const Divider(height: 1),
          _InfoRow('تعداد نمادها', PriceFormat.format(data.instruments),
              color: AppColors.gold),
          const Divider(height: 1),
          _InfoRow('تعداد اخبار', PriceFormat.format(data.news)),
          const Divider(height: 1),
          _InfoRow('تعداد تحلیل‌ها', PriceFormat.format(data.analyses)),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _CardBox(
      child: Column(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.down),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('تلاش مجدد'),
          ),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatefulWidget {
  const _SkeletonCard();

  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _CardBox(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final opacity = 0.25 + 0.35 * _c.value;
          return Column(
            children: List.generate(
              6,
              (i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [_bar(80, opacity), _bar(110, opacity)],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _bar(double w, double opacity) => Container(
        width: w,
        height: 14,
        decoration: BoxDecoration(
          color: AppColors.lightSub.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(6),
        ),
      );
}
