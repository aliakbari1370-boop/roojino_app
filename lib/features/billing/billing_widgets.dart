import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/price_format.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/rcard.dart';
import '../account/presentation/account_providers.dart';
import '../cars/presentation/cars_providers.dart';
import '../social/presentation/auth_gate.dart';
import 'billing_service.dart';

/// فهرست محصولات بازار برای یک نوع (wallet یا premium) با دکمهٔ خرید.
class BazaarProducts extends ConsumerStatefulWidget {
  const BazaarProducts({super.key, required this.kind, required this.emptyText});

  final String kind;
  final String emptyText;

  @override
  ConsumerState<BazaarProducts> createState() => _BazaarProductsState();
}

class _BazaarProductsState extends ConsumerState<BazaarProducts> {
  String? _busy;
  bool _recovered = false;

  void _refreshAll() {
    ref.invalidate(walletProvider);
    ref.invalidate(premiumProvider);
  }

  Future<void> _recover(BillingCatalog c) async {
    if (_recovered || !c.ready) return;
    _recovered = true;
    final n = await ref.read(billingServiceProvider).recover(c.products);
    if (n > 0 && mounted) {
      _refreshAll();
      showMsg(context, 'خرید ناتمام قبلی شما ثبت شد.');
    }
  }

  Future<void> _buy(BillingProduct p, BillingCatalog c) async {
    if (!await ensureLoggedIn(context, ref)) return;
    var payload = c.payload;
    if (payload.isEmpty) {
      // بعد از ورود، شناسهٔ کاربر را از سرور می‌گیریم
      try {
        payload = (await ref.read(billingServiceProvider).catalog()).payload;
      } catch (_) {}
    }
    if (payload.isEmpty) {
      if (mounted) showMsg(context, 'ابتدا وارد حساب شوید.');
      return;
    }
    setState(() => _busy = p.id);
    final r = await ref.read(billingServiceProvider).buy(p, payload);
    if (!mounted) return;
    setState(() => _busy = null);
    if (r.ok) _refreshAll();
    showMsg(context, r.message);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final cat = ref.watch(billingCatalogProvider);
    return cat.when(
      loading: () => const SizedBox(height: 90, child: DotsLoader()),
      error: (e, _) => SizedBox(
        height: 150,
        child: ErrorRetry(
            message: ApiException.from(e).message,
            onRetry: () => ref.invalidate(billingCatalogProvider)),
      ),
      data: (c) {
        final items = c.products.where((x) => x.kind == widget.kind).toList();
        WidgetsBinding.instance.addPostFrameCallback((_) => _recover(c));
        if (!c.ready || items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(widget.emptyText,
                textAlign: TextAlign.center,
                style: AppText.style(AppText.small, color: p.subtext)),
          );
        }
        return Column(children: [
          for (final x in items)
            RCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(
                    x.kind == 'wallet'
                        ? Icons.account_balance_wallet_outlined
                        : Icons.workspace_premium_outlined,
                    color: AppColors.gold),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(x.title,
                        style: AppText.bold(AppText.body, color: p.text))),
                if (x.kind == 'wallet')
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: Text('${PriceFormat.format(x.value)} ت',
                        style: AppText.style(AppText.small, color: p.subtext)),
                  ),
                FilledButton(
                  onPressed: _busy == null ? () => _buy(x, c) : null,
                  child: _busy == x.id
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('خرید با بازار'),
                ),
              ]),
            ),
          Text('پرداخت با حساب کافه‌بازار شما انجام می‌شود.',
              textAlign: TextAlign.center,
              style: AppText.style(AppText.caption, color: p.subtext)),
        ]);
      },
    );
  }
}
