import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/rcard.dart';
import '../../billing/billing_widgets.dart';
import '../../cars/presentation/cars_providers.dart';

/// اشتراک ویژه: خرید فقط با پرداخت درون‌برنامه‌ای بازار.
class PremiumPage extends ConsumerWidget {
  const PremiumPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final res = ref.watch(premiumProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('اشتراک ویژه')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        res.when(
          loading: () => const SizedBox(height: 60, child: DotsLoader()),
          error: (e, _) => SizedBox(
            height: 150,
            child: ErrorRetry(
              message: ApiException.from(e).message,
              onRetry: () => ref.invalidate(premiumProvider),
            ),
          ),
          data: (d) {
            if (!d.containsKey('has_premium')) return const SizedBox.shrink();
            final has = d['has_premium'] == true;
            return RCard(
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                Icon(has ? Icons.verified : Icons.info_outline,
                    color: has ? AppColors.up : p.subtext),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      has
                          ? 'اشتراک شما فعال است تا ${PriceFormat.toFa('${d['until'] ?? ''}')}'
                          : 'اشتراک فعال ندارید.',
                      style: AppText.style(AppText.body, color: p.text)),
                ),
              ]),
            );
          },
        ),
        const BazaarProducts(kind: 'premium', emptyText: 'اشتراک ویژه فعلاً در دسترس نیست.'),
      ]),
    );
  }
}
