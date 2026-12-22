import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../core/widgets/rcard.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../social/presentation/auth_gate.dart';
import '../data/portfolio_models.dart';
import '../data/portfolio_repository.dart';
import 'portfolio_detail_page.dart';
import 'pf_widgets.dart';
import 'portfolio_charts.dart';
import 'portfolio_providers.dart';

class PortfolioListPage extends ConsumerWidget {
  const PortfolioListPage({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [PortfolioSummary? s]) async {
    final name = TextEditingController(text: s?.name ?? '');
    final note = TextEditingController(text: s?.note ?? '');
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(s == null ? 'ساخت سبد جدید' : 'ویرایش سبد'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: name,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'نام سبد')),
            TextField(
                controller: note,
                maxLength: 255,
                decoration: const InputDecoration(labelText: 'یادداشت (اختیاری)')),
            if (err != null) Text(err!, style: const TextStyle(color: AppColors.red)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty) {
                  set(() => err = 'نام سبد را وارد کنید.');
                  return;
                }
                try {
                  final repo = ref.read(portfolioRepositoryProvider);
                  if (s == null) {
                    await repo.create(name.text.trim(), note.text);
                  } else {
                    await repo.update(s.id, name.text.trim(), note.text);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  set(() => err = ApiException.from(e).message);
                }
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) ref.invalidate(pfListProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, PortfolioSummary s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف سبد'),
        content: Text('سبد «${s.name}» و همه تراکنش‌هایش حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(portfolioRepositoryProvider).delete(s.id);
      ref.invalidate(pfListProvider);
    } catch (e) {
      if (context.mounted) showMsg(context, ApiException.from(e).message);
    }
  }

  Widget _steps(BuildContext context) {
    final p = context.pal;
    const steps = [
      [Icons.add_circle_outline, 'یک سبد بسازید', 'مثلاً «پس‌انداز بلندمدت» یا «طلا و سکه».'],
      [Icons.swap_horiz, 'خرید و فروش‌ها را ثبت کنید', 'نماد، مقدار، قیمت و تاریخ را وارد کنید.'],
      [Icons.insights_outlined, 'سود و زیان را ببینید', 'ارزش امروز و نمودار تخصیص خودکار حساب می‌شود.'],
    ];
    return Column(children: [
      for (var i = 0; i < steps.length; i++)
        RCard(
          margin: const EdgeInsets.only(top: 8),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.gold.withOpacity(0.14)),
              child: Icon(steps[i][0] as IconData, color: AppColors.gold),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${PriceFormat.toFa('${i + 1}')}. ${steps[i][1]}',
                    style: AppText.bold(AppText.body, color: p.text)),
                const SizedBox(height: 2),
                Text(steps[i][2] as String,
                    style: AppText.style(AppText.small, color: p.subtext)),
              ]),
            ),
          ]),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final logged = ref.watch(tokenProvider) != null;
    Widget body;
    if (!logged) {
      body = ListView(padding: const EdgeInsets.all(12), children: [
        const SizedBox(height: 12),
        EmptyState('برای دیدن سرمایه‌ی خود وارد شوید.',
            icon: Icons.account_balance_wallet_outlined,
            actionLabel: 'ورود',
            onAction: () => ensureLoggedIn(context, ref)),
      ]);
    } else {
      body = ref.watch(pfListProvider).when(
            loading: () => const SkeletonList(count: 4, height: 90),
            error: (e, _) => ErrorRetry(
                message: ApiException.from(e).message,
                onRetry: () => ref.invalidate(pfListProvider)),
            data: (r) => RefreshIndicator(
              onRefresh: () async => ref.refresh(pfListProvider.future),
              child: r.items.isEmpty
                  ? ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 90), children: [
                      if (r.isCached) OfflineBanner(savedAt: r.savedAt),
                      const PfHero(
                          label: 'سرمایه من',
                          value: 0,
                          pnl: 0,
                          pct: 0,
                          caption: 'دفتر شخصی خرید و فروش؛ فقط برای شما قابل دیدن است.'),
                      const PfTitle('از کجا شروع کنم؟', hint: 'فقط سه قدم ساده'),
                      _steps(context),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                          onPressed: () => _edit(context, ref),
                          icon: const Icon(Icons.add),
                          label: const Text('ساخت اولین سبد')),
                    ])
                  : ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 90), children: [
                      if (r.isCached) OfflineBanner(savedAt: r.savedAt),
                      PfHero(
                        label: 'ارزش کل سرمایه‌ی من',
                        value: r.totalValue,
                        pnl: r.totalUnrealized,
                        pct: r.totalInvested > 0
                            ? r.totalUnrealized / r.totalInvested * 100
                            : 0,
                        stats: [
                          PfStat('سبدها', PriceFormat.toFa('${r.items.length}')),
                          PfStat('اصل سرمایه', PriceFormat.format(r.totalInvested)),
                        ],
                      ),
                      const PfTitle('سبدهای من', hint: 'برای دیدن جزئیات روی هر سبد بزنید'),
                      for (var i = 0; i < r.items.length; i++)
                        _tile(context, ref, r.items[i], i, r.totalValue),
                    ]),
            ),
          );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('سرمایه من')),
      body: body,
      floatingActionButton: logged
          ? FloatingActionButton.extended(
              onPressed: () => _edit(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('سبد جدید'))
          : null,
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, PortfolioSummary s, int i, double total) {
    final p = context.pal;
    final color = kPieColors[i % kPieColors.length];
    final up = s.unrealized >= 0;
    return RCard(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => PortfolioDetailPage(id: s.id, name: s.name))),
      child: Column(children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radius),
                color: color.withOpacity(0.18)),
            child: Icon(Icons.pie_chart_rounded, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bold(AppText.bodyL, color: p.text)),
              const SizedBox(height: 2),
              Text('${PriceFormat.toFa('${s.nAssets}')} دارایی',
                  style: AppText.style(AppText.caption, color: p.subtext)),
            ]),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => v == 'e' ? _edit(context, ref, s) : _delete(context, ref, s),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'e', child: Text('ویرایش')),
              PopupMenuItem(value: 'd', child: Text('حذف')),
            ],
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ارزش امروز', style: AppText.style(AppText.caption, color: p.subtext)),
              Text('${PriceFormat.format(s.currentValue)} تومان',
                  style: AppText.bold(AppText.body, color: p.text)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(up ? 'سود' : 'زیان',
                style: AppText.style(AppText.caption, color: p.subtext)),
            Text(PriceFormat.format(s.unrealized.abs()),
                style: AppText.bold(AppText.body, color: up ? AppColors.up : AppColors.down)),
          ]),
          const SizedBox(width: 8),
          PfPill(s.pct),
        ]),
        const SizedBox(height: 10),
        PfShareBar(fraction: total > 0 ? s.currentValue / total : 0, color: color),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
              'سهم از کل سرمایه: ${PriceFormat.format(total > 0 ? s.currentValue / total * 100 : 0, decimals: 1)}٪',
              style: AppText.style(AppText.caption, color: p.subtext)),
        ),
      ]),
    );
  }
}
