import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/utils/fa_date.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../../core/config/build_flags.dart';
import '../../billing/billing_widgets.dart';
import '../../auth/presentation/login_page.dart';
import '../../social/presentation/analysis_detail_v2_page.dart';
import '../data/account_models.dart';
import 'account_providers.dart';

/// کیف پول: شارژ فقط با پرداخت درون‌برنامه‌ای بازار.
class WalletPage extends ConsumerWidget {
  const WalletPage({super.key});

  String _typeLabel(String t) {
    switch (t) {
      case 'buy':
        return 'خرید تحلیل';
      case 'sale':
        return 'فروش تحلیل';
      case 'charge':
        return 'شارژ';
      case 'withdraw':
        return 'برداشت';
      default:
        return 'تراکنش';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(tokenProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('کیف پول')),
      body: token == null
          ? EmptyState('برای دیدن کیف پول وارد شوید.',
              icon: Icons.account_balance_wallet_outlined,
              actionLabel: 'ورود',
              onAction: () => Navigator.of(context).push(
                  MaterialPageRoute<bool>(builder: (_) => const LoginPage())))
          : ref.watch(walletProvider).when(
                loading: () => const DotsLoader(),
                error: (e, _) => ErrorRetry(
                  message: ApiException.from(e).message,
                  onRetry: () => ref.invalidate(walletProvider),
                ),
                data: (res) => Column(children: [
                  if (res.cached) OfflineBanner(savedAt: res.savedAt),
                  Expanded(child: _body(context, ref, res.data)),
                ]),
              ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, WalletData w) {
    final p = context.pal;
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async {
        ref.invalidate(walletProvider);
        try {
          await ref.read(walletProvider.future);
        } catch (_) {}
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        children: [
          RCard(
            highlight: true,
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('موجودی', style: AppText.style(AppText.small, color: p.subtext)),
              const SizedBox(height: 4),
              Text('${PriceFormat.format(w.balance)} تومان',
                  style: AppText.bold(AppText.h1, color: AppColors.gold)),
              if (!kMarketBuild) ...[
                const SizedBox(height: 8),
                Text('قابل برداشت: ${PriceFormat.format(w.withdrawable)} تومان',
                    style: AppText.style(AppText.body, color: p.text)),
              ],
              if (!kMarketBuild && w.note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(w.note,
                    style: AppText.style(AppText.small, color: p.subtext, height: 1.7)),
              ],
            ]),
          ),
          const SectionHeader(
              title: 'شارژ کیف پول', padding: EdgeInsets.fromLTRB(2, 18, 2, 8)),
          const BazaarProducts(kind: 'wallet', emptyText: 'شارژ کیف پول فعلاً در دسترس نیست.'),
          const SectionHeader(
              title: '۱۵ تراکنش آخر', padding: EdgeInsets.fromLTRB(2, 18, 2, 8)),
          if (w.tx.isEmpty)
            const SizedBox(height: 120, child: EmptyState('هنوز تراکنشی ندارید.')),
          for (final t in w.tx.where((t) => !kMarketBuild || t.type != 'withdraw'))
            RCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(children: [
                Icon(t.amount >= 0 ? Icons.add_circle_outline : Icons.remove_circle_outline,
                    color: t.amount >= 0 ? AppColors.up : AppColors.down),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.note.isEmpty ? _typeLabel(t.type) : t.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.style(AppText.body, color: p.text)),
                    Text(FaDate.fromIso(t.createdAt),
                        style: AppText.style(AppText.caption, color: p.subtext)),
                  ]),
                ),
                Text(PriceFormat.format(t.amount),
                    style: AppText.bold(AppText.body,
                        color: t.amount >= 0 ? AppColors.up : AppColors.down)),
              ]),
            ),
          const SectionHeader(
              title: 'تحلیل‌های خریداری‌شده',
              padding: EdgeInsets.fromLTRB(2, 18, 2, 8)),
          if (w.bought.isEmpty)
            const SizedBox(height: 120, child: EmptyState('هنوز تحلیلی نخریده‌اید.')),
          for (final b in w.bought)
            RCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => AnalysisDetailV2Page(id: b.id, title: b.title))),
              child: Row(children: [
                const Icon(Icons.insights_outlined, color: AppColors.gold),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.style(AppText.body, color: p.text))),
              ]),
            ),
        ],
      ),
    );
  }
}
